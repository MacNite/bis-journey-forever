--[[
    BiS Journey – Logic/InstanceTracker.lua
    Where am I, which bosses are dead, which boss is next – secret-safe. No frames.

    Secret-value rule: creature names/GUIDs are secret inside instances on Forever. Bosses are NEVER
    identified via target / mouseover / nameplates / unit GUIDs here. Inputs: instance info (instanceId,
    else localized name), ENCOUNTER_END / BOSS_KILL (encounterId, else localized boss name), subzone text and
    uiMapID. Every event argument passes Compat.Safe (secret → unknown).

      InstanceTracker:Update()            enter/leave detection (PLAYER_ENTERING_WORLD, ZONE_CHANGED_NEW_AREA)
      InstanceTracker:GetCurrent()        → { instanceKey, run, wing } or nil
      InstanceTracker:GetNextBoss()       → boss, bossKey (first not killed by order, wing-aware, relevance filter)
      InstanceTracker:Step(delta)         manual stepper (does not mark kills)
      InstanceTracker:GetRelevant(instanceKey, bossKey?) → { mine = {need}, alts = {need}, items = {ids} }
      InstanceTracker:GetSummary(instanceKey) → { {boss, bossKey, mine, alts} } bosses with relevant items

    Messages: BJ_INSTANCE_ENTERED(key, isNewRun), BJ_INSTANCE_LEFT(key), BJ_BOSS_KILLED(bossKey),
              BJ_NEXT_BOSS(bossKey, reason "enter"|"kill"|"subzone"|"manual"), BJ_ENCOUNTER_STARTED.

    Spec: docs/claude/SPEC_LOGIC.md §12
]]
local _, ns = ...
local Compat = ns.Compat

local IT = ns:NewModule("InstanceTracker")
ns.InstanceTracker = IT

local RUN_TIMEOUT = 30 * 60
IT.RUN_TIMEOUT = RUN_TIMEOUT

local current -- instanceKey while inside a known instance

local function run()
    return ns.char and ns.char.instanceRun
end

local function locale()
    return Compat.GetLocale and Compat.GetLocale() or "enUS"
end

local function listMatches(locList, text)
    if type(text) ~= "string" or type(locList) ~= "table" then
        return false
    end
    local lower = text:lower()
    for loc, list in pairs(locList) do
        if loc == locale() or loc == "enUS" then
            for _, s in ipairs(list) do
                if type(s) == "string" and s:lower() == lower then
                    return true
                end
            end
        end
    end
    return false
end
IT.ListMatches = listMatches

-- ---------------------------------------------------------------------------
-- Relevance
-- ---------------------------------------------------------------------------

local function includeAlts()
    return ns.db.global.popups.includeAlts ~= false
end

