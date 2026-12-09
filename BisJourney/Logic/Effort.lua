--[[
    BiS Journey – Logic/Effort.lua
    Hybrid effort model: computed tier 1..5 from sources (type, group size, drop chance, requirements, character
    context such as known profession/standing), overridden by item.effortOverride.

    Spec: docs/claude/SPEC_LOGIC.md §7
    Milestone: M6
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Effort")
