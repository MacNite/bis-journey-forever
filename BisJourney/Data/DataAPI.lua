--[[
    BiS Journey – Data/DataAPI.lua
    Read-only access to the generated tables in ns.Data (Meta.lua, World.lua, Items.lua, Builds/*.lua).
    Builds indexes once at OnInitialize: item -> sources, instance/boss -> items, quest -> items, npc -> items,
    faction -> items, profession -> items, buildKey -> class. All other modules use this API, never ns.Data directly.

    Spec: docs/claude/SPEC_LOGIC.md §1
    Milestone: M1
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("DataAPI")
