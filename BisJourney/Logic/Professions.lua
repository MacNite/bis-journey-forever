--[[
    BiS Journey – Logic/Professions.lua
    Detects professions and skill levels (Compat wrapper: GetProfessions/GetProfessionInfo or GetSkillLineInfo).
    Snapshot in ns.char.professions; used by Effort (can I craft it myself?) and Routes (PROFESSION steps).

    Spec: docs/claude/SPEC_LOGIC.md §10.1
    Milestone: M4
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Professions")
