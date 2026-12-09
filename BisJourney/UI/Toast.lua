--[[
    BiS Journey – UI/Toast.lua
    Non-blocking popup on instance entry and before each boss ('Next: <boss> – 2 items for you, 1 for alts').
    Queued during combat, auto-hide, pin, boss stepper, mode TOAST/MODAL/CHAT/OFF.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §9
    Milestone: M9
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Toast")
