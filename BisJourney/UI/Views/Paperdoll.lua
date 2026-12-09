--[[
    BiS Journey – UI/Views/Paperdoll.lua
    Character-sheet layout: 16 slots around an optional model; each slot shows BIS + ALT + EASY with status.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §3
    Milestone: M4
    STATUS: placeholder view until M4.
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme

local View = {}

function View:Create(parent)
    local fs = Theme.FontString(parent, "GameFontDisableLarge")
    fs:SetPoint("CENTER")
    fs:SetText(L["VIEW_COMING_SOON"])
    self.text = fs
end

function View:GetDefaultFocus()
    return nil
end

function View:GetHints()
    return {}
end

ns.UI:RegisterView("PAPERDOLL", View)
