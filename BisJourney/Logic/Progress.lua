--[[
    BiS Journey – Logic/Progress.lua
    Per build/phase progress: slot states (paired slots FINGER/TRINKET have 2 targets), "covered" slots
    (equipped item is on a later-phase list of the same build), two-hander rule (an obtained two-handed
    MAIN_HAND entry also fills OFF_HAND with its value), value-weighted percentage and WhoNeeds(itemId)
    across all characters' selected builds. No frames.

      Progress:GetSlotState(build, phase, slot, charKey?)
      Progress:GetBuildProgress(build, phase, charKey?) → { percent, bisOwned, bisTotal, slotsDone, slotsTotal, pending }
      Progress:WhoNeeds(itemId) → { {charKey, isCurrentChar, buildKey, phase, slot, rank, value} }
      Progress:IsUpgrade(itemId, charKey?)

    Slots without any list entry (data gap) do not count towards the percentage.
    Caches per character; invalidated on inventory/builds/phase/custom-list changes → BJ_PROGRESS_CHANGED.

    Spec: docs/claude/SPEC_LOGIC.md §6
]]
local _, ns = ...
local Compat = ns.Compat

local Progress = ns:NewModule("Progress")
ns.Progress = Progress

local cache = {} -- [charKey] = { slot = {}, build = {} }
local whoCache = {}

function Progress:Invalidate()
    cache = {}
    whoCache = {}
end

local function charKeyOf(charKey)
    return charKey or ns.charKey or "?"
end

local function bucket(charKey)
    local key = charKeyOf(charKey)
    local b = cache[key]
    if not b then
        b = { slot = {}, build = {} }
        cache[key] = b
    end
    return b
end

local function targetsFor(slot)
    return Compat.PAIRED_SLOTS[slot] and 2 or 1
end
Progress.TargetsFor = targetsFor

local function isTwoHand(itemId)
    local equipLoc = ns.ItemCache:GetEquipLoc(itemId)
    return equipLoc == "INVTYPE_2HWEAPON"
end
Progress.IsTwoHand = isTwoHand

--- Is any equipped item of this slot listed in a later phase of the build?
local function coveredItems(buildKey, phase, slot, equippedIds)
    local covered = {}
    if #equippedIds == 0 then
        return covered
    end
    local phaseInfo = ns.DataAPI:GetPhase(phase)
    local order = phaseInfo and phaseInfo.order or 0
    local r = ns.Builds:Resolve(buildKey)
    for phaseKey, p in pairs(r and r.phases or {}) do
        local info = ns.DataAPI:GetPhase(phaseKey)
        if info and (info.order or 0) > order then
            for _, e in ipairs(p.slots[slot] or {}) do
                for _, id in ipairs(equippedIds) do
                    if e.item == id then
                        covered[id] = true
                    end
                end
            end
        end
    end
    return covered
end

