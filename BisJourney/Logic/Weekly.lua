--[[
    BiS Journey – Logic/Weekly.lua
    Weekly reset checklist from data/world/weekly.json: raid lockouts (GetSavedInstanceInfo), weekly quests,
    manual tasks; auto-reset using C_DateAndTime.GetSecondsUntilWeeklyReset.

    Spec: docs/claude/SPEC_LOGIC.md §11
    Milestone: M7
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Weekly")
