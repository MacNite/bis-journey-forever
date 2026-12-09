--[[
    BiS Journey – Core/Serializer.lua
    Dependency-free serializer for export/import strings: table -> compact text -> Base64 (prefix 'BJ1:'),
    with checksum. Decoding NEVER uses loadstring; it parses and validates a whitelist of fields.

    Spec: docs/claude/SPEC_LOGIC.md §13
    Milestone: M10
    STATUS: STUB – not implemented yet.
]]
local _, ns = ...
ns:NewModule("Serializer")
