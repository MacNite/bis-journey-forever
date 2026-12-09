--[[
    BiS Journey – Logic/Inventory.lua
    Scans equipped items, bags (BAG_UPDATE_DELAYED) and bank (BANKFRAME_OPENED / PLAYERBANKSLOTS_CHANGED).
    Maintains ns.char.owned and the account-wide alt snapshot; fires BJ_INVENTORY_CHANGED (throttled).

    Spec: docs/claude/SPEC_LOGIC.md §5
    Milestone: M4
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Inventory")
