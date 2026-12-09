--[[
    BiS Journey – Logic/Reputation.lua
    Current standing per faction key (via factionId from the data). factionId == nil → unknown (UI shows "?").
    Snapshot into char.reputations on UPDATE_FACTION (throttled) for alt views.

      Reputation:Get(factionKey, charKey?) → { standing = 1..8, value, min, max } | nil
      Reputation:Meets(factionKey, standingKey, charKey?) → true | false | nil (unknown)

    Spec: docs/claude/SPEC_LOGIC.md §10.2
]]
local _, ns = ...
local Compat = ns.Compat

local Reputation = ns:NewModule("Reputation")
ns.Reputation = Reputation

function Reputation:Get(factionKey, charKey)
    if charKey and charKey ~= ns.charKey then
        local c = ns.db.chars[charKey]
        return c and c.reputations and c.reputations[factionKey] or nil
    end
    local f = ns.DataAPI:GetFaction(factionKey)
    if not f or type(f.factionId) ~= "number" then
        return nil
    end
    return Compat.GetFactionStanding(f.factionId)
end

function Reputation:Meets(factionKey, standingKey, charKey)
    local need = Compat.STANDING_INDEX[standingKey]
    local cur = self:Get(factionKey, charKey)
    if not need or not cur then
        return nil
    end
    return cur.standing >= need
end

function Reputation:Snapshot()
    local c = ns.char
    if not c then
        return
    end
    c.reputations = c.reputations or {}
    local changed = false
    for key in pairs(ns.DataAPI:GetAllFactions()) do
        local s = self:Get(key)
        if s then
            local old = c.reputations[key]
            if not old or old.standing ~= s.standing or old.value ~= s.value then
                changed = true
            end
            c.reputations[key] = { standing = s.standing, value = s.value, min = s.min, max = s.max }
        end
    end
    if changed then
        ns:Fire("BJ_REPUTATION_CHANGED")
    end
end

--- Factions required by missing list items (selected builds / pinned):
--- { {faction, target (standing key), targetIndex, current = {standing,...}|nil, met, items = {ids}} }
function Reputation:GetRelevant(charKey)
    local byFaction, list = {}, {}
    local missing = ns.Professions.MissingTargets(false, charKey)
    for _, id in ipairs(missing) do
        for _, src in ipairs(ns.DataAPI:GetSources(id)) do
            local r = src.requires and src.requires.reputation
            if r then
                local e = byFaction[r.faction]
                if not e then
                    e = { faction = r.faction, targetIndex = 0, items = {} }
                    byFaction[r.faction] = e
                    list[#list + 1] = e
                end
                local idx = Compat.STANDING_INDEX[r.standing] or 0
                if idx > e.targetIndex then
                    e.targetIndex, e.target = idx, r.standing
                end
                e.items[#e.items + 1] = id
            end
        end
    end
    for _, e in ipairs(list) do
        e.current = self:Get(e.faction, charKey)
        if e.current then
            e.met = e.current.standing >= e.targetIndex
        end
    end
    table.sort(list, function(a, b) return a.faction < b.faction end)
    return list
end

function Reputation:OnEnable()
    ns:RegisterEvent("UPDATE_FACTION", self, Compat.Debounce(1, function() Reputation:Snapshot() end))
    Compat.After(3, function() Reputation:Snapshot() end)
end
