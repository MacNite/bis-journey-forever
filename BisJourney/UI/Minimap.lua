--[[
    BiS Journey – UI/Minimap.lua
    LibDataBroker feed + minimap button.
      * If LibStub + LibDataBroker-1.1 are available (vendored in Libs/ or loaded by another addon), a data
        source "BisJourney" is created (text = Planner:GetBrokerText(), OnClick, OnTooltipShow).
      * If LibDBIcon-1.0 is also available it renders the minimap button (button bags supported);
        otherwise a built-in draggable minimap button is used (position: db.global.minimap.minimapPos).
    Clicks: left = toggle window, right = instance summary (or next step outside), shift-left = settings.
    The Addon Compartment entry (TOC AddonCompartmentFunc*) is always available (Core/Commands.lua).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §10
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Util = ns.Util

local Minimap_ = ns:NewModule("Minimap")
ns.Minimap = Minimap_

local ICON = Theme.textures.ICON

local function onClick(_, button)
    if button == "RightButton" then
        if ns.Toast and ns.Toast:ReopenSummary() then
            return
        end
        ns.UI:ShowNextStep()
    elseif _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
        ns.UI:OpenSettings()
    else
        ns.UI:Toggle()
    end
end
Minimap_.OnClick = onClick

--- Tooltip lines (also used by the compartment entry).
function Minimap_:FillTooltip(tip)
    tip:AddLine(L["ADDON_TITLE"], 1, 0.82, 0)
    if ns.Builds and ns.Progress then
        for _, key in ipairs(ns.Builds:GetSelected()) do
            local b = ns.DataAPI:GetBuild(key)
            local prog = ns.Progress:GetBuildProgress(key, ns.Builds:GetPhase())
            tip:AddDoubleLine(b and Util.Loc(b.name) or key, ("%d %%"):format(math.floor(prog.percent * 100 + 0.5)), 1, 1, 1, 1, 1, 1)
        end
    end
    if ns.Planner then
        local steps = ns.Planner:GetNextSteps(3)
        if #steps > 0 then
            tip:AddLine(" ")
            tip:AddLine(L["UP_NEXT"], 1, 0.82, 0)
            for i, s in ipairs(steps) do
                tip:AddLine(("%d. %s"):format(i, s.title), 1, 1, 1)
            end
        end
    end
    tip:AddLine(" ")
    tip:AddLine(L["MINIMAP_HINT"], 0.7, 0.7, 0.7, true)
end

local function brokerText()
    if ns.Planner and ns.Planner.GetBrokerText then
        return ns.Planner:GetBrokerText()
    end
    return L["ADDON_TITLE"]
end

-- ---------------------------------------------------------------------------
-- Built-in fallback button
-- ---------------------------------------------------------------------------

local function updateFallbackPosition(button)
    local angle = math.rad(tonumber(ns.db.global.minimap.minimapPos) or 210)
    local mm = _G.Minimap
    local radius = ((mm and mm:GetWidth() or 140) / 2) + 10
    button:ClearAllPoints()
    button:SetPoint("CENTER", mm, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function createFallbackButton()
    local mm = _G.Minimap
    if not mm then
        return nil
    end
    local b = CreateFrame("Button", "BisJourneyMinimapButton", mm)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", b, "CENTER", 0, 1)
    icon:SetTexture(ICON)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        local tip = _G.GameTooltip
        tip:SetOwner(self, "ANCHOR_LEFT")
        Minimap_:FillTooltip(tip)
        tip:Show()
    end)
    b:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = mm:GetCenter()
            local cx, cy = _G.GetCursorPosition()
            local scale = mm:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local deg = math.deg(math.atan2(cy - my, cx - mx))
            ns.db.global.minimap.minimapPos = deg % 360
            updateFallbackPosition(self)
        end)
    end)
    b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil) -- OnUpdate only while dragging
    end)
    updateFallbackPosition(b)
    return b
end

-- ---------------------------------------------------------------------------
-- Lifecycle
-- ---------------------------------------------------------------------------

function Minimap_:OnEnable()
    local LibStub = _G.LibStub
    local LDB = LibStub and LibStub.GetLibrary and LibStub:GetLibrary("LibDataBroker-1.1", true)
    if LDB then
        local ok, obj = pcall(LDB.NewDataObject, LDB, "BisJourney", {
            type = "data source",
            text = brokerText(),
            label = L["ADDON_TITLE"],
            icon = ICON,
            OnClick = onClick,
            OnTooltipShow = function(tip) Minimap_:FillTooltip(tip) end,
        })
        if ok and obj then
            self.ldb = obj
        end
    end
    local DBIcon = LibStub and LibStub.GetLibrary and LibStub:GetLibrary("LibDBIcon-1.0", true)
    if DBIcon and self.ldb then
        local ok = pcall(DBIcon.Register, DBIcon, "BisJourney", self.ldb, ns.db.global.minimap)
        if ok then
            self.dbicon = DBIcon
        end
    end
    if not self.dbicon then
        self.button = createFallbackButton()
    end
    self:Refresh()
    local function update()
        Minimap_:UpdateText()
    end
    ns:On("BJ_PLAN_CHANGED", self, update)
    ns:On("BJ_PROGRESS_CHANGED", self, update)
    ns:On("BJ_SETTINGS_CHANGED", self, function(_, _, path)
        if path == "minimap.hide" then
            Minimap_:Refresh()
        end
    end)
end

function Minimap_:UpdateText()
    if self.ldb then
        self.ldb.text = brokerText()
    end
end

function Minimap_:Refresh()
    local hide = ns.db.global.minimap.hide == true
    if self.dbicon then
        if hide then
            pcall(self.dbicon.Hide, self.dbicon, "BisJourney")
        else
            pcall(self.dbicon.Show, self.dbicon, "BisJourney")
        end
    elseif self.button then
        self.button:SetShown(not hide)
        if not hide then
            updateFallbackPosition(self.button)
        end
    end
    self:UpdateText()
end

--- Small attention pulse (onboarding postponed in an instance/combat).
function Minimap_:Pulse()
    local b = self.button
    if not b then
        return
    end
    local count = 0
    ns.Compat.NewTicker(0.4, function(ticker)
        count = count + 1
        b:SetAlpha(count % 2 == 0 and 1 or 0.35)
        if count >= 10 then
            b:SetAlpha(1)
            ticker:Cancel()
        end
    end, 10)
end
