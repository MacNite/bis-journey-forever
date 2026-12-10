--[[
    BiS Journey – Logic/Planner.lua
    Next-step recommendations. No frames.

      1. Candidates: every selected build (active weight 1.0, others planner.otherWeight), every slot not
         done/covered, every missing entry with value > best owned (empty/unknown → 50):
         gain = (value − bestOwned) × weight; same item merged (sum, cap 100).
      2. Activity = easiest source: INSTANCE:<key>[:<wing>], QUEST:<key> (solo quests of one zone →
         ZONE:<zone>), VENDOR:<npc>, CRAFT:<prof>, REP:<faction> (standing missing), WORLD:AH.
      3. Score = Σ(gain × p) / median effort tier; p = dropChance/100, 0.15 unknown drop chance, 1 otherwise.
      4. Pinned goals first (char.pinned order), then score; ties: earliest open route step, lower effort.

      Planner:GetNextSteps(n)  Planner:GetEasyWins(n)  Planner:GetCandidates()  Planner:GetBrokerText()
      Planner:TogglePin(pin)  Planner:IsPinned(pin)  Planner:GetPinned()  Planner:MovePin(i, delta)

    Spec: docs/claude/SPEC_LOGIC.md §8
]]
local _, ns = ...
local L = ns.L
local Compat = ns.Compat
local Util = ns.Util

local Planner = ns:NewModule("Planner")
ns.Planner = Planner

local cache = nil

function Planner:Invalidate()
    cache = nil
end

local UNKNOWN_FLOOR = 50
local UNKNOWN_DROP_P = 0.15

local function settings()
    return ns.db.global.planner
end

-- ---------------------------------------------------------------------------
-- Candidates
-- ---------------------------------------------------------------------------

