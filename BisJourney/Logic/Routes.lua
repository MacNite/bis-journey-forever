--[[
    BiS Journey – Logic/Routes.lua
    Expands curated build routes (incl. shared ROUTE includes) and evaluates step completion
    (quest flagged, standing reached, skill reached, item owned, currency amount, manual TASK ticks).

    Spec: docs/claude/SPEC_LOGIC.md §9
    Milestone: M6
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Routes")
