--[[
    BiS Journey – Logic/CustomLists.lua
    User overrides per build/phase/slot, stored account-wide in BisJourneyDB.customLists:

      CustomSlot = { mode = "PATCH" | "REPLACE",
                     add = { {item=123, rank="ALT", value=88?, position=2?} },
                     remove = { [itemId] = true },
                     rank = { [itemId] = "BIS" },      -- re-rank base entries
                     order = { itemId, ... } }         -- explicit order (Move)

    Builds:Resolve calls CustomLists:Apply(key, resolved) before sorting by rank (stable within a rank).
    Items unknown to the data library are allowed ("custom item – no source data"); the equip location must
    fit the slot when the client knows it. No frames.

      AddEntry(build, phase, slot, itemId, rank, position) → ok, reason   RemoveEntry(build, phase, slot, itemId)
      SetRank(build, phase, slot, itemId, rank)   Move(build, phase, slot, itemId, delta)
      ResetSlot(build, phase, slot)   ResetBuild(build)   IsCustomized(build, phase?, slot?)   GetCustomItems()

    Spec: docs/claude/SPEC_LOGIC.md §4.3
]]
local _, ns = ...
local Compat = ns.Compat

local CL = ns:NewModule("CustomLists")
ns.CustomLists = CL

local RANKS = { BIS = true, ALT = true, EASY = true }
CL.RANKS = RANKS

local function store()
    return ns.db and ns.db.customLists or {}
end

local function slotTable(build, phase, slot, create)
    local s = store()
    if create then
        s[build] = s[build] or {}
        s[build][phase] = s[build][phase] or {}
        s[build][phase][slot] = s[build][phase][slot] or { mode = "PATCH", add = {}, remove = {}, rank = {} }
        local t = s[build][phase][slot]
        t.add, t.remove, t.rank = t.add or {}, t.remove or {}, t.rank or {}
        return t
    end
    return s[build] and s[build][phase] and s[build][phase][slot] or nil
end

local function cleanup(build, phase, slot)
    local s = store()
    local t = slotTable(build, phase, slot)
    if t and t.mode ~= "REPLACE" and #t.add == 0 and next(t.remove) == nil and next(t.rank) == nil and not t.order then
        s[build][phase][slot] = nil
    end
    if s[build] and s[build][phase] and next(s[build][phase]) == nil then
        s[build][phase] = nil
    end
    if s[build] and next(s[build]) == nil then
        s[build] = nil
    end
end

local function changed()
    -- Builds must be invalidated before listeners (Progress, Planner, UI) react to the message.
    ns.Builds:Invalidate()
    ns:Fire("BJ_CUSTOMLIST_CHANGED")
end

