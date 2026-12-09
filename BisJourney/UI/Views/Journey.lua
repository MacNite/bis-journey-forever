--[[
    BiS Journey – UI/Views/Journey.lua
    Next steps (Planner), pinned goals, curated route checklist with auto-completion and progress per build.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §5
    Milestone: M6
    STATUS: placeholder view until M6.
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

ns.UI:RegisterView("JOURNEY", View)
