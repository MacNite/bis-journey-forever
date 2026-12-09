--[[
    BiS Journey – Logic/Weekly.lua
    Data-driven weekly checklist (data/meta/weekly.json): RAID lockouts via saved instances ("x/y bosses",
    matched by instanceId, else by localized name), weekly QUESTs (completed / active; no questId → manual),
    manual TASKs. Manual ticks reset at the weekly reset (char.weekly.resetAt). No frames.

      Weekly:CheckReset()        Weekly:GetEntries(charKey?) → { {key, kind, name, status, killed, total, info} }
      Weekly:Toggle(key)         Weekly:GetSecondsLeft()

    Spec: docs/claude/SPEC_LOGIC.md §11
]]
local _, ns = ...
local Compat = ns.Compat
local Util = ns.Util

local Weekly = ns:NewModule("Weekly")
ns.Weekly = Weekly

local function char(charKey)
    if charKey then
        return ns.db.chars[charKey]
    end
    return ns.char
end

local function state(charKey)
    local c = char(charKey)
    if not c then
        return nil
    end
    c.weekly = c.weekly or { resetAt = 0, done = {} }
    c.weekly.done = c.weekly.done or {}
    c.weekly.raids = c.weekly.raids or {}
    return c.weekly
end

local function nextReset()
    local left = Compat.GetSecondsUntilWeeklyReset()
    if not left then
        return nil
    end
    return Compat.GetServerTime() + left
end

--- Clear manual ticks and raid snapshots once the stored reset time has passed. Returns true on reset.
function Weekly:CheckReset()
    local w = state()
    if not w then
        return false
    end
    local now = Compat.GetServerTime()
    local reset = false
    if (w.resetAt or 0) > 0 and now >= w.resetAt then
        w.done = {}
        w.raids = {}
        reset = true
    end
    local nr = nextReset()
    if nr and (reset or (w.resetAt or 0) <= now or (w.resetAt or 0) == 0) then
        w.resetAt = nr
    end
    -- alts: stale snapshots are cleared lazily as well
    for _, c in pairs(ns.db.chars) do
        if c ~= ns.char and c.weekly and (c.weekly.resetAt or 0) > 0 and now >= c.weekly.resetAt then
            c.weekly.done, c.weekly.raids = {}, {}
            c.weekly.resetAt = 0
        end
    end
    if reset then
        ns:Fire("BJ_WEEKLY_CHANGED", "RESET")
    end
    return reset
end

function Weekly:GetSecondsLeft()
    local w = state()
    if w and (w.resetAt or 0) > 0 then
        return math.max(0, w.resetAt - Compat.GetServerTime())
    end
    return Compat.GetSecondsUntilWeeklyReset()
end

local function nameMatches(savedName, inst)
    if not savedName or not inst then
        return false
    end
    local lower = savedName:lower()
    for _, field in ipairs({ "name", "shortName" }) do
        for _, text in pairs(inst[field] or {}) do
            if type(text) == "string" and text:lower() == lower then
                return true
            end
        end
    end
    return false
end

--- Snapshot saved raid lockouts of the current character (UPDATE_INSTANCE_INFO).
function Weekly:SnapshotRaids()
    local w = state()
    if not w then
        return
    end
    local saved = Compat.GetSavedInstances()
    w.raids = {}
    for _, entry in ipairs(ns.DataAPI:GetWeekly()) do
        if entry.kind == "RAID" and entry.instance then
            local inst = ns.DataAPI:GetInstance(entry.instance)
            for _, s in ipairs(saved) do
                local match = (inst and inst.instanceId and s.instanceId == inst.instanceId) or nameMatches(s.name, inst)
                if match and s.locked ~= false then
                    local killed = 0
                    for _, e in ipairs(s.encounters) do
                        if e.killed then
                            killed = killed + 1
                        end
                    end
                    if #s.encounters == 0 then
                        killed = s.progress or 0
                    end
                    w.raids[entry.key] = { killed = killed, total = s.numEncounters > 0 and s.numEncounters or nil }
                end
            end
        end
    end
    ns:Fire("BJ_WEEKLY_CHANGED", "RAIDS")
end

local function bossCount(instanceKey)
    local inst = ns.DataAPI:GetInstance(instanceKey)
    local n = 0
    for _, b in ipairs(inst and inst.bosses or {}) do
        if not b.optional and (b.kind == nil or b.kind == "BOSS") then
            n = n + 1
        end
    end
    return n
end

function Weekly:GetEntries(charKey)
    local out = {}
    local w = state(charKey)
    local c = char(charKey)
    local level = c and c.level or Compat.GetPlayerLevel()
    for _, entry in ipairs(ns.DataAPI:GetWeekly()) do
        if not (entry.minLevel and level and level < entry.minLevel) then
            local e = { key = entry.key, kind = entry.kind, name = Util.Loc(entry.name), entry = entry, info = {} }
            local manual = w and w.done[entry.key]
            if entry.kind == "RAID" then
                local snap = w and w.raids[entry.key]
                e.total = snap and snap.total or bossCount(entry.instance)
                e.killed = snap and snap.killed or 0
                if manual or (e.total > 0 and e.killed >= e.total) then
                    e.status = "DONE"
                elseif e.killed > 0 then
                    e.status = "PARTIAL"
                else
                    e.status = "OPEN"
                end
            elseif entry.kind == "QUEST" then
                local q = entry.quest and ns.DataAPI:GetQuest(entry.quest)
                local qid = q and q.questId
                if manual then
                    e.status = "DONE"
                elseif type(qid) ~= "number" or (charKey and charKey ~= ns.charKey) then
                    e.status = "MANUAL"
                elseif Compat.IsQuestCompleted(qid) then
                    e.status = "DONE"
                elseif Compat.IsOnQuest(qid) then
                    e.status = "ACTIVE"
                else
                    e.status = "OPEN"
                end
            else
                e.status = manual and "DONE" or "MANUAL"
            end
            out[#out + 1] = e
        end
    end
    return out
end

function Weekly:Toggle(key)
    local w = state()
    if not w then
        return
    end
    w.done[key] = not w.done[key] or nil
    ns:Fire("BJ_WEEKLY_CHANGED", key)
end

function Weekly:OnEnable()
    self:CheckReset()
    Compat.RequestRaidInfo()
    ns:RegisterEvent("UPDATE_INSTANCE_INFO", self, Compat.Debounce(0.5, function() Weekly:SnapshotRaids() end))
    ns:RegisterEvent("QUEST_TURNED_IN", self, function() ns:Fire("BJ_WEEKLY_CHANGED", "QUEST") end)
    ns:RegisterEvent("BOSS_KILL", self, function() Compat.RequestRaidInfo() end)
    Compat.NewTicker(60, function() Weekly:CheckReset() end)
end
