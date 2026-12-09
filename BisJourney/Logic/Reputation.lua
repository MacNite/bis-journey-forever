--[[
    BiS Journey – Logic/Reputation.lua
    Faction standings by factionId (C_Reputation / GetFactionInfoByID wrapper), progress to target standing,
    UPDATE_FACTION handling. Used by Effort, Routes, Tracker view.

    Spec: docs/claude/SPEC_LOGIC.md §10.2
    Milestone: M4
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Reputation")
