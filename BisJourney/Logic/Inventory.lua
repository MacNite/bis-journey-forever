--[[
    BiS Journey – Logic/Inventory.lua
    Ownership detection: scans equipped items, bags and (while open) the bank for tracked item ids
    (every item in any build or custom list, reagents of crafted items, currency items). Results persist per character
    (char.owned, char.equipped) so alts are known on every character. Manual toggle wins over scans.

      Inventory:IsObtained(itemId, charKey?)   manual[id] if set, else owned[id] ~= nil
      Inventory:GetStatus(itemId, charKey?)    "EQUIPPED" | "OWNED" | nil
      Inventory:SetManual(itemId, true|false|nil) / :ToggleManual(itemId)
      Inventory:GetCount(itemId)               bags + bank (reagents)
      Inventory:GetEquippedInSlot(slot, charKey?) → { itemIds } for the build slot
      Inventory:WhereElse(itemId)              → { {charKey, status} } other characters owning it
    Scans are throttled (≥ 0.5 s via C_Timer), never in combat (queued until PLAYER_REGEN_ENABLED).
    Fires BJ_INVENTORY_CHANGED(changedIds) only when something changed.

    Spec: docs/claude/SPEC_LOGIC.md §5
]]
local _, ns = ...
local Compat = ns.Compat

local Inventory = ns:NewModule("Inventory")
ns.Inventory = Inventory

local THROTTLE = 0.5
local scanPending = false
local queuedForCombat = false
local bankOpen = false

local function char(charKey)
    if charKey and ns.db and ns.db.chars then
        return ns.db.chars[charKey]
    end
    return ns.char
end

--- Set of tracked ids (lazy): build entries, reagents, currency items and the user's custom-list items.
function Inventory:GetTracked()
    if not self.tracked then
        local t = {}
        for id in pairs(ns.DataAPI:GetTrackedIds()) do
            t[id] = true
        end
        for _, cur in pairs(ns.DataAPI:GetAllCurrencies()) do
            if cur.kind == "ITEM" and type(cur.itemId) == "number" then
                t[cur.itemId] = true
            end
        end
        if ns.CustomLists and ns.CustomLists.GetCustomItems then
            for _, id in ipairs(ns.CustomLists:GetCustomItems()) do
                t[id] = true
            end
        end
        self.tracked = t
    end
    return self.tracked
end

--- Drop the tracked set (custom lists / data changed); the next scan rebuilds it.
function Inventory:InvalidateTracked()
    self.tracked = nil
end

local RANK = { EQUIPPED = 3, BAGS = 2, BANK = 1 }

