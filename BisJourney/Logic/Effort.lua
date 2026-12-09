--[[
    BiS Journey – Logic/Effort.lua
    Hybrid effort model: base tier per source type + modifiers (drop chance, rare/summoned boss, missing
    reputation, missing prerequisite quest, level), clamped to 1..5. Item effort = easiest source; a curated
    `effortOverride` wins. No frames.

      Effort:ForSource(src, itemId?, charKey?) → { tier, label, reasons = {...}, expectedRuns, levelLocked, score }
      Effort:ForItem(itemId, charKey?)         → same + sourceIndex, source

    Unknown data never raises effort silently: unknown drop chance → no modifier; unknown reputation/quest
    state (no faction/quest id) → no modifier.

    Spec: docs/claude/SPEC_LOGIC.md §7
]]
local _, ns = ...
local L = ns.L
local Compat = ns.Compat

local Effort = ns:NewModule("Effort")
ns.Effort = Effort

local cache = {} -- [charKey] = { [itemId] = result }

Effort.MIN, Effort.MAX = 1, 5

function Effort:Invalidate()
    cache = {}
end

function Effort.Label(tier)
    return L["EFFORT_" .. tier]
end

local function clamp(t)
    if t < 1 then
        return 1
    elseif t > 5 then
        return 5
    end
    return t
end

local function charLevel(charKey)
    if charKey and charKey ~= ns.charKey then
        local c = ns.db.chars[charKey]
        return c and c.level
    end
    return Compat.GetPlayerLevel()
end

--- "ALLIANCE" | "HORDE" | nil of the given character (live for the current one).
local function charSide(charKey)
    if charKey and charKey ~= ns.charKey then
        local c = ns.db.chars[charKey]
        local f = c and c.faction
        return (f == "Alliance" and "ALLIANCE") or (f == "Horde" and "HORDE") or nil
    end
    return Compat.GetPlayerSide()
end

--- false only if the source is known to belong to the other faction.
function Effort.SourceAvailable(src, charKey)
    local side = charSide(charKey)
    return not (side and src and src.side and src.side ~= "BOTH" and src.side ~= side)
end

local REP_PENALTY = { HONORED = 1, REVERED = 2, EXALTED = 3 }

--- Base tier and reason of a recipe/vendor/etc source (without modifiers).
local function base(src, item, charKey, depth)
    local t = src.type
    local raw = src.raw or {}
    if t == "quest" then
        local n = src.groupSize or 1
        if n <= 1 then
            return 1, L["REASON_SOLO_QUEST"]
        elseif n <= 5 then
            return 2, L["REASON_GROUP_QUEST"]:format(n)
        end
        return 4, L["REASON_RAID_QUEST"]:format(n)
    elseif t == "trainer" then
        return 1, L["REASON_TRAINER"]
    elseif t == "vendor" then
        local onlyGold, missing = true, false
        local currencyName
        for _, cost in ipairs(raw.cost or {}) do
            if cost.currency ~= "GOLD" then
                onlyGold = false
                currencyName = ns.Format and ns.Format.CurrencyName(cost.currency) or cost.currency
                local have = ns.Currency and ns.Currency:Get(cost.currency)
                if have == nil or have < cost.amount then
                    missing = true
                end
            end
        end
        if onlyGold then
            return 1, L["REASON_VENDOR_GOLD"]
        elseif not missing then
            return 1, L["REASON_VENDOR_HAVE"]:format(currencyName or "?")
        end
        return 2, L["REASON_VENDOR_CURRENCY"]:format(currencyName or "?")
    elseif t == "world" then
        return 2, L["REASON_WORLD"]
    elseif t == "craft" then
        local skill = ns.Professions and ns.Professions:Get(src.profession, charKey)
        if skill and skill >= (src.skill or 1) then
            local recipe = raw.recipe
            local known
            if recipe then
                known = Compat.IsSpellKnown(recipe.spellId)
                if known == nil and recipe.itemId and ns.Inventory then
                    known = ns.Inventory:GetCount(recipe.itemId) > 0 or nil
                end
            end
            if recipe and recipe.sources and #recipe.sources > 0 and known ~= true and (depth or 0) < 2 then
                local best
                for _, rs in ipairs(recipe.sources) do
                    local r = Effort:ForSource(ns.DataAPI:NormalizeSource(rs, item), nil, charKey, (depth or 0) + 1)
                    if not best or r.tier < best.tier then
                        best = r
                    end
                end
                if best and best.tier > 2 then
                    return best.tier, L["REASON_RECIPE_NEEDED"] .. " (" .. (best.reasons[1] or "") .. ")"
                end
            end
            return 2, L["REASON_CRAFT_OWN"]
        end
        if item and item.bind == "BOP" then
            return 4, L["REASON_CRAFT_BOP"]
        end
        return 2, L["REASON_CRAFT_BUY"]
    elseif t == "drop" then
        local size = src.groupSize or 5
        if size <= 5 then
            return 3, L["REASON_DUNGEON"]
        elseif size <= 10 then
            return 4, L["REASON_RAID"]:format(size)
        end
        return 5, L["REASON_RAID"]:format(size)
    end
    return 3, L["REASON_OTHER"]
end

