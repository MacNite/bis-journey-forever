--[[
    BiS Journey – Core/ItemCache.lua
    Asynchronous item data loading. Wraps Item:CreateFromItemID(id):ContinueOnItemLoad (ItemMixin),
    fallback C_Item.RequestLoadItemDataByID + GET_ITEM_INFO_RECEIVED(itemId, success).
    API: ItemCache:Request(ids, callback?), :GetName(id), :GetLink(id), :GetQuality(id), :GetIcon(id),
         :GetClientName(id) (nil while loading), :IsInvalid(id), :GetInvalidIds().
    Batches requests (≤ 50 per frame), de-duplicates, never blocks the UI; completions are coalesced
    into one BJ_ITEMS_LOADED(ids) per frame. success == false → id marked invalid (does not exist on
    this client) – listed in Settings → Data as feedback for the research data.

    Spec: docs/claude/SPEC_LOGIC.md §14
]]
local _, ns = ...
local Compat = ns.Compat
local Util = ns.Util

local ItemCache = ns:NewModule("ItemCache")
ns.ItemCache = ItemCache

local BATCH = 50

local queue = {} -- ids waiting to be requested
local queued = {} -- [id] = true while queued or in flight
local callbacks = {} -- [id] = { fn, ... }
local loadedBatch = {} -- ids completed this frame
local invalid = {} -- [id] = true
local flushScheduled, pumpScheduled = false, false

ItemCache.BATCH = BATCH

local function isCached(id)
    return Compat.GetItemInfo(id) ~= nil
end

local function flushLoaded()
    flushScheduled = false
    if #loadedBatch == 0 then
        return
    end
    local ids = loadedBatch
    loadedBatch = {}
    ns:Fire("BJ_ITEMS_LOADED", ids)
end

local function complete(id, success)
    if not queued[id] then
        return
    end
    queued[id] = nil
    if success == false then
        if not invalid[id] then
            invalid[id] = true
            ns:Debug("invalid item id", id)
        end
    end
    local fns = callbacks[id]
    callbacks[id] = nil
    if fns then
        for _, fn in ipairs(fns) do
            local ok, err = pcall(fn, id, success ~= false)
            if not ok then
                geterrorhandler()(err)
            end
        end
    end
    loadedBatch[#loadedBatch + 1] = id
    if not flushScheduled then
        flushScheduled = true
        Compat.After(0, flushLoaded)
    end
end
ItemCache._Complete = complete -- tests

local function requestOne(id)
    local ItemMixin = _G.Item
    if ItemMixin and ItemMixin.CreateFromItemID then
        local ok, item = pcall(ItemMixin.CreateFromItemID, ItemMixin, id)
        if ok and item then
            if item.IsItemEmpty and item:IsItemEmpty() then
                complete(id, false)
                return
            end
            local okLoad = pcall(item.ContinueOnItemLoad, item, function()
                complete(id, true)
            end)
            if okLoad then
                return
            end
        end
    end
    if Compat.DoesItemExist(id) == false then
        complete(id, false)
        return
    end
    Compat.RequestLoadItemData(id)
    -- completion via GET_ITEM_INFO_RECEIVED
end

local function pump()
    pumpScheduled = false
    local n = 0
    while #queue > 0 and n < BATCH do
        local id = table.remove(queue, 1)
        n = n + 1
        if isCached(id) then
            complete(id, true)
        else
            requestOne(id)
        end
    end
    if #queue > 0 and not pumpScheduled then
        pumpScheduled = true
        Compat.After(0, pump)
    end
end

--- Request item data for one id or a list; callback(id, success) per id (also for cached ids).
function ItemCache:Request(ids, callback)
    if type(ids) ~= "table" then
        ids = { ids }
    end
    for _, id in ipairs(ids) do
        if type(id) == "number" then
            if invalid[id] then
                if callback then
                    callback(id, false)
                end
            elseif not queued[id] and isCached(id) then
                if callback then
                    callback(id, true)
                end
            else
                if callback then
                    callbacks[id] = callbacks[id] or {}
                    table.insert(callbacks[id], callback)
                end
                if not queued[id] then
                    queued[id] = true
                    queue[#queue + 1] = id
                end
            end
        end
    end
    if #queue > 0 and not pumpScheduled then
        pumpScheduled = true
        Compat.After(0, pump)
    end
end

function ItemCache:OnInitialize()
    ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", self, function(_, _, itemId, success)
        itemId = Compat.Safe(itemId)
        if type(itemId) == "number" then
            complete(itemId, success ~= false)
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Getters (data fallbacks while loading)
-- ---------------------------------------------------------------------------

--- Client-localized name or nil if not cached.
function ItemCache:GetClientName(id)
    local name = Compat.GetItemInfo(id)
    return type(name) == "string" and name or nil
end

function ItemCache:GetName(id)
    local name = self:GetClientName(id)
    if name then
        return name
    end
    local item = ns.DataAPI and ns.DataAPI:GetItem(id)
    if item and item.name then
        return Util.Loc(item.name)
    end
    return "item:" .. tostring(id)
end

local QUALITY_BY_NAME = { POOR = 0, COMMON = 1, UNCOMMON = 2, RARE = 3, EPIC = 4, LEGENDARY = 5, ARTIFACT = 6 }
ItemCache.QUALITY_BY_NAME = QUALITY_BY_NAME

function ItemCache:GetQuality(id)
    local _, _, quality = Compat.GetItemInfo(id)
    if type(quality) == "number" then
        return quality
    end
    local item = ns.DataAPI and ns.DataAPI:GetItem(id)
    return item and QUALITY_BY_NAME[item.quality or ""] or 1
end

function ItemCache:GetLink(id)
    local _, link = Compat.GetItemInfo(id)
    if type(link) == "string" then
        return link
    end
    local _, _, _, hex = Compat.GetItemQualityColor(self:GetQuality(id))
    return ("|c%s|Hitem:%d::::::::::::|h[%s]|h|r"):format(hex or "ffffffff", id, self:GetName(id))
end

function ItemCache:GetIcon(id)
    return Compat.GetItemIcon(id) or 134400 -- INV_Misc_QuestionMark file id
end

function ItemCache:GetItemLevel(id)
    local _, _, _, ilvl = Compat.GetItemInfo(id)
    if type(ilvl) == "number" then
        return ilvl
    end
    local item = ns.DataAPI and ns.DataAPI:GetItem(id)
    return item and item.itemLevel or nil
end

function ItemCache:GetEquipLoc(id)
    local _, _, _, equipLoc = Compat.GetItemInfoInstant(id)
    if type(equipLoc) == "string" and equipLoc ~= "" then
        return equipLoc
    end
    local item = ns.DataAPI and ns.DataAPI:GetItem(id)
    return item and item.equipLoc or nil
end

function ItemCache:IsInvalid(id)
    return invalid[id] == true
end

function ItemCache:GetInvalidIds()
    local list = {}
    for id in pairs(invalid) do
        list[#list + 1] = id
    end
    table.sort(list)
    return list
end

function ItemCache:_Reset() -- tests
    queue, queued, callbacks, loadedBatch, invalid = {}, {}, {}, {}, {}
    flushScheduled, pumpScheduled = false, false
end
