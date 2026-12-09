--[[
    BiS Journey – Logic/Progress.lua
    Per build/phase/slot status: EQUIPPED, OWNED, MISSING, plus 'covered' when a better list item is equipped.
    Completion percentage per build/phase, account-wide 'needed by' lookups for tooltips/popups.

    Spec: docs/claude/SPEC_LOGIC.md §6
    Milestone: M4
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Progress")
