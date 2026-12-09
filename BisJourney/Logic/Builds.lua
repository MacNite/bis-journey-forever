--[[
    BiS Journey – Logic/Builds.lua
    Resolves a build (extends + user custom lists) into a flat per-phase/per-slot list of entries with
    default values. Manages selected/active builds per character, the gear phase, talent-group (dual spec)
    linking and default build detection for onboarding. No frames.

      Builds:Resolve(key)                 → resolved build (memoized; invalidated on BJ_CUSTOMLIST_CHANGED)
      Builds:GetSlotEntries(key, phase, slot)
      Builds:GetSelected(charKey?)        → ordered list of selected build keys
      Builds:SetSelected(key, bool)       / :SetSelection(list)
      Builds:GetActive(charKey?) / :SetActive(key)
      Builds:GetPhase(charKey?)  / :SetPhase(key)
      Builds:DetectDefault()              → ordered list of candidate build keys (first = pre-checked)
      Builds:LinkTalentGroup(group, key)  / dual spec auto-switch
      Builds:GetUsage(itemId)             → { {build, phase, slot, rank, value, custom} } over all builds (resolved)

    Spec: docs/claude/SPEC_LOGIC.md §4
]]
local _, ns = ...
local Compat = ns.Compat
local Util = ns.Util

local Builds = ns:NewModule("Builds")
ns.Builds = Builds

local RANK_ORDER = { BIS = 1, ALT = 2, EASY = 3 }
Builds.RANK_ORDER = RANK_ORDER

local cache = {}
local usageIndex

function Builds:Invalidate()
    cache = {}
    usageIndex = nil
end

local function char(charKey)
    if charKey and ns.db and ns.db.chars then
        return ns.db.chars[charKey]
    end
    return ns.char
end
Builds.Char = char

-- ---------------------------------------------------------------------------
-- Resolution
-- ---------------------------------------------------------------------------

local function copyPhases(phases)
    local out = {}
    for phaseKey, phase in pairs(phases or {}) do
        local slots = {}
        for slot, entries in pairs(phase.slots or {}) do
            local list = {}
            for i, e in ipairs(entries) do
                list[i] = Util.DeepCopy(e)
            end
            slots[slot] = list
        end
        local pending = {}
        for i, p in ipairs(phase.pending or {}) do
            pending[i] = Util.DeepCopy(p)
        end
        out[phaseKey] = { slots = slots, pending = pending }
    end
    return out
end