local function computeSlot(buildKey, phase, slot, charKey)
    local Inv = ns.Inventory
    local entries = {}
    local targets = targetsFor(slot)
    local obtainedValues = {}
    local credit = {} -- [itemId] = value credited for this slot
    local bisCount, bisObtained = 0, 0
    for _, e in ipairs(ns.Builds:GetSlotEntries(buildKey, phase, slot)) do
        local status = Inv:GetStatus(e.item, charKey)
        local obtained = Inv:IsObtained(e.item, charKey)
        local st = (status == "EQUIPPED" and obtained) and "EQUIPPED" or (obtained and "OWNED" or "MISSING")
        entries[#entries + 1] = { item = e.item, rank = e.rank, value = e.value, note = e.note, custom = e.custom, status = st }
        if e.rank == "BIS" then
            bisCount = bisCount + 1
            if obtained then
                bisObtained = bisObtained + 1
            end
        end
        if obtained then
            -- one credit per item id: the best value it reaches in this list
            credit[e.item] = math.max(credit[e.item] or 0, e.value)
        end
    end
    local equipped = Inv:GetEquippedInSlot(slot, charKey)
    local covered = coveredItems(buildKey, phase, slot, equipped)
    local copies = {}
    for _, id in ipairs(equipped) do
        copies[id] = (copies[id] or 0) + 1
    end
    -- An equipped item listed in a later phase covers this target with 100 – but it is the same physical
    -- item as a matching entry above, so it replaces that credit instead of adding a second one.
    local coveredCount = 0
    for id in pairs(covered) do
        credit[id] = 100
        coveredCount = coveredCount + (copies[id] or 1)
    end
    -- Each physical copy fills at most one target: equipped copies count individually (two identical
    -- non-unique rings), an owned but unequipped item counts once.
    local ids = {}
    for id in pairs(credit) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        for _ = 1, math.max(1, copies[id] or 0) do
            obtainedValues[#obtainedValues + 1] = credit[id]
        end
    end
    local twoHand
    if slot == "OFF_HAND" then
        -- two-hander rule: best obtained MAIN_HAND entry is a two-hander → fills OFF_HAND too
        local best
        for _, e in ipairs(ns.Builds:GetSlotEntries(buildKey, phase, "MAIN_HAND")) do
            if Inv:IsObtained(e.item, charKey) and (not best or e.value > best.value) then
                best = e
            end
        end
        if best and isTwoHand(best.item) then
            twoHand = best
            obtainedValues[#obtainedValues + 1] = best.value
        end
    end
    table.sort(obtainedValues, function(a, b) return a > b end)
    local best = {}
    for i = 1, targets do
        best[i] = obtainedValues[i] or 0
    end
    local neededBis = math.min(targets, bisCount)
    local done = (bisCount > 0 and bisObtained >= neededBis and best[targets] >= 100) or false
    local isCovered = coveredCount >= targets or (twoHand ~= nil and twoHand.rank == "BIS")
    local nextUpgrade
    local floor = best[targets]
    for _, e in ipairs(entries) do
        if e.status == "MISSING" and e.value > floor then
            local tier = ns.Effort and ns.Effort.ForItem and ns.Effort:ForItem(e.item, charKey).tier or 3
            local score = (e.value - floor) / tier
            if not nextUpgrade or score > nextUpgrade.score then
                nextUpgrade = { entry = e, score = score }
            end
        end
    end
    return {
        entries = entries,
        targets = targets,
        bestOwnedValues = best,
        done = done,
        covered = isCovered,
        twoHand = twoHand,
        bisCount = bisCount,
        bisObtained = math.min(bisObtained, neededBis),
        neededBis = neededBis,
        equipped = equipped,
        nextUpgrade = nextUpgrade and nextUpgrade.entry or nil,
        empty = #entries == 0 and twoHand == nil,
    }
end

function Progress:GetSlotState(buildKey, phase, slot, charKey)
    local b = bucket(charKey)
    local key = buildKey .. "|" .. phase .. "|" .. slot
    local s = b.slot[key]
    if not s then
        s = computeSlot(buildKey, phase, slot, charKey)
        b.slot[key] = s
    end
    return s
end

function Progress:GetBuildProgress(buildKey, phase, charKey)
    local b = bucket(charKey)
    local key = tostring(buildKey) .. "|" .. tostring(phase)
    local p = b.build[key]
    if p then
        return p
    end
    p = { percent = 0, bisOwned = 0, bisTotal = 0, slotsDone = 0, slotsTotal = 0, pending = 0 }
    if buildKey and ns.Builds:Resolve(buildKey) then
        local sum, targets = 0, 0
        for _, slot in ipairs(Compat.SLOT_ORDER) do
            local s = self:GetSlotState(buildKey, phase, slot, charKey)
            if not s.empty then
                p.slotsTotal = p.slotsTotal + 1
                p.bisTotal = p.bisTotal + s.neededBis
                p.bisOwned = p.bisOwned + s.bisObtained
                targets = targets + s.targets
                for i = 1, s.targets do
                    sum = sum + (s.covered and 100 or math.min(100, s.bestOwnedValues[i] or 0))
                end
                if s.done or s.covered then
                    p.slotsDone = p.slotsDone + 1
                end
            end
        end
        p.percent = targets > 0 and sum / (100 * targets) or 0
        p.pending = #ns.Builds:GetPending(buildKey, phase)
    end
    b.build[key] = p
    return p
end

--- Is the item an upgrade for any selected build of the character?
function Progress:IsUpgrade(itemId, charKey)
    for _, need in ipairs(self:WhoNeeds(itemId)) do
        if need.charKey == charKeyOf(charKey) then
            return true
        end
    end
    return false
end

--- Every character whose selected builds list the item as an upgrade it does not own yet.
function Progress:WhoNeeds(itemId)
    local cached = whoCache[itemId]
    if cached then
        return cached
    end
    local list = {}
    local usage = ns.Builds:GetUsage(itemId)
    if #usage > 0 then
        for _, charKey in ipairs(ns:GetModule("DB"):GetChars()) do
            local c = ns.db.chars[charKey]
            if c.builds and next(c.builds) and not ns.Inventory:IsObtained(itemId, charKey) then
                local phase = ns.Builds:GetPhase(charKey)
                for _, u in ipairs(usage) do
                    if u.phase == phase and c.builds[u.build] then
                        local s = self:GetSlotState(u.build, phase, u.slot, charKey)
                        if not s.covered and u.value > (s.bestOwnedValues[s.targets] or 0) then
                            list[#list + 1] = {
                                charKey = charKey, isCurrentChar = charKey == ns.charKey, class = c.class,
                                buildKey = u.build, phase = phase, slot = u.slot, rank = u.rank, value = u.value,
                            }
                        end
                    end
                end
            end
        end
        table.sort(list, function(a, b)
            if a.isCurrentChar ~= b.isCurrentChar then
                return a.isCurrentChar
            end
            if a.value ~= b.value then
                return a.value > b.value
            end
            return a.charKey .. a.buildKey < b.charKey .. b.buildKey
        end)
    end
    whoCache[itemId] = list
    return list
end

function Progress:OnInitialize()
    local function invalidate()
        Progress:Invalidate()
        ns:Fire("BJ_PROGRESS_CHANGED")
    end
    for _, msg in ipairs({ "BJ_INVENTORY_CHANGED", "BJ_BUILDS_CHANGED", "BJ_PHASE_CHANGED", "BJ_CUSTOMLIST_CHANGED", "BJ_CHAR_RESET" }) do
        ns:On(msg, self, invalidate)
    end
    ns:On("BJ_ITEMS_LOADED", self, function()
        -- equipLoc of two-handers may only be known after loading; cheap to recompute
        Progress:Invalidate()
    end)
end
