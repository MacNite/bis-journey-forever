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
    print("  " .. L["HELP_SETTINGS"])
    print("  " .. L["HELP_INSTANCE"])
    print("  " .. L["HELP_EXPORT"])
    print("  " .. L["HELP_VERSION"])
    print("  " .. L["HELP_DEBUG"])
    print("  " .. L["HELP_CONTROLLER"])
end

--- Open/close the main window.
function ns:Toggle()
    self.UI:Toggle()
end

function ns:ShowNextStep()
    local step = self.Planner and self.Planner:GetNextSteps(1)[1]
    if step then
        self:Print(L["NEXT_STEP_CHAT"]:format(step.title, step.subtitle or ""))
    else
        self:Print(L["NEXT_STEP_NONE"])
    end
    self.UI:ShowNextStep()
end

function ns:ShowInstanceLoot()
    self.UI:ShowInstanceLoot()
end

local commands = {
    [""] = function() ns:Toggle() end,
    next = function() ns:ShowNextStep() end,
    version = printStatus,
    controller = function()
        local status = ns.Gamepad:GetStatus()
        local function flag(value)
            if value == nil then return L["CONTROLLER_UNKNOWN"] end
            return value and L["CONTROLLER_ON"] or L["CONTROLLER_OFF"]
        end
        ns:Print(L["CONTROLLER_STATUS"]:format(status.mode, flag(status.hardware), flag(status.nativeUI),
            flag(status.nativeFocus), flag(status.consolePort or false), flag(status.captured)))
    end,
    settings = function() ns.UI:OpenSettings() end,
    config = function() ns.UI:OpenSettings() end,
    instance = function() ns:ShowInstanceLoot() end,
    help = printHelp,
    export = function() if ns.ExportUI then ns.ExportUI:ShowExport() end end,
    import = function() if ns.ExportUI then ns.ExportUI:ShowImport() end end,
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
