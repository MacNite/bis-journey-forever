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

function Professions:OnEnable()
    local throttled = Compat.Debounce(0.5, function() Professions:Update() end)
    ns:RegisterEvent("SKILL_LINES_CHANGED", self, throttled)
    ns:RegisterEvent("TRADE_SKILL_SHOW", self, throttled)
    self:Update()
end