--- Effort of one normalized source.
function Effort:ForSource(src, itemId, charKey, depth)
    local item = itemId and ns.DataAPI:GetItem(itemId)
    local tier, reason = base(src, item, charKey, depth)
    local reasons = { reason }
    local result = {}
    -- drop chance
    if src.type == "drop" and type(src.dropChance) == "number" and src.dropChance > 0 then
        local c = src.dropChance
        if c < 1 then
            tier = tier + 2
        elseif c < 5 then
            tier = tier + 1
        elseif c >= 25 then
            tier = tier - 1
        end
        reasons[1] = reasons[1] .. " · " .. L["REASON_DROP"]:format(c)
        result.expectedRuns = math.ceil(100 / c)
    end
    -- boss kind
    local boss = src.boss
    if boss and boss.kind == "RARE" then
        tier = tier + 1
        reasons[#reasons + 1] = L["REASON_RARE"]
    elseif boss and boss.kind == "QUEST" then
        tier = tier + 1
        reasons[#reasons + 1] = L["REASON_SUMMON"]
    end
    local req = src.requires
    if req then
        if req.reputation and ns.Reputation then
            local r = req.reputation
            local meets = ns.Reputation:Meets(r.faction, r.standing, charKey)
            if meets == false then
                tier = tier + (REP_PENALTY[r.standing] or 0)
                local cur = ns.Reputation:Get(r.faction, charKey)
                reasons[#reasons + 1] = L["REASON_REP"]:format(ns.Format.StandingName(r.standing), ns.Format.FactionName(r.faction),
                    cur and ns.Format.StandingName(cur.standing) or "?")
            end
        end
        if req.quest then
            local q = ns.DataAPI:GetQuest(req.quest)
            if q and Compat.IsQuestCompleted(q.questId) == false then
                tier = tier + 1
                reasons[#reasons + 1] = L["REASON_PREQUEST"]:format(ns.Format.QuestName(req.quest))
            end
        end
        if req.level then
            local lvl = charLevel(charKey)
            if lvl and lvl < req.level then
                tier = tier + 1
                result.levelLocked = true
                reasons[#reasons + 1] = L["REASON_LEVEL"]:format(req.level)
            end
        end
    end
    if item and item.requiredLevel and not result.levelLocked then
        local lvl = charLevel(charKey)
        if lvl and lvl < item.requiredLevel then
            tier = tier + 1
            result.levelLocked = true
            reasons[#reasons + 1] = L["REASON_LEVEL"]:format(item.requiredLevel)
        end
    end
    result.tier = clamp(tier)
    result.label = Effort.Label(result.tier)
    result.reasons = reasons
    result.score = result.tier
    return result
end

--- Effort of an item = easiest source (curated override wins). Unknown sources → tier 3.
function Effort:ForItem(itemId, charKey)
    local key = charKey or ns.charKey or "?"
    local c = cache[key]
    if not c then
        c = {}
        cache[key] = c
    end
    local r = c[itemId]
    if r then
        return r
    end
    local item = ns.DataAPI:GetItem(itemId)
    local sources = ns.DataAPI:GetSources(itemId)
    -- Only sources the character's faction can use compete; if none is usable, the easiest other-faction
    -- source is kept (still browsable) but marked and ranked as the hardest tier.
    local best, bestIndex
    for i, src in ipairs(sources) do
        if self.SourceAvailable(src, charKey) then
            local e = self:ForSource(src, itemId, charKey)
            if not best or e.tier < best.tier then
                best, bestIndex = e, i
            end
        end
    end
    local otherFaction = false
    if not best then
        for i, src in ipairs(sources) do
            local e = self:ForSource(src, itemId, charKey)
            if not best or e.tier < best.tier then
                best, bestIndex = e, i
            end
        end
        if best then
            otherFaction = true
            best.tier = 5
            best.label = Effort.Label(5)
            best.score = 5
            table.insert(best.reasons, 1, L["REASON_OTHER_FACTION"])
            best.otherFaction = true
        end
    end
    if item and item.effortOverride then
        r = {
            tier = clamp(item.effortOverride), reasons = { L["REASON_CURATED"] },
            expectedRuns = best and best.expectedRuns, levelLocked = best and best.levelLocked,
            sourceIndex = bestIndex, source = bestIndex and sources[bestIndex], otherFaction = otherFaction or nil,
        }
        r.label = Effort.Label(r.tier)
        r.score = r.tier
    elseif best then
        r = best
        r.sourceIndex = bestIndex
        r.source = sources[bestIndex]
    else
        r = { tier = 3, label = Effort.Label(3), reasons = { L["REASON_UNKNOWN_SOURCE"] }, score = 3 }
    end
    c[itemId] = r
    return r
end

function Effort:OnInitialize()
    local function invalidate()
        Effort:Invalidate()
        ns:Fire("BJ_EFFORT_CHANGED")
    end
    for _, msg in ipairs({ "BJ_PROFESSIONS_CHANGED", "BJ_REPUTATION_CHANGED", "BJ_CURRENCY_CHANGED", "BJ_INVENTORY_CHANGED", "BJ_CHAR_RESET", "BJ_DATA_INDEXED" }) do
        ns:On(msg, self, invalidate)
    end
end

function Effort:OnEnable()
    local deb = Compat.Debounce(1, function()
        Effort:Invalidate()
        ns:Fire("BJ_EFFORT_CHANGED")
    end)
    ns:RegisterEvent("PLAYER_LEVEL_UP", self, deb)
    ns:RegisterEvent("QUEST_TURNED_IN", self, deb)
    -- recipe learned: LEARNED_SPELL_IN_SKILL_LINE on Forever, LEARNED_SPELL_IN_TAB on older clients
    -- (unknown events are skipped by ns:RegisterEvent)
    ns:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE", self, deb)
    ns:RegisterEvent("LEARNED_SPELL_IN_TAB", self, deb)
end
