--[[
    BiS Journey – Input/FocusManager.lua
    Spatial focus navigation for all BiS Journey frames: widgets register as focusable; D-pad/stick moves focus to
    the nearest widget in that direction; A activates, B goes back, bumpers switch tabs. Uses EnableGamePadButton
    + OnGamePadButtonDown on the active top frame (out of combat only, guarded).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §16
    Milestone: M2/M8
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("FocusManager")