function IT:GetRelevant(instanceKey, bossKey)
    local ids
    if bossKey == false then
        ids = ns.DataAPI:GetItemsForBoss(instanceKey, nil) -- trash
    elseif bossKey then
        ids = ns.DataAPI:GetItemsForBoss(instanceKey, bossKey)
    else
        ids = {}
        local seen = {}
        for _, list in pairs(ns.DataAPI:GetItemsForInstance(instanceKey)) do
            for _, id in ipairs(list) do
                if not seen[id] then
                    seen[id] = true
                    ids[#ids + 1] = id
                end
            end
        end
    end
    local r = { mine = {}, alts = {}, items = {} }
    for _, id in ipairs(ids) do
        local relevant = false
        for _, need in ipairs(ns.Progress:WhoNeeds(id)) do
            if need.isCurrentChar then
                r.mine[#r.mine + 1] = { item = id, need = need }
                relevant = true
                break
            end
        end
        if includeAlts() then
            for _, need in ipairs(ns.Progress:WhoNeeds(id)) do
                if not need.isCurrentChar then
                    r.alts[#r.alts + 1] = { item = id, need = need }
                    relevant = true
                    break
                end
            end
        end
        if relevant then
            r.items[#r.items + 1] = id
        end
    end
    local order = ns.Builds.RANK_ORDER
    local function sorter(a, b)
        local ra, rb = order[a.need.rank] or 9, order[b.need.rank] or 9
        if ra ~= rb then
            return ra < rb
        end
        return a.item < b.item
    end
    table.sort(r.mine, sorter)
    table.sort(r.alts, sorter)
    return r
end

function IT:GetSummary(instanceKey)
    local out = {}
    for _, boss in ipairs(ns.DataAPI:GetBossesSorted(instanceKey)) do
        local rel = self:GetRelevant(instanceKey, boss.key)
        if #rel.items > 0 then
            out[#out + 1] = { boss = boss, bossKey = boss.key, mine = rel.mine, alts = rel.alts }
        end
    end
    local trash = self:GetRelevant(instanceKey, false)
    if #trash.items > 0 then
        out[#out + 1] = { bossKey = nil, trash = true, mine = trash.mine, alts = trash.alts }
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Run state
-- ---------------------------------------------------------------------------

function IT:GetCurrent()
    if not current then
        return nil
    end
    local r = run()
    return { instanceKey = current, run = r, wing = r and r.wing }
end

local function restoreRaidKills(instanceKey, r)
    local inst = ns.DataAPI:GetInstance(instanceKey)
    if not inst or inst.type ~= "RAID" then
        return
    end
    for _, s in ipairs(Compat.GetSavedInstances()) do
        local match = (inst.instanceId and s.instanceId == inst.instanceId)
        if not match then
            for _, text in pairs(inst.name or {}) do
                if type(text) == "string" and s.name and text:lower() == s.name:lower() then
                    match = true
                end
            end
        end
        if match then
            for _, e in ipairs(s.encounters) do
                if e.killed then
                    local boss = ns.DataAPI:GetBossByName(instanceKey, e.name)
                    if boss then
                        r.killed[boss.key] = true
                    end
                end
            end
        end
    end
end

local function enter(instanceKey)
    local c = ns.char
    local now = Compat.GetServerTime()
    local r = c.instanceRun
    local isNew = not r or r.instanceKey ~= instanceKey or (now - (r.lastSeen or 0)) > RUN_TIMEOUT
    if isNew then
        r = { instanceKey = instanceKey, startedAt = now, lastSeen = now, killed = {}, shown = {}, cursor = nil }
        c.instanceRun = r
    end
    r.lastSeen = now
    r.killed, r.shown = r.killed or {}, r.shown or {}
    restoreRaidKills(instanceKey, r)
    current = instanceKey
    IT:UpdateLocation(true)
    ns:Fire("BJ_INSTANCE_ENTERED", instanceKey, isNew)
end

local function leave()
    local key = current
    current = nil
    local r = run()
    if r then
        r.lastSeen = Compat.GetServerTime()
    end
    if key then
        ns:Fire("BJ_INSTANCE_LEFT", key)
    end
end

--- Resolve the instance the player is in (instanceId first, localized name as fallback).
function IT:Detect()
    local inInstance = Compat.IsInInstance()
    if not inInstance then
        return nil
    end
    local info = Compat.GetInstanceInfo()
    local inst, key = ns.DataAPI:GetInstanceByInstanceId(info.instanceId)
    if not inst and info.name then
        inst, key = ns.DataAPI:GetInstanceByName(info.name)
    end
    if not inst then
        ns:Debug(("unknown instance: id %s, name %s"):format(tostring(info.instanceId), tostring(info.name)))
        return nil
    end
    if not inst.instanceId then
        ns:Debug("instance " .. key .. " has no instanceId in the data (matched by name)")
    end
    return key
end

function IT:Update()
    local key = self:Detect()
    if key and key ~= current then
        if current then
            leave()
        end
        enter(key)
    elseif not key and current then
        leave()
    end
end

-- ---------------------------------------------------------------------------
-- Bosses
-- ---------------------------------------------------------------------------

local function showAll()
    return ns.db.global.popups.showAllBosses == true
end

--- Ordered candidate bosses (wing-aware, relevance-filtered unless "show all bosses").
function IT:GetCandidates()
    if not current then
        return {}
    end
    local r = run()
    local wing = r and r.wing
    local out = {}
    for _, boss in ipairs(ns.DataAPI:GetBossesSorted(current)) do
        if not wing or not boss.wing or boss.wing == wing then
            if showAll() or #self:GetRelevant(current, boss.key).items > 0 then
                out[#out + 1] = boss
            end
        end
    end
    return out
end

function IT:GetNextBoss()
    local r = run()
    if not current or not r then
        return nil
    end
    for _, boss in ipairs(self:GetCandidates()) do
        if not r.killed[boss.key] then
            return boss, boss.key
        end
    end
    return nil
end

local function announce(bossKey, reason, force)
    local r = run()
    if not bossKey or not r then
        return false
    end
    if r.shown[bossKey] and not force then
        return false
    end
    r.shown[bossKey] = true
    r.cursor = bossKey
    ns:Fire("BJ_NEXT_BOSS", bossKey, reason)
    return true
end

function IT:MarkKilled(bossKey)
    local r = run()
    if not r or r.killed[bossKey] then
        return false
    end
    r.killed[bossKey] = true
    r.lastSeen = Compat.GetServerTime()
    ns:Fire("BJ_BOSS_KILLED", bossKey)
    local _, nextKey = self:GetNextBoss()
    announce(nextKey, "kill")
    return true
end

--- ENCOUNTER_END / BOSS_KILL handler (arguments may be secret → treated as unknown).
function IT:OnKill(encounterId, name)
    if not current then
        return
    end
    encounterId, name = Compat.Safe(encounterId), Compat.Safe(name)
    local boss, instKey
    if type(encounterId) == "number" then
        boss, instKey = ns.DataAPI:GetBossByEncounterId(encounterId)
        if boss and instKey ~= current then
            boss = nil
        end
    end
    if not boss and type(name) == "string" then
        boss = ns.DataAPI:GetBossByName(current, name)
    end
    if not boss then
        ns:Debug(("kill not matched: encounter %s, name %s"):format(tostring(encounterId), tostring(name)))
        return
    end
    self:MarkKilled(boss.key)
end

--- Subzone / map changes: current wing and "approaching boss".
function IT:UpdateLocation(silent)
    if not current then
        return
    end
    local r = run()
    local inst = ns.DataAPI:GetInstance(current)
    local subzone = Compat.GetSubZone()
    local mapId = Compat.GetPlayerMapId()
    for _, w in ipairs(inst and inst.wings or {}) do
        local onMap = false
        for _, id in ipairs(w.uiMapIds or {}) do
            if id == mapId then
                onMap = true
            end
        end
        if onMap or listMatches(w.subzones, subzone) then
            if r.wing ~= w.key then
                r.wing = w.key
                ns:Fire("BJ_WING_CHANGED", w.key)
            end
        end
    end
    if silent then
        return
    end
    for _, boss in ipairs(ns.DataAPI:GetBossesSorted(current)) do
        -- uiMapId alone is a whole floor, too coarse for "approaching": only subzone texts count
        local near = listMatches(boss.subzones, subzone)
        if near and not r.killed[boss.key] and (showAll() or #self:GetRelevant(current, boss.key).items > 0) then
            announce(boss.key, "subzone")
            return
        end
    end
end

--- Manual stepper (toast ◀ ▶): moves the cursor through the candidates; never marks kills.
function IT:Step(delta)
    local list = self:GetCandidates()
    if #list == 0 then
        return nil
    end
    local r = run()
    local idx
    for i, b in ipairs(list) do
        if b.key == (r and r.cursor) then
            idx = i
        end
    end
    if not idx then
        local _, nextKey = self:GetNextBoss()
        for i, b in ipairs(list) do
            if b.key == nextKey then
                idx = i
            end
        end
        idx = idx or 0
    end
    idx = math.max(1, math.min(#list, idx + delta))
    local key = list[idx].key
    announce(key, "manual", true)
    return key
end

function IT:GetCursor()
    local r = run()
    return r and r.cursor
end

function IT:OnEnable()
    local update = function() IT:Update() end
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, update)
    ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", self, update)
    local loc = function() IT:UpdateLocation(false) end
    ns:RegisterEvent("ZONE_CHANGED", self, loc)
    ns:RegisterEvent("ZONE_CHANGED_INDOORS", self, loc)
    ns:RegisterEvent("ENCOUNTER_END", self, function(_, _, encounterId, name, _, _, success)
        if Compat.Safe(success) == 1 then
            IT:OnKill(encounterId, name)
        end
    end)
    ns:RegisterEvent("BOSS_KILL", self, function(_, _, encounterId, name)
        IT:OnKill(encounterId, name)
    end)
    ns:RegisterEvent("ENCOUNTER_START", self, function()
        if current then
            ns:Fire("BJ_ENCOUNTER_STARTED")
        end
    end)
    Compat.After(1, update)
end
