--[[
    BiS Journey – Logic/InstanceTracker.lua
    Detects instance entry (GetInstanceInfo instanceID), boss kills (ENCOUNTER_END / BOSS_KILL), subzone/floor changes.
    Maintains the current run and the 'next boss'. Unit GUIDs/names are SECRET inside instances on Forever –
    never rely on them; guard every value with ns.Compat.IsSecret. Fires BJ_INSTANCE_ENTERED, BJ_NEXT_BOSS.

    Spec: docs/claude/SPEC_LOGIC.md §12
    Milestone: M9
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("InstanceTracker")
