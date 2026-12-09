--[[
    BiS Journey – UI/Waypoints.lua
    Sets waypoints for quest givers, vendors and instance entrances: TomTom if installed, else Blizzard user waypoint
    (C_Map.SetUserWaypoint + C_SuperTrack), else print coordinates.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §13
    Milestone: M9
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Waypoints")