--- Full scan; returns the list of changed ids (and fires BJ_INVENTORY_CHANGED if any).
--- c.owned[id] = best location (EQUIPPED > BAGS > BANK); c.bank[id] = stack total seen at the last bank
--- visit (kept independently, so a bank copy survives when a bag copy disappears); c.counts[id] = stack
--- total in equipped + bags (+ bank snapshot): a count change is a change, too (reagent shopping list).
function Inventory:Scan()
    local c = ns.char
    if not c then
        return {}
    end
    local tracked = self:GetTracked()
    local found = {}
    local counts = {}
    local equipped = {}
    local function mark(id, where, n)
        if id and tracked[id] then
            counts[id] = (counts[id] or 0) + (n or 1)
            if RANK[where] > (RANK[found[id]] or 0) then
                found[id] = where
            end
        end
    end
    for _, slot in ipairs(Compat.SLOT_ORDER) do
        for _, slotId in ipairs(Compat.GetSlotIds(slot)) do
            local id = Compat.GetEquippedItemId(slotId)
            if type(id) == "number" then
                equipped[slotId] = id
                mark(id, "EQUIPPED")
            end
        end
    end
    for _, bag in ipairs(Compat.GetBagIds()) do
        for slot = 1, Compat.GetContainerNumSlots(bag) do
            local id = Compat.GetContainerItemID(bag, slot)
            if id and tracked[id] then
                mark(id, "BAGS", Compat.GetContainerItemCount(bag, slot))
            end
        end
    end
    if not c.bank then
        -- migrate saved variables from before the bank snapshot existed
        c.bank = {}
        for id, where in pairs(c.owned or {}) do
            if where == "BANK" then
                c.bank[id] = 1
            end
        end
    end
    if bankOpen then
        local bank = {}
        for _, bag in ipairs(Compat.GetBankBagIds()) do
            for slot = 1, Compat.GetContainerNumSlots(bag) do
                local id = Compat.GetContainerItemID(bag, slot)
                if id and tracked[id] then
                    bank[id] = (bank[id] or 0) + Compat.GetContainerItemCount(bag, slot)
                end
            end
        end
        c.bank = bank
    end
    -- bank contents persist until the next bank visit
    for id, n in pairs(c.bank) do
        if tracked[id] then
            mark(id, "BANK", n)
        end
    end
    local changed, seen = {}, {}
    local oldCounts = c.counts or {}
    local function add(id)
        if not seen[id] then
            seen[id] = true
            changed[#changed + 1] = id
        end
    end
    for id, where in pairs(found) do
        if c.owned[id] ~= where or (c.counts and oldCounts[id] ~= counts[id]) then
            add(id)
        end
    end
    for id in pairs(c.owned) do
        if not found[id] then
            add(id)
        end
    end
    local equippedChanged = false
    c.equipped = c.equipped or {}
    for slotId, id in pairs(equipped) do
        if c.equipped[slotId] ~= id then
            equippedChanged = true
        end
    end
    for slotId in pairs(c.equipped) do
        if not equipped[slotId] then
            equippedChanged = true
        end
    end
    c.owned = found
    c.counts = counts
    c.equipped = equipped
    if #changed > 0 or equippedChanged then
        table.sort(changed)
        ns:Fire("BJ_INVENTORY_CHANGED", changed)
    end
    return changed
end

--- Throttled scan request.
function Inventory:RequestScan(delay)
    if scanPending then
        return
    end
    scanPending = true
    Compat.After(delay or THROTTLE, function()
        scanPending = false
        if Compat.InCombat() then
            queuedForCombat = true
            return
        end
        Inventory:Scan()
    end)
end

function Inventory:IsBankOpen()
    return bankOpen
end

-- ---------------------------------------------------------------------------
-- Queries
-- ---------------------------------------------------------------------------

function Inventory:IsObtained(itemId, charKey)
    local c = char(charKey)
    if not c or not itemId then
        return false
    end
    local m = c.manual and c.manual[itemId]
    if m ~= nil then
        return m
    end
    return c.owned ~= nil and c.owned[itemId] ~= nil
end

function Inventory:GetStatus(itemId, charKey)
    local c = char(charKey)
    if not c or not itemId then
        return nil
    end
    local m = c.manual and c.manual[itemId]
    if m == false then
        return nil
    end
    local where = c.owned and c.owned[itemId]
    if where == "EQUIPPED" then
        return "EQUIPPED"
    end
    if where or m == true then
        return "OWNED"
    end
    return nil
end

function Inventory:SetManual(itemId, value)
    local c = ns.char
    if not c or not itemId then
        return
    end
    if c.manual[itemId] == value then
        return
    end
    c.manual[itemId] = value
    ns:Fire("BJ_INVENTORY_CHANGED", { itemId })
end

--- Flip the obtained state; a manual value equal to the scan result is removed (scan decides again).
function Inventory:ToggleManual(itemId)
    local c = ns.char
    if not c or not itemId then
        return
    end
    local newState = not self:IsObtained(itemId)
    local scanned = c.owned[itemId] ~= nil
    if newState == scanned then
        self:SetManual(itemId, nil)
    else
        self:SetManual(itemId, newState)
    end
end

function Inventory:GetCount(itemId)
    return Compat.GetItemCount(itemId, true)
end

--- Equipped item ids in a build slot (live for the current character, snapshot for alts).
function Inventory:GetEquippedInSlot(slot, charKey)
    local c = char(charKey)
    local ids = {}
    local live = (not charKey or charKey == ns.charKey)
    for _, slotId in ipairs(Compat.GetSlotIds(slot)) do
        local id
        if live then
            id = Compat.GetEquippedItemId(slotId)
        elseif c and c.equipped then
            id = c.equipped[slotId]
        end
        if type(id) == "number" then
            ids[#ids + 1] = id
        end
    end
    return ids
end

--- Other characters that own the item ("on <alt>" hints, never counted as obtained).
function Inventory:WhereElse(itemId)
    local list = {}
    for _, key in ipairs(ns:GetModule("DB"):GetChars()) do
        if key ~= ns.charKey then
            local status = self:GetStatus(itemId, key)
            if status then
                list[#list + 1] = { charKey = key, status = status }
            end
        end
    end
    return list
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

function Inventory:OnEnable()
    local function req()
        Inventory:RequestScan()
    end
    ns:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", self, req)
    ns:RegisterEvent("BAG_UPDATE_DELAYED", self, req)
    ns:RegisterEvent("PLAYERBANKSLOTS_CHANGED", self, req)
    ns:RegisterEvent("BANKFRAME_OPENED", self, function()
        bankOpen = true
        Inventory:RequestScan()
    end)
    ns:RegisterEvent("BANKFRAME_CLOSED", self, function()
        if bankOpen and not Compat.InCombat() then
            Inventory:Scan() -- final scan while the bank data is still available
        end
        bankOpen = false
    end)
    -- custom list edits / imports / resets can add or drop tracked items: rebuild the set and rescan
    local function retrack()
        Inventory:InvalidateTracked()
        Inventory:RequestScan()
    end
    ns:On("BJ_CUSTOMLIST_CHANGED", self, retrack)
    ns:On("BJ_DATA_INDEXED", self, retrack)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", self, function()
        if queuedForCombat then
            queuedForCombat = false
            Inventory:RequestScan()
        end
    end)
    self:RequestScan(2)
end
