--[[
    BiS Journey – Logic/Professions.lua
    Snapshot of the character's profession skills (char.professions = { LEATHERWORKING = 300, ... }),
    refreshed on SKILL_LINES_CHANGED, TRADE_SKILL_SHOW and login. Used by Effort (crafted items) and Routes.

    Spec: docs/claude/SPEC_LOGIC.md §10.1
]]
local _, ns = ...
local Compat = ns.Compat

local Professions = ns:NewModule("Professions")
ns.Professions = Professions

local function char(charKey)
    if charKey and ns.db and ns.db.chars then
        return ns.db.chars[charKey]
    end
    return ns.char
end

function Professions:Update()
    local c = ns.char
    if not c then
        return
    end
    local skills = Compat.GetProfessionSkills()
    local changed = false
    for k, v in pairs(skills) do
        if c.professions[k] ~= v then
            changed = true
        end
    end
    for k in pairs(c.professions) do
        if skills[k] == nil then
            changed = true
        end
    end
    -- An empty result can mean "API not ready yet": keep the old snapshot in that case.
    if next(skills) == nil and next(c.professions) ~= nil then
        return
    end
    c.professions = skills
    if changed then
        ns:Fire("BJ_PROFESSIONS_CHANGED")
    end
end

--- Skill for a profession key or nil if the character does not have it.
function Professions:Get(prof, charKey)
    local c = char(charKey)
    return c and c.professions and c.professions[prof] or nil
end

function Professions:Has(prof, skill, charKey)
    local s = self:Get(prof, charKey)
    return s ~= nil and (skill == nil or s >= skill)
end

--- Missing list items of the selected builds (current phase) plus pinned items, without duplicates.
function Professions.MissingTargets(onlyPinned, charKey)
    local ids, seen = {}, {}
    local function add(id)
        if id and not seen[id] and not ns.Inventory:IsObtained(id, charKey) then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    if ns.Planner and ns.Planner.GetPinned then
        for _, pin in ipairs(ns.Planner:GetPinned()) do
            if pin.type == "ITEM" then
                add(pin.id)
            end
        end
    end
    if not onlyPinned then
        local phase = ns.Builds:GetPhase(charKey)
        for _, build in ipairs(ns.Builds:GetSelected(charKey)) do
            local r = ns.Builds:Resolve(build)
            local p = r and r.phases[phase]
            for _, slot in ipairs(Compat.SLOT_ORDER) do
                for _, e in ipairs(p and p.slots[slot] or {}) do
                    add(e.item)
                end
            end
        end
    end
    return ids
end

--- Shopping list: reagents of missing items whose easiest source is crafting.
--- → { {item, need, have, missing, users = {itemIds}, source = normalized source or nil} } sorted by missing.
function Professions:GetShoppingList(onlyPinned, charKey)
    local byReagent, list = {}, {}
    for _, id in ipairs(Professions.MissingTargets(onlyPinned, charKey)) do
        local eff = ns.Effort and ns.Effort:ForItem(id, charKey)
        local src = eff and eff.source
        if src and src.type == "craft" then
            for _, r in ipairs(src.raw.reagents or {}) do
                local e = byReagent[r.item]
                if not e then
                    e = { item = r.item, need = 0, users = {}, name = r.name }
                    byReagent[r.item] = e
                    list[#list + 1] = e
                end
                e.need = e.need + r.count
                e.users[#e.users + 1] = id
            end
        end
    end
    for _, e in ipairs(list) do
        e.have = ns.Inventory:GetCount(e.item)
        e.missing = math.max(0, e.need - e.have)
        e.source = ns.DataAPI:GetSources(e.item)[1]
    end
    table.sort(list, function(a, b)
        if a.missing ~= b.missing then
            return a.missing > b.missing
        end
        return a.item < b.item
    end)
    return list
end

function Professions:OnEnable()
    local throttled = Compat.Debounce(0.5, function() Professions:Update() end)
    ns:RegisterEvent("SKILL_LINES_CHANGED", self, throttled)
    ns:RegisterEvent("TRADE_SKILL_SHOW", self, throttled)
    self:Update()
end
