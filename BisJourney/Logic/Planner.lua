--[[
    BiS Journey – Logic/Planner.lua
    Next-step engine: pinned goals first, then activities ranked by upgrade value per effort, grouped by location
    ('Run Stratholme: 3 items for you'). Exposes Planner:GetNextSteps(n) for Journey view, LDB text and /bis next.

    Spec: docs/claude/SPEC_LOGIC.md §8
    Milestone: M6
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Planner")
