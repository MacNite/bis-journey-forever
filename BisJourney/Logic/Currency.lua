--[[
    BiS Journey – Logic/Currency.lua
    Amounts for currencies from data/world/currencies.json (GOLD via GetMoney, CURRENCY via C_CurrencyInfo,
    ITEM via GetItemCount incl. bank). Used for Reals goals and vendor costs.

    Spec: docs/claude/SPEC_LOGIC.md §10.3
    Milestone: M4
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Currency")
