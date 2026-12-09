--[[
    BiS Journey – UI/Views/LootBrowser.lua
    AtlasLoot-style browser: category (Dungeons, Raids, Quests, Crafting, Reputation, Vendors) -> source -> items,
    relevance highlighting for selected builds and alts, 'browse other classes' toggle.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §4
    Milestone: M5
    STATUS: placeholder view until M5.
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

ns.UI:RegisterView("LOOT", View)