function Planner:GetCandidates()
    if cache and cache.candidates then
        return cache.candidates
    end
    local byItem, list = {}, {}
    local active = ns.Builds:GetActive()
    local phase = ns.Builds:GetPhase()
    local otherWeight = settings().otherWeight or 0.6
    for _, buildKey in ipairs(ns.Builds:GetSelected()) do
        if ns.Builds:Resolve(buildKey) then
            local weight = buildKey == active and 1.0 or otherWeight
            for _, slot in ipairs(Compat.SLOT_ORDER) do
                local s = ns.Progress:GetSlotState(buildKey, phase, slot)
                if not s.empty and not s.done and not s.covered and not (slot == "OFF_HAND" and s.twoHand) then
                    local floor = s.bestOwnedValues[s.targets] or 0
                    if floor <= 0 then
                        floor = UNKNOWN_FLOOR
                    end
                    for _, e in ipairs(s.entries) do
                        if e.status == "MISSING" and e.value > floor then
                            local gain = (e.value - floor) * weight
                            local c = byItem[e.item]
                            if not c then
                                c = { item = e.item, gain = 0, uses = {} }
                                byItem[e.item] = c
                                list[#list + 1] = c
                            end
                            c.gain = math.min(100, c.gain + gain)
                            c.uses[#c.uses + 1] = { build = buildKey, slot = slot, rank = e.rank, value = e.value }
                        end
                    end
                end
            end
        end
    end
    for _, c in ipairs(list) do
        local eff = ns.Effort:ForItem(c.item)
        c.effort = eff.tier
        c.effortInfo = eff
        c.source = eff.source
    end
    table.sort(list, function(a, b)
        if a.gain ~= b.gain then
            return a.gain > b.gain
        end
        return a.item < b.item
    end)
    cache = cache or {}
    cache.candidates = list
    return list
end

-- ---------------------------------------------------------------------------
-- Activities
-- ---------------------------------------------------------------------------

local function activityFor(src)
    if not src then
        return "WORLD:AH", "WORLD"
    end
    local t = src.type
    if t == "drop" and src.instanceKey then
        local wing = src.boss and src.boss.wing
        return "INSTANCE:" .. src.instanceKey .. (wing and (":" .. wing) or ""), "INSTANCE"
    elseif t == "quest" and src.questKey then
        return "QUEST:" .. src.questKey, "QUEST"
    elseif t == "vendor" and src.npcKey then
        local rep = src.requires and src.requires.reputation
        if rep and ns.Reputation and ns.Reputation:Meets(rep.faction, rep.standing) == false then
            return "REP:" .. rep.faction, "REP"
        end
        return "VENDOR:" .. src.npcKey, "VENDOR"
    elseif (t == "craft" or t == "trainer") and src.profession then
        return "CRAFT:" .. src.profession, "CRAFT"
    end
    if src.requires and src.requires.reputation and ns.Reputation
        and ns.Reputation:Meets(src.requires.reputation.faction, src.requires.reputation.standing) == false then
        return "REP:" .. src.requires.reputation.faction, "REP"
    end
    return "WORLD:AH", "WORLD"
end
Planner.ActivityFor = activityFor

local function probability(src)
    if src and src.type == "drop" then
        if type(src.dropChance) == "number" and src.dropChance > 0 then
            return src.dropChance / 100
        end
        return UNKNOWN_DROP_P
    end
    return 1
end
Planner.Probability = probability

local function median(values)
    table.sort(values)
    local n = #values
    if n == 0 then
        return 3
    end
    if n % 2 == 1 then
        return values[(n + 1) / 2]
    end
    return math.floor((values[n / 2] + values[n / 2 + 1]) / 2 + 0.5)
end
Planner.Median = median

local function titleFor(kind, key)
    local parts = { strsplit(":", key) }
    if kind == "INSTANCE" then
        local inst = ns.DataAPI:GetInstance(parts[2])
        local name = inst and Util.Loc(inst.name) or parts[2]
        if parts[3] and inst then
            for _, w in ipairs(inst.wings or {}) do
                if w.key == parts[3] then
                    name = name .. " – " .. Util.Loc(w.name)
                end
            end
        end
        return L["STEP_INSTANCE"]:format(name)
    elseif kind == "QUEST" then
        return L["STEP_QUEST"]:format(ns.Format.QuestName(parts[2]))
    elseif kind == "ZONE" then
        return L["STEP_ZONE"]:format(key:sub(6))
    elseif kind == "VENDOR" then
        return L["STEP_VENDOR"]:format(ns.Format.NpcName(parts[2]))
    elseif kind == "CRAFT" then
        return L["STEP_CRAFT"]:format(ns.Format.ProfessionName(parts[2]))
    elseif kind == "REP" then
        return L["STEP_REP"]:format(ns.Format.FactionName(parts[2]))
    end
    return L["STEP_WORLD"]
end

local function waypointFor(kind, key)
    if not (ns.Waypoints and ns.Waypoints.LocationForActivity) then
        return nil
    end
    return ns.Waypoints:LocationForActivity(kind, key)
end

local function subtitleFor(step)
    local text = L["STEP_SUBTITLE"]:format(#step.items, ns.Effort.Label(step.effort))
    if step.expectedRuns and step.expectedRuns > 1 then
        text = text .. " · " .. L["EXPECTED_RUNS"]:format(step.expectedRuns)
    end
    return text
end

--- Group candidates into activities with scores.
function Planner:GetActivities()
    if cache and cache.activities then
        return cache.activities
    end
    local acts, order = {}, {}
    for _, c in ipairs(self:GetCandidates()) do
        local key, kind = activityFor(c.source)
        local a = acts[key]
        if not a then
            a = { key = key, kind = kind, items = {}, tiers = {}, sum = 0, gain = 0 }
            acts[key] = a
            order[#order + 1] = a
        end
        a.items[#a.items + 1] = c.item
        a.tiers[#a.tiers + 1] = c.effort
        a.sum = a.sum + c.gain * probability(c.source)
        a.gain = a.gain + c.gain
        if c.effortInfo and c.effortInfo.expectedRuns then
            a.expectedRuns = math.max(a.expectedRuns or 0, c.effortInfo.expectedRuns)
        end
        if kind == "QUEST" and c.source and (c.source.groupSize or 1) <= 1 and c.source.quest and c.source.quest.zone then
            a.zone = Util.Loc(c.source.quest.zone)
        end
    end
    -- several solo quests in one zone → one ZONE activity
    local byZone = {}
    for _, a in ipairs(order) do
        if a.zone then
            byZone[a.zone] = byZone[a.zone] or {}
            table.insert(byZone[a.zone], a)
        end
    end
    local merged = {}
    for zone, list in pairs(byZone) do
        if #list > 1 then
            local z = { key = "ZONE:" .. zone, kind = "ZONE", items = {}, tiers = {}, sum = 0, gain = 0, quests = {} }
            for _, a in ipairs(list) do
                merged[a] = true
                for i, id in ipairs(a.items) do
                    z.items[#z.items + 1] = id
                    z.tiers[#z.tiers + 1] = a.tiers[i]
                end
                z.sum, z.gain = z.sum + a.sum, z.gain + a.gain
                z.quests[#z.quests + 1] = a.key
            end
            order[#order + 1] = z
        end
    end
    local out = {}
    for _, a in ipairs(order) do
        if not merged[a] then
            local tiers = {}
            for i, t in ipairs(a.tiers) do
                tiers[i] = t
            end
            a.effort = median(tiers)
            a.score = a.sum / a.effort
            a.title = titleFor(a.kind, a.key)
            a.subtitle = subtitleFor(a)
            out[#out + 1] = a
        end
    end
    -- route tie-breaker
    local routeIndex = {}
    local active = ns.Builds:GetActive()
    if active and ns.Routes then
        for i, e in ipairs(ns.Routes:GetOpenSteps(active)) do
            local k = ns.Routes.ActivityKey(e)
            if k and not routeIndex[k] then
                routeIndex[k] = { index = i, key = e.key }
            end
        end
    end
    for _, a in ipairs(out) do
        local base = a.key:match("^(INSTANCE:[^:]+)") or a.key
        local r = routeIndex[a.key] or routeIndex[base]
        if r then
            a.routeIndex, a.routeStepKey = r.index, r.key
        end
    end
    table.sort(out, function(a, b)
        if math.abs(a.score - b.score) > 1e-9 then
            return a.score > b.score
        end
        local ra, rb = a.routeIndex or math.huge, b.routeIndex or math.huge
        if ra ~= rb then
            return ra < rb
        end
        if a.effort ~= b.effort then
            return a.effort < b.effort
        end
        return a.key < b.key
    end)
    cache = cache or {}
    cache.activities = out
    return out
end

-- ---------------------------------------------------------------------------
-- Pins
-- ---------------------------------------------------------------------------

local function pinKey(pin)
    return tostring(pin.type) .. ":" .. tostring(pin.id or pin.key)
end
Planner.PinKey = pinKey

--- A pin is usable only with the field its type needs: ITEM → positive integer id, ACTIVITY / STEP → key.
function Planner.IsValidPin(pin)
    if type(pin) ~= "table" then
        return false
    end
    if pin.type == "ITEM" then
        local id = pin.id
        return type(id) == "number" and id > 0 and id < 10000000 and id == math.floor(id)
    elseif pin.type == "ACTIVITY" or pin.type == "STEP" then
        return type(pin.key) == "string" and pin.key ~= "" and #pin.key <= 200
    end
    return false
end

function Planner:GetPinned()
    local c = ns.char
    if not c then
        return {}
    end
    c.pinned = type(c.pinned) == "table" and c.pinned or {}
    -- drop broken saved pins (older imports / hand-edited SavedVariables) instead of erroring later
    for i = #c.pinned, 1, -1 do
        if not Planner.IsValidPin(c.pinned[i]) then
            table.remove(c.pinned, i)
        end
    end
    return c.pinned
end

function Planner:IsPinned(pin)
    local k = pinKey(pin)
    for i, p in ipairs(self:GetPinned()) do
        if pinKey(p) == k then
            return true, i
        end
    end
    return false
end

--- Toggle a pin. Returns true if pinned now, false if unpinned, nil if the list is full.
function Planner:TogglePin(pin)
    local pinned = self:GetPinned()
    local isPinned, index = self:IsPinned(pin)
    if isPinned then
        table.remove(pinned, index)
        self:Changed()
        return false
    end
    if #pinned >= (settings().maxPinned or 5) then
        ns:Print(L["PIN_LIMIT"]:format(settings().maxPinned or 5))
        return nil
    end
    pinned[#pinned + 1] = { type = pin.type, id = pin.id, key = pin.key }
    self:Changed()
    return true
end

function Planner:MovePin(index, delta)
    local pinned = self:GetPinned()
    local target = index + delta
    if not pinned[index] or target < 1 or target > #pinned then
        return false
    end
    pinned[index], pinned[target] = pinned[target], pinned[index]
    self:Changed()
    return true
end

function Planner:Changed()
    self:Invalidate()
    ns:Fire("BJ_PLAN_CHANGED")
end

--- Step object for a pin.
function Planner:StepForPin(pin)
    if pin.type == "ITEM" then
        local eff = ns.Effort:ForItem(pin.id)
        local key, kind = activityFor(eff.source)
        local name = ns.ItemCache:GetName(pin.id) or ns.DataAPI:GetItemDisplayName(pin.id) or ("#" .. tostring(pin.id))
        local step = {
            key = "ITEM:" .. pin.id, kind = "ITEM", title = name, items = { pin.id }, effort = eff.tier,
            score = math.huge, pinned = true, pin = pin, activityKey = key, activityKind = kind,
            expectedRuns = eff.expectedRuns, done = ns.Inventory:IsObtained(pin.id),
        }
        step.subtitle = titleFor(kind, key) .. " · " .. ns.Effort.Label(eff.tier)
        step.waypoint = waypointFor(kind, key)
        return step
    elseif pin.type == "ACTIVITY" then
        for _, a in ipairs(self:GetActivities()) do
            if a.key == pin.key then
                local s = Util.DeepCopy(a)
                s.pinned, s.pin = true, pin
                s.waypoint = waypointFor(a.kind, a.key)
                return s
            end
        end
        local kind = pin.key:match("^([A-Z]+):")
        return { key = pin.key, kind = kind, title = titleFor(kind, pin.key), subtitle = L["STEP_NOTHING_LEFT"],
            items = {}, effort = 1, score = math.huge, pinned = true, pin = pin, done = true }
    elseif pin.type == "STEP" then
        local active = ns.Builds:GetActive()
        for _, e in ipairs(ns.Routes:Expand(active)) do
            if e.key == pin.key then
                local status = ns.Routes:GetStatus(e)
                local waypoint = ns.Waypoints and ns.Waypoints.LocationForRouteStep and ns.Waypoints:LocationForRouteStep(e) or nil
                return { key = "STEP:" .. e.key, kind = "STEP", title = Planner.RouteStepText(e), subtitle = L["STEP_ROUTE"],
                    items = e.step.item and { e.step.item } or {}, effort = 1, score = math.huge, pinned = true, pin = pin,
                    routeStepKey = e.key, done = status == "DONE", waypoint = waypoint }
            end
        end
    end
    return nil
end

--- Display text of a route step.
function Planner.RouteStepText(e)
    local s = e.step
    local t = e.type
    if s.text then
        return Util.Loc(s.text)
    elseif t == "LEVEL" then
        return L["ROUTE_LEVEL"]:format(s.level)
    elseif t == "QUEST" then
        return L["STEP_QUEST"]:format(ns.Format.QuestName(s.quest))
    elseif t == "INSTANCE" then
        return L["STEP_INSTANCE"]:format(ns.Format.InstanceName(s.instance))
    elseif t == "REPUTATION" then
        return L["REQ_REPUTATION"]:format(ns.Format.StandingName(s.standing), ns.Format.FactionName(s.faction))
    elseif t == "PROFESSION" then
        return L["REQ_PROFESSION"]:format(ns.Format.ProfessionName(s.profession), s.skill)
    elseif t == "CURRENCY" then
        return ("%s %s"):format(tostring(s.amount), ns.Format.CurrencyName(s.currency))
    elseif t == "ITEM" then
        return ns.ItemCache:GetName(s.item) or ns.DataAPI:GetItemDisplayName(s.item) or ("#" .. tostring(s.item))
    elseif t == "ROUTE" then
        return e.route and Util.Loc(e.route.name) or s.route
    end
    return s.key
end

-- ---------------------------------------------------------------------------
-- Output
-- ---------------------------------------------------------------------------

Planner.TARGET_LEVEL = 60

--- "Reach level 60" step while the character is below 60 (questionnaire B2), else nil.
function Planner:GetLevelStep()
    local level = (ns.char and ns.char.level) or Compat.GetPlayerLevel()
    if type(level) ~= "number" or level >= Planner.TARGET_LEVEL then
        return nil
    end
    return {
        key = "LEVEL:" .. Planner.TARGET_LEVEL, kind = "LEVEL", title = L["ROUTE_LEVEL"]:format(Planner.TARGET_LEVEL),
        subtitle = L["STEP_LEVEL_CURRENT"]:format(level), items = {}, effort = 1, score = math.huge, done = false,
    }
end

function Planner:GetNextSteps(n)
    n = n or 5
    local out, seen = {}, {}
    local levelStep = self:GetLevelStep()
    if levelStep then
        out[1] = levelStep
    end
    for _, pin in ipairs(self:GetPinned()) do
        local step = self:StepForPin(pin)
        if step and not step.done then
            out[#out + 1] = step
            seen[step.key] = true
            if step.activityKey then
                seen[step.activityKey] = true
            end
        end
    end
    for _, a in ipairs(self:GetActivities()) do
        if #out >= n then
            break
        end
        if not seen[a.key] then
            a.waypoint = a.waypoint or waypointFor(a.kind, a.key)
            out[#out + 1] = a
        end
    end
    while #out > n do
        table.remove(out)
    end
    return out
end

function Planner:GetEasyWins(n)
    n = n or 5
    local out = {}
    for _, c in ipairs(self:GetCandidates()) do
        if c.effort <= 2 then
            out[#out + 1] = c
            if #out >= n then
                break
            end
        end
    end
    return out
end

function Planner:GetBrokerText()
    local active = ns.Builds:GetActive()
    if not active then
        return L["BROKER_NO_BUILD"]
    end
    local p = ns.Progress:GetBuildProgress(active, ns.Builds:GetPhase())
    local text = L["BROKER_PERCENT"]:format(math.floor(p.percent * 100 + 0.5))
    local step = self:GetNextSteps(1)[1]
    if step then
        local short = step.shortTitle or step.title
        text = text .. " · " .. L["BROKER_NEXT"]:format(short, #step.items)
    end
    return text
end

function Planner:OnInitialize()
    local function invalidate()
        Planner:Invalidate()
        ns:Fire("BJ_PLAN_CHANGED")
    end
    for _, msg in ipairs({ "BJ_PROGRESS_CHANGED", "BJ_EFFORT_CHANGED", "BJ_ROUTE_CHANGED", "BJ_ACTIVE_BUILD_CHANGED", "BJ_LEVEL_CHANGED" }) do
        ns:On(msg, self, invalidate)
    end
    ns:On("BJ_SETTINGS_CHANGED", self, function(_, _, path)
        if type(path) == "string" and path:find("^planner") then
            invalidate()
        end
    end)
end