local function resolveRaw(key, seen)
    local build = ns.DataAPI:GetBuild(key)
    if not build then
        return nil
    end
    seen = seen or {}
    if seen[key] then
        return nil -- cycle guard (the generator already rejects cycles)
    end
    seen[key] = true
    local resolved
    if build.extends then
        resolved = resolveRaw(build.extends, seen)
    end
    if not resolved then
        resolved = { phases = {} }
    end
    local own = copyPhases(build.phases)
    for phaseKey, phase in pairs(own) do
        local target = resolved.phases[phaseKey]
        if not target then
            target = { slots = {}, pending = {} }
            resolved.phases[phaseKey] = target
        end
        for slot, list in pairs(phase.slots) do
            target.slots[slot] = list -- child slot list replaces the parent's
        end
        for _, p in ipairs(phase.pending) do
            target.pending[#target.pending + 1] = p
        end
    end
    for _, field in ipairs({ "route", "enchants", "consumables", "statPriority" }) do
        if build[field] ~= nil then
            resolved[field] = Util.DeepCopy(build[field])
        end
    end
    for _, field in ipairs({ "key", "class", "name", "role", "status", "talentTab", "specId", "side", "summary" }) do
        resolved[field] = build[field]
    end
    resolved.key = key
    return resolved
end

Builds.ResolveRaw = resolveRaw -- base lists without custom overrides (CustomLists)

--- Stable sort by rank (BIS, ALT, EASY), keeping data order within a rank.
local function sortEntries(list)
    for i, e in ipairs(list) do
        e._i = i
    end
    table.sort(list, function(a, b)
        local ra, rb = RANK_ORDER[a.rank] or 9, RANK_ORDER[b.rank] or 9
        if ra ~= rb then
            return ra < rb
        end
        return a._i < b._i
    end)
    for _, e in ipairs(list) do
        e._i = nil
    end
end

--- Default values: BIS 100; ALT 90, 85, 80 …; EASY 75, 70 … (explicit `value` wins).
function Builds.AssignDefaultValues(list)
    local alt, easy = 0, 0
    for _, e in ipairs(list) do
        if e.rank == "ALT" then
            alt = alt + 1
        elseif e.rank == "EASY" then
            easy = easy + 1
        end
        if e.value == nil then
            if e.rank == "BIS" then
                e.value = 100
            elseif e.rank == "ALT" then
                e.value = math.max(1, 95 - 5 * alt)
            elseif e.rank == "EASY" then
                e.value = math.max(1, 80 - 5 * easy)
            else
                e.value = 50
            end
        end
    end
end

function Builds:Resolve(key)
    if not key then
        return nil
    end
    local r = cache[key]
    if r then
        return r
    end
    r = resolveRaw(key)
    if not r then
        return nil
    end
    if ns.CustomLists and ns.CustomLists.Apply then
        ns.CustomLists:Apply(key, r)
    end
    for _, phase in pairs(r.phases) do
        for _, list in pairs(phase.slots) do
            sortEntries(list)
            Builds.AssignDefaultValues(list)
        end
    end
    cache[key] = r
    return r
end

function Builds:GetSlotEntries(key, phase, slot)
    local r = self:Resolve(key)
    local p = r and r.phases[phase]
    return p and p.slots[slot] or {}
end

function Builds:GetPending(key, phase)
    local r = self:Resolve(key)
    local p = r and r.phases[phase]
    return p and p.pending or {}
end

--- Usage of an item across every build (resolved, incl. custom lists).
function Builds:GetUsage(itemId)
    if not usageIndex then
        usageIndex = {}
        for key in pairs(ns.DataAPI:GetAllBuilds()) do
            local r = self:Resolve(key)
            for phaseKey, phase in pairs(r and r.phases or {}) do
                for slot, list in pairs(phase.slots) do
                    for _, e in ipairs(list) do
                        local u = usageIndex[e.item]
                        if not u then
                            u = {}
                            usageIndex[e.item] = u
                        end
                        u[#u + 1] = { build = key, phase = phaseKey, slot = slot, rank = e.rank, value = e.value, custom = e.custom }
                    end
                end
            end
        end
    end
    return usageIndex[itemId] or {}
end

-- ---------------------------------------------------------------------------
-- Selection
-- ---------------------------------------------------------------------------

--- Ordered list of selected build keys for a character (class build order).
function Builds:GetSelected(charKey)
    local c = char(charKey)
    if not c then
        return {}
    end
    local list = {}
    local seen = {}
    for _, key in ipairs(ns.DataAPI:GetBuildsForClass(c.class)) do
        if c.builds[key] then
            list[#list + 1] = key
            seen[key] = true
        end
    end
    local rest = {}
    for key, on in pairs(c.builds or {}) do
        if on and not seen[key] and ns.DataAPI:GetBuild(key) then
            rest[#rest + 1] = key
        end
    end
    table.sort(rest)
    for _, key in ipairs(rest) do
        list[#list + 1] = key
    end
    return list
end

function Builds:IsSelected(key, charKey)
    local c = char(charKey)
    return c ~= nil and c.builds[key] == true
end

local function ensureActive(c)
    if c.activeBuild and c.builds[c.activeBuild] then
        return false
    end
    local old = c.activeBuild
    local selected = Builds:GetSelected()
    c.activeBuild = selected[1]
    return old ~= c.activeBuild
end

function Builds:SetSelected(key, on)
    local c = ns.char
    if not c or not ns.DataAPI:GetBuild(key) then
        return
    end
    c.builds[key] = on and true or nil
    local activeChanged = ensureActive(c)
    if on and not c.activeBuild then
        c.activeBuild = key
        activeChanged = true
    end
    ns:Fire("BJ_BUILDS_CHANGED")
    if activeChanged then
        ns:Fire("BJ_ACTIVE_BUILD_CHANGED", c.activeBuild)
    end
end

--- Replace the whole selection (onboarding). First key becomes active unless the active one stays valid.
function Builds:SetSelection(keys)
    local c = ns.char
    if not c then
        return
    end
    c.builds = {}
    for _, key in ipairs(keys or {}) do
        if ns.DataAPI:GetBuild(key) then
            c.builds[key] = true
        end
    end
    local old = c.activeBuild
    if not (old and c.builds[old]) then
        c.activeBuild = nil
        for _, key in ipairs(keys or {}) do
            if c.builds[key] then
                c.activeBuild = key
                break
            end
        end
    end
    ns:Fire("BJ_BUILDS_CHANGED")
    if old ~= c.activeBuild then
        ns:Fire("BJ_ACTIVE_BUILD_CHANGED", c.activeBuild)
    end
end

function Builds:GetActive(charKey)
    local c = char(charKey)
    if not c then
        return nil
    end
    if c.activeBuild and c.builds[c.activeBuild] then
        return c.activeBuild
    end
    return self:GetSelected(charKey)[1]
end

function Builds:SetActive(key)
    local c = ns.char
    if not c or not key or not ns.DataAPI:GetBuild(key) or c.activeBuild == key then
        return
    end
    if not c.builds[key] then
        c.builds[key] = true
        ns:Fire("BJ_BUILDS_CHANGED")
    end
    c.activeBuild = key
    ns:Fire("BJ_ACTIVE_BUILD_CHANGED", key)
end

function Builds:GetPhase(charKey)
    local c = char(charKey)
    local phase = c and c.phase
    if phase and ns.DataAPI:GetPhase(phase) then
        return phase
    end
    return ns.DataAPI:GetPhases()[1] or "PRERAID"
end

function Builds:SetPhase(key)
    local c = ns.char
    if not c or not ns.DataAPI:GetPhase(key) or c.phase == key then
        return
    end
    c.phase = key
    ns:Fire("BJ_PHASE_CHANGED", key)
end

-- ---------------------------------------------------------------------------
-- Default detection & dual spec
-- ---------------------------------------------------------------------------

--- Candidate builds for the player's class: spec id → talent tab with most points → none.
--- The class is always the player's class. Returns an ordered list (first = pre-checked).
function Builds:DetectDefault()
    local classKey = Compat.GetPlayerClass()
    local builds = ns.DataAPI:GetBuildsForClass(classKey)
    local result = {}
    local specId = Compat.GetSpecializationId()
    if specId then
        for _, key in ipairs(builds) do
            local b = ns.DataAPI:GetBuild(key)
            if b.specId == specId then
                result[#result + 1] = key
            end
        end
        if #result > 0 then
            return result
        end
    end
    local points = Compat.GetTalentTabPoints()
    if points then
        local bestTab, best = nil, 0
        for tab, p in pairs(points) do
            if p > best or (p == best and bestTab and tab < bestTab) then
                bestTab, best = tab, p
            end
        end
        if bestTab and best > 0 then
            for _, key in ipairs(builds) do
                if ns.DataAPI:GetBuild(key).talentTab == bestTab then
                    result[#result + 1] = key
                end
            end
        end
    end
    return result
end

function Builds:LinkTalentGroup(group, key)
    local c = ns.char
    if not c then
        return
    end
    c.talentGroupBuilds[group] = key
end

function Builds:OnTalentGroupChanged()
    local c = ns.char
    if not c then
        return
    end
    local group = Compat.GetActiveTalentGroup()
    local key = c.talentGroupBuilds[group]
    if key and c.builds[key] and c.activeBuild ~= key then
        self:SetActive(key)
        ns:Debug("dual spec: active build", key)
    end
end

function Builds:OnInitialize()
    ns:On("BJ_CUSTOMLIST_CHANGED", self, function() Builds:Invalidate() end)
end

function Builds:OnEnable()
    self:Invalidate()
    local c = ns.char
    if c then
        ensureActive(c)
    end
    local function onTalents()
        Builds:OnTalentGroupChanged()
    end
    ns:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", self, onTalents)
    ns:RegisterEvent("PLAYER_TALENT_UPDATE", self, onTalents)
    ns:On("BJ_CHAR_RESET", self, function() Builds:Invalidate() end)
end