--- Merge the overrides into a resolved build (called by Builds:Resolve before sorting).
function CL:Apply(buildKey, resolved)
    local overrides = store()[buildKey]
    if not overrides then
        return
    end
    for phase, slots in pairs(overrides) do
        resolved.phases[phase] = resolved.phases[phase] or { slots = {}, pending = {} }
        local p = resolved.phases[phase]
        for slot, t in pairs(slots) do
            local base = p.slots[slot] or {}
            local out = {}
            if t.mode ~= "REPLACE" then
                for _, e in ipairs(base) do
                    if not (t.remove and t.remove[e.item]) then
                        local copy = {}
                        for k, v in pairs(e) do
                            copy[k] = v
                        end
                        if t.rank and t.rank[e.item] then
                            copy.rank = t.rank[e.item]
                            copy.value = nil
                            copy.custom = true
                        end
                        out[#out + 1] = copy
                    end
                end
            end
            for _, a in ipairs(t.add or {}) do
                local exists = false
                for _, e in ipairs(out) do
                    if e.item == a.item then
                        exists = true
                    end
                end
                if not exists then
                    local entry = { item = a.item, rank = a.rank, value = a.value, custom = true }
                    local pos = a.position and math.max(1, math.min(a.position, #out + 1)) or (#out + 1)
                    table.insert(out, pos, entry)
                end
            end
            if t.order then
                local index = {}
                for i, id in ipairs(t.order) do
                    index[id] = i
                end
                for i, e in ipairs(out) do
                    e._o = index[e.item] or (1000 + i)
                end
                table.sort(out, function(a, b) return a._o < b._o end)
                for _, e in ipairs(out) do
                    e._o = nil
                end
            end
            p.slots[slot] = out
        end
    end
end

--- Does the item fit the slot? nil equipLoc (not known to the client yet) → allowed.
function CL.Fits(itemId, slot)
    local equipLoc = ns.ItemCache:GetEquipLoc(itemId)
    if not equipLoc then
        return ns.DataAPI:GetItem(itemId) == nil -- unknown custom item: allowed; known non-equippable: no
    end
    return Compat.SLOT_EQUIPLOCS[slot] ~= nil and Compat.SLOT_EQUIPLOCS[slot][equipLoc] == true
end

function CL:AddEntry(build, phase, slot, itemId, rank, position)
    if type(itemId) ~= "number" or not RANKS[rank] or not Compat.SLOT_EQUIPLOCS[slot] then
        return false, "INVALID"
    end
    if not ns.DataAPI:GetBuild(build) then
        return false, "BUILD"
    end
    if not CL.Fits(itemId, slot) then
        return false, "SLOT"
    end
    local t = slotTable(build, phase, slot, true)
    t.remove[itemId] = nil
    -- already a base entry → re-rank instead of adding a duplicate
    local base = false
    local raw = ns.Builds.ResolveRaw(build)
    local rawPhase = raw and raw.phases[phase]
    for _, e in ipairs(rawPhase and rawPhase.slots and rawPhase.slots[slot] or {}) do
        if e.item == itemId then
            base = true
        end
    end
    if base then
        t.rank[itemId] = rank
    else
        for i = #t.add, 1, -1 do
            if t.add[i].item == itemId then
                table.remove(t.add, i)
            end
        end
        t.add[#t.add + 1] = { item = itemId, rank = rank, position = position }
    end
    changed()
    return true
end

function CL:RemoveEntry(build, phase, slot, itemId)
    local t = slotTable(build, phase, slot, true)
    local wasAdded = false
    for i = #t.add, 1, -1 do
        if t.add[i].item == itemId then
            table.remove(t.add, i)
            wasAdded = true
        end
    end
    t.rank[itemId] = nil
    if not wasAdded then
        t.remove[itemId] = true
    end
    cleanup(build, phase, slot)
    changed()
    return true
end

function CL:SetRank(build, phase, slot, itemId, rank)
    if not RANKS[rank] then
        return false
    end
    local t = slotTable(build, phase, slot, true)
    for _, a in ipairs(t.add) do
        if a.item == itemId then
            a.rank = rank
            changed()
            return true
        end
    end
    t.rank[itemId] = rank
    changed()
    return true
end

--- Move an entry up (-1) / down (+1) among the entries of the same rank.
function CL:Move(build, phase, slot, itemId, delta)
    local list = ns.Builds:GetSlotEntries(build, phase, slot)
    local idx
    for i, e in ipairs(list) do
        if e.item == itemId then
            idx = i
        end
    end
    local target = idx and idx + delta
    if not idx or not list[target] or list[target].rank ~= list[idx].rank then
        return false
    end
    local order = {}
    for i, e in ipairs(list) do
        order[i] = e.item
    end
    order[idx], order[target] = order[target], order[idx]
    local t = slotTable(build, phase, slot, true)
    t.order = order
    changed()
    return true
end

function CL:ResetSlot(build, phase, slot)
    local s = store()
    if s[build] and s[build][phase] then
        s[build][phase][slot] = nil
    end
    cleanup(build, phase, slot)
    changed()
end

function CL:ResetBuild(build)
    store()[build] = nil
    changed()
end

function CL:ResetAll()
    if ns.db then
        ns.db.customLists = {}
    end
    changed()
end

function CL:IsCustomized(build, phase, slot)
    local b = store()[build]
    if not b then
        return false
    end
    if not phase then
        return next(b) ~= nil
    end
    if not slot then
        return b[phase] ~= nil
    end
    return b[phase] ~= nil and b[phase][slot] ~= nil
end

--- Items added by the user in any custom list (loot browser "Custom" category).
function CL:GetCustomItems()
    local ids, seen = {}, {}
    for _, phases in pairs(store()) do
        for _, slots in pairs(phases) do
            for _, t in pairs(slots) do
                for _, a in ipairs(t.add or {}) do
                    if not seen[a.item] then
                        seen[a.item] = true
                        ids[#ids + 1] = a.item
                    end
                end
            end
        end
    end
    table.sort(ids)
    return ids
end

--- Replace the overrides of one build (import).
function CL:SetBuildLists(build, lists)
    store()[build] = lists
    changed()
end

function CL:GetBuildLists(build)
    return store()[build]
end
