--[[
    BiS Journey – Core/Commands.lua
    All entry points: slash commands, key-binding functions (Bindings.xml) and the
    retail Addon Compartment (minimap addon menu) callbacks referenced in the TOC.
    Keep this thin: it only routes to UI/Logic modules.
]]
local _, ns = ...
local L = ns.L
local Util = ns.Util

local function printStatus()
    local D = ns.Data or {}
    ns:Print(L["STATUS_LINE"]:format(ns.version, D.version or "?", Util.Count(D.Builds), Util.Count(D.Items), Util.Count(D.Instances)))
end

local function printHelp()
    ns:Print(L["HELP_HEADER"])
    print("  " .. L["HELP_TOGGLE"])
    print("  " .. L["HELP_NEXT"])
    print("  " .. L["HELP_VERSION"])
    print("  " .. L["HELP_DEBUG"])
end

--- Open/close the main window (falls back to a status line while the UI is not implemented).
function ns:Toggle()
    if self.UI and self.UI.Toggle then
        self.UI:Toggle()
    else
        printStatus()
        self:Print(L["SKELETON_NOTICE"])
    end
end

function ns:ShowNextStep()
    if self.UI and self.UI.ShowNextStep then
        self.UI:ShowNextStep()
    else
        self:Print(L["SKELETON_NOTICE"])
    end
end

function ns:ShowInstanceLoot()
    if self.UI and self.UI.ShowInstanceLoot then
        self.UI:ShowInstanceLoot()
    else
        self:Print(L["SKELETON_NOTICE"])
    end
end

local commands = {
    [""] = function() ns:Toggle() end,
    next = function() ns:ShowNextStep() end,
    version = printStatus,
    help = printHelp,
    debug = function()
        ns.db.global.debug = not ns.db.global.debug
        ns:Print(ns.db.global.debug and L["DEBUG_ON"] or L["DEBUG_OFF"])
    end,
}

_G.SLASH_BISJOURNEY1 = "/bis"
_G.SLASH_BISJOURNEY2 = "/bisjourney"
_G.SlashCmdList.BISJOURNEY = function(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    local handler = commands[cmd]
    if handler then
        handler(rest)
    else
        printHelp()
    end
end

-- Key bindings (Bindings.xml)
function _G.BisJourney_Toggle() ns:Toggle() end
function _G.BisJourney_ShowNextStep() ns:ShowNextStep() end
function _G.BisJourney_ShowInstanceLoot() ns:ShowInstanceLoot() end

-- Addon Compartment (TOC: AddonCompartmentFunc*)
function _G.BisJourney_OnAddonCompartmentClick()
    ns:Toggle()
end

function _G.BisJourney_OnAddonCompartmentEnter(_, menuButtonFrame)
    if not GameTooltip then
        return
    end
    GameTooltip:SetOwner(menuButtonFrame or UIParent, "ANCHOR_LEFT")
    GameTooltip:SetText(ns.title)
    GameTooltip:AddLine(L["COMPARTMENT_TOOLTIP"], 1, 1, 1)
    GameTooltip:Show()
end

function _G.BisJourney_OnAddonCompartmentLeave()
    if GameTooltip then
        GameTooltip:Hide()
    end
end
