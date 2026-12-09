--[[
    BiS Journey – Core/ItemCache.lua
    Asynchronous item data loading. Wraps Item:CreateFromItemID(id):ContinueOnItemLoad / GET_ITEM_INFO_RECEIVED.
    API: ItemCache:Request(ids, callback), ItemCache:GetName(id), :GetLink(id), :GetQuality(id), :GetIcon(id).
    Batches requests (max ~50 per frame), de-duplicates, never blocks the UI; views re-render on BJ_ITEMS_LOADED.

    Spec: docs/claude/SPEC_LOGIC.md §14
    Milestone: M1
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("ItemCache")
