--[[
    BiS Journey – Logic/Routes.lua
    Curated progression routes of a build. ROUTE steps include shared routes (recursive, cycle-protected,
    keys prefixed "<routeKey>/<stepKey>"). Status per step: DONE | OPEN | MANUAL (needs a manual tick because
    the addon cannot detect it). A manual tick/untick (char.routeDone[key] = true|false) overrides detection.
    No frames.

      Routes:Expand(buildKey) → { {key, type, step, depth, group?, groupKey?, optional} }
      Routes:GetStatus(entry, charKey?) → status, info   (info.itemsLeft for INSTANCE steps)
      Routes:SetManual(key, value|nil) / Routes:Toggle(entry)
      Routes:GetProgress(buildKey) → done, total, percent  (non-optional, non-group steps)
      Routes:GetOpenSteps(buildKey) → entries with status ~= DONE in route order

    Spec: docs/claude/SPEC_LOGIC.md §9
]]
local _, ns = ...
local Compat = ns.Compat

local Routes = ns:NewModule("Routes")
ns.Routes = Routes

local expandCache = {}

function Routes:Invalidate()
    expandCache = {}
end

local function expandSteps(steps, prefix, depth, out, stack, groupKey)
    for _, step in ipairs(steps or {}) do
        local key = prefix .. step.key
        if step.type == "ROUTE" then
            local route = ns.DataAPI:GetRoute(step.route)
            if route and not stack[step.route] then
                local entry = { key = key, type = "ROUTE", step = step, depth = depth, group = true, route = route,
                    groupKey = groupKey, optional = step.optional }
                out[#out + 1] = entry
                stack[step.route] = true
                local first = #out + 1
                expandSteps(route.steps, step.route .. "/", depth + 1, out, stack, key)
                stack[step.route] = nil
                entry.children = #out - first + 1
                entry.childList = {}
                for i = first, #out do
                    entry.childList[#entry.childList + 1] = out[i]
                end
            end
        else
            out[#out + 1] = { key = key, type = step.type, step = step, depth = depth, groupKey = groupKey, optional = step.optional }
        end
    end
    return out
end

function Routes:Expand(buildKey)
    if not buildKey then
        return {}
    end
    local cached = expandCache[buildKey]
    if cached then
        return cached
    end
    local r = ns.Builds:Resolve(buildKey)
    local list = expandSteps(r and r.route or {}, "", 0, {}, {})
    expandCache[buildKey] = list
    return list
end

local function char(charKey)
    if charKey then
        return ns.db.chars[charKey]
    end
    return ns.char
end

--- Missing (not obtained) items of the selected builds/current phase that drop in the instance.
function Routes:ItemsLeftInInstance(instanceKey, charKey)
    local left, seen = 0, {}
    local phase = ns.Builds:GetPhase(charKey)
    for _, list in pairs(ns.DataAPI:GetItemsForInstance(instanceKey)) do
        for _, id in ipairs(list) do
            if not seen[id] then
                seen[id] = true
                for _, u in ipairs(ns.Builds:GetUsage(id)) do
                    if u.phase == phase and ns.Builds:IsSelected(u.build, charKey) and not ns.Inventory:IsObtained(id, charKey) then
                        left = left + 1
                        break
                    end
                end
            end
        end
    end
    return left
end

--- Detected state: true (done), false (open), nil (cannot be detected → manual).
function Routes:Detect(entry, charKey)
    local s = entry.step
    local t = entry.type
    local info = {}
    if t == "LEVEL" then
        local lvl = charKey and charKey ~= ns.charKey and char(charKey) and char(charKey).level or Compat.GetPlayerLevel()
        if not lvl then
            return nil, info
        end
        return lvl >= s.level, info
    elseif t == "QUEST" then
        local q = ns.DataAPI:GetQuest(s.quest)
        if not q or type(q.questId) ~= "number" or (charKey and charKey ~= ns.charKey) then
            return nil, info
        end
        return Compat.IsQuestCompleted(q.questId), info
    elseif t == "INSTANCE" then
        local left = self:ItemsLeftInInstance(s.instance, charKey)
        info.itemsLeft = left
        return left == 0, info
    elseif t == "REPUTATION" then
        if not ns.Reputation then
            return nil, info
        end
        return ns.Reputation:Meets(s.faction, s.standing, charKey), info
    elseif t == "PROFESSION" then
        local skill = ns.Professions and ns.Professions:Get(s.profession, charKey)
        info.skill = skill
        return skill ~= nil and skill >= s.skill, info
    elseif t == "CURRENCY" then
        local have = ns.Currency and ns.Currency:Get(s.currency)
        if have == nil then
            return nil, info
        end
        info.have = have
        return have >= s.amount, info
    elseif t == "ITEM" then
        return ns.Inventory:IsObtained(s.item, charKey), info
    end
    return nil, info -- TASK and unknown types
end

--- Status of one expanded entry: DONE | OPEN | MANUAL.
function Routes:GetStatus(entry, charKey)
    local c = char(charKey)
    local manual = c and c.routeDone and c.routeDone[entry.key]
    if entry.group then
        local list = self:ChildrenOf(entry)
        local allDone = #list > 0
        for _, child in ipairs(list) do
            if not child.group and not child.optional and self:GetStatus(child, charKey) ~= "DONE" then
                allDone = false
            end
        end
        if manual == true then
            allDone = true
        end
        return allDone and "DONE" or "OPEN", {}
    end
    local detected, info = self:Detect(entry, charKey)
    if manual == true then
        return "DONE", info
    elseif manual == false then
        return detected == nil and "MANUAL" or "OPEN", info
    end
    if detected == true then
        return "DONE", info
    elseif detected == nil then
        return "MANUAL", info
    end
    return "OPEN", info
end

--- Entries belonging to a group entry (direct and nested).
function Routes:ChildrenOf(groupEntry)
    return groupEntry.childList or {}
end

function Routes:SetManual(key, value)
    local c = ns.char
    if not c then
        return
    end
    c.routeDone = c.routeDone or {}
    c.routeDone[key] = value
    ns:Fire("BJ_ROUTE_CHANGED", key)
end

--- Manual tick/untick: flips the effective state.
function Routes:Toggle(entry)
    local status = self:GetStatus(entry)
    if status == "DONE" then
        self:SetManual(entry.key, false)
    else
        self:SetManual(entry.key, true)
    end
end

function Routes:GetProgress(buildKey, charKey)
    local done, total = 0, 0
    for _, e in ipairs(self:Expand(buildKey)) do
        if not e.group and not e.optional then
            total = total + 1
            if self:GetStatus(e, charKey) == "DONE" then
                done = done + 1
            end
        end
    end
    return done, total, total > 0 and done / total or 0
end

function Routes:GetOpenSteps(buildKey, charKey)
    local out = {}
    for _, e in ipairs(self:Expand(buildKey)) do
        if not e.group and self:GetStatus(e, charKey) ~= "DONE" then
            out[#out + 1] = e
        end
    end
    return out
end

--- Planner activity key a route step corresponds to (nil if none).
function Routes.ActivityKey(entry)
    local s = entry.step
    if entry.type == "INSTANCE" then
        return "INSTANCE:" .. s.instance
    elseif entry.type == "QUEST" then
        return "QUEST:" .. s.quest
    elseif entry.type == "REPUTATION" then
        return "REP:" .. s.faction
    elseif entry.type == "PROFESSION" then
        return "CRAFT:" .. s.profession
    end
    return nil
end

function Routes:OnInitialize()
    ns:On("BJ_BUILDS_CHANGED", self, function() Routes:Invalidate() end)
    ns:On("BJ_CUSTOMLIST_CHANGED", self, function() Routes:Invalidate() end)
end
