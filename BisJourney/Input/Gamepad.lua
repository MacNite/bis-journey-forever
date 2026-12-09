--[[
    BiS Journey – Input/Gamepad.lua
    Controller detection (C_GamePad, GAME_PAD_ACTIVE_CHANGED / GAME_PAD_CONNECTED), button mapping (PAD1..PADDDOWN …),
    glyph style, optional vibration. Decides whether focus highlight + hint bar are shown (mode AUTO).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §15
    Milestone: M8
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Gamepad")
