--[[
    BiS Journey – Logic/Builds.lua
    Resolves a build (extends + user custom lists) into a flat per-phase/per-slot list of entries with default values.
    Manages selected/active builds per character, talent-group (dual spec) linking and default build detection.

    Spec: docs/claude/SPEC_LOGIC.md §4
    Milestone: M3
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Builds")
