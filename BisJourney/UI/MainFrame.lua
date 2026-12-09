--[[
    BiS Journey – UI/MainFrame.lua
    Main window shell: title bar with build + phase selectors, tab bar, content area, hint bar.
    Movable, scalable, closes with ESC (UISpecialFrames) and B button. Provides ns.UI:Toggle/Show/Hide/ShowNextStep.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2
    Milestone: M2
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("UI")
