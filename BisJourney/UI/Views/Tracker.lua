--[[
    BiS Journey – UI/Views/Tracker.lua
    Shopping list (aggregated reagents vs. bags/bank), reputation bars to target standing, currency goals, weekly checklist.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §6
    Milestone: M7
    STATUS: placeholder view until M7.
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

ns.UI:RegisterView("TRACKER", View)
