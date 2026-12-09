--[[
    BiS Journey – Input/ConsolePort.lua
    Optional integration: if ConsolePort is loaded, register BiS Journey frames with its interface cursor and
    disable native focus handling when controller.mode resolves to CONSOLEPORT.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §18
    Milestone: M8
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("ConsolePortBridge")
