--[[
    BiS Journey – UI/Tooltip.lua
    Adds 'BiS Journey: ★ BIS for Restoration (Hands) · also: Alt-Name' lines to item tooltips
    (TooltipDataProcessor.AddTooltipPostCall when available, guarded against forbidden/secret data).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §11
    Milestone: M9
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Tooltip")
