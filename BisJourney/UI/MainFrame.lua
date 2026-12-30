--[[
    BiS Journey – UI/MainFrame.lua
    Main window shell: header (character, build + phase selectors, progress bar, close), tab bar,
    content area hosting the views, item-detail overlay, hint bar / status footer.
    Movable (position saved), scalable (Settings), closes with ESC (UISpecialFrames) and B.
    Views register themselves with ns.UI:RegisterView(key, view) and implement
    :Create(parent), :Refresh(), :OnShow(), :OnHide(), :GetDefaultFocus(), :GetHints(focused).
    Views refresh on internal messages, debounced to 0.1 s and only while visible (dirty flag otherwise).

    Public: ns.UI:Toggle(), :Show(tab?), :Hide(), :ShowNextStep(), :ShowInstanceLoot(), :ShowItem(itemId),
            :OpenSettings(), :RequestRefresh(), :IsShown()

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Compat = ns.Compat
local Util = ns.Util

local UI = ns:NewModule("UI")
ns.UI = UI

UI.TABS = { "PAPERDOLL", "ALTS", "SETS", "LOOT", "JOURNEY", "TRACKER", "SETTINGS" }
UI.views = {}

local frame
local dirty = {}
local refreshPending = false

function UI:RegisterView(key, view)
    view.key = key
    self.views[key] = view
end

function UI:GetView(key)
    return self.views[key]
end

function UI:IsShown()
    return frame ~= nil and frame:IsShown()
end

function UI:GetFrame()
    return frame
end

-- ---------------------------------------------------------------------------
-- Header
-- ---------------------------------------------------------------------------

local function buildValues()
    local list = {}
    if not ns.Builds then
        return list
    end
    for _, key in ipairs(ns.Builds:GetSelected()) do
        local b = ns.DataAPI:GetBuild(key)
        list[#list + 1] = { value = key, text = b and Util.Loc(b.name) or key }
    end
    return list
end

local function phaseValues()
    local list = {}
    for _, key in ipairs(ns.DataAPI:GetPhases()) do
        local p = ns.DataAPI:GetPhase(key)
        list[#list + 1] = { value = key, text = p and Util.Loc(p.name) or key }
    end
    return list
end

function UI:RefreshHeader()
    if not frame then
        return
    end
    local h = frame.header
    local name = Compat.GetPlayerName() or "?"
    local classFile = ns.char and ns.char.class
    h.name:SetText(Theme.Color(name, Theme.ClassColor(classFile)))
    h.build:Refresh()
    h.phase:Refresh()
    local P = ns.Progress
    local build = ns.Builds and ns.Builds:GetActive()
    if P and build then
        local prog = P:GetBuildProgress(build, ns.Builds:GetPhase())
        h.progress:SetProgress(prog.percent, L["PROGRESS_SHORT"]:format(math.floor(prog.percent * 100 + 0.5), prog.bisOwned, prog.bisTotal))
        h.progress:Show()
    else
        h.progress:SetProgress(0, build and "" or L["NO_BUILD_SELECTED"])
        h.progress:Show()
    end
end

local function createHeader(f)
    local h = CreateFrame("Frame", nil, f)
    h:SetHeight(Theme.sizes.header - 16)
    f.header = h

    -- Classic skin: dark carved strip behind the header with a gold line underneath.
    local strip = h:CreateTexture(nil, "BACKGROUND")
    strip:SetPoint("TOPLEFT", h, "TOPLEFT", -2, 2)
    strip:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 2, -2)
    h.strip = strip
    local stripLine = h:CreateTexture(nil, "BORDER")
    stripLine:SetHeight(1)
    stripLine:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripLine:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    h.stripLine = stripLine

    local icon = h:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("LEFT", h, "LEFT", 0, 0)
    icon:SetTexture(Theme.textures.ICON)
    h.icon = icon
    -- Classic skin: gold-rimmed frame around the icon.
    local iconFrame = Theme.CreatePanel(h)
    iconFrame:SetPoint("TOPLEFT", icon, "TOPLEFT", -4, 4)
    iconFrame:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 4, -4)
    iconFrame:SetFrameLevel(math.max(0, (h:GetFrameLevel() or 1) - 1))
    Theme.ApplyBackdrop(iconFrame, "POPUP")
    h.iconFrame = iconFrame

    local title = Theme.RoleFontString(h, "TITLE")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 0)
    title:SetText(L["ADDON_TITLE"])
    h.title = title
    local name = Theme.FontString(h, "GameFontHighlightSmall")
    name:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 0)
    h.name = name

    h.build = Widgets.CreateSelector(h, {
        width = 200, context = "MAIN", order = -200,
        values = buildValues,
        get = function() return ns.Builds and ns.Builds:GetActive() end,
        set = function(v) if ns.Builds then ns.Builds:SetActive(v) end end,
        emptyText = L["NO_BUILD_SELECTED"],
        tooltip = L["TIP_BUILD_SELECTOR"],
    })
    h.build:SetPoint("LEFT", h, "LEFT", 210, 0)
    h.phase = Widgets.CreateSelector(h, {
        width = 190, context = "MAIN", order = -199,
        values = phaseValues,
        get = function() return ns.Builds and ns.Builds:GetPhase() or "PRERAID" end,
        set = function(v) if ns.Builds then ns.Builds:SetPhase(v) end end,
        tooltip = L["TIP_PHASE_SELECTOR"],
    })
    h.phase:SetPoint("LEFT", h.build, "RIGHT", 8, 0)

    h.progress = Widgets.CreateProgressBar(h, 170, 18)
    h.progress:SetPoint("LEFT", h.phase, "RIGHT", 10, 0)

    local close = Theme.CreateButton(h, "X", 28, 28)
    close:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() UI:Hide() end)
    h.close = close
end

-- ---------------------------------------------------------------------------
-- Skin (CLASSIC / MODERN): insets and header extras; backdrops follow Theme by role
-- ---------------------------------------------------------------------------

local function layout(f)
    local pad = Theme.Skin().inset or 8
    local h = f.header
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -pad)
    h:SetPoint("TOPRIGHT", f, "TOPRIGHT", -pad, -pad)
    if f.content then
        f.content:ClearAllPoints()
        f.content:SetPoint("TOPLEFT", f.tabs, "BOTTOMLEFT", 0, -6)
        f.content:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -pad, Theme.sizes.footer + pad)
        f.tabs:ClearAllPoints()
        f.tabs:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -4)
        f.tabs:SetPoint("RIGHT", f, "RIGHT", -pad, 0)
        f.hints:ClearAllPoints()
        f.hints:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", pad + 2, pad - 2)
        f.hints:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(pad + 2), pad - 2)
    end
end

function UI:ApplySkin()
    if not frame then
        return
    end
    local skin = Theme.Skin()
    local h = frame.header
    local strip = skin.headerStrip
    if strip then
        h.strip:SetColorTexture(strip[1], strip[2], strip[3], strip[4])
        local c = skin.headerLine
        h.stripLine:SetColorTexture(c[1], c[2], c[3], c[4])
        h.strip:Show()
        h.stripLine:Show()
    else
        h.strip:Hide()
        h.stripLine:Hide()
    end
    h.iconFrame:SetShown(skin.iconFrame == true)
    layout(frame)
    if frame.tabs and frame.tabs.selected then
        frame.tabs:Select(frame.tabs.selected, true)
    end
end

-- ---------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------

local function savePosition(f)
    local point, _, relPoint, x, y = f:GetPoint(1)
    if point then
        ns.db.global.ui.point = { point, relPoint, x, y }
    end
end

local function restorePosition(f)
    f:ClearAllPoints()
    local p = ns.db.global.ui.point
    if type(p) == "table" and p[1] then
        f:SetPoint(p[1], _G.UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
    else
        f:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 40)
    end
end

--- Scale from the settings (0.7–1.4), reduced automatically when the window would not fit on the screen
--- (small / low-resolution screens such as the Steam Deck, large UI scale).
function UI:ApplyScale()
    if frame then
        local s = tonumber(ns.db.global.ui.scale) or 1
        Theme.FitToScreen(frame, math.max(0.7, math.min(1.4, s)))
        Theme.KeepOnScreen(frame)
    end
end

local function updateKeyboard(f)
    local want = ns.db.global.controller.keyboardNav == true and f:IsShown()
    if Compat.InCombat() then
        return
    end
    f:EnableKeyboard(want)
    if want then
        f:SetPropagateKeyboardInput(true)
    end
end
UI.UpdateKeyboard = function() if frame then updateKeyboard(frame) end end

local function onKeyDown(f, key)
    if Compat.InCombat() then
        return
    end
    local consumed
    if key == "ESCAPE" then
        consumed = ns.FocusManager:Back()
    else
        consumed = ns.FocusManager:HandleKey(key)
    end
    f:SetPropagateKeyboardInput(not consumed)
end

function UI:Create()
    if frame then
        return frame
    end
    local f = Theme.CreatePanel(_G.UIParent, "BisJourneyMainFrame")
    frame = f
    f:SetSize(Theme.sizes.width, Theme.sizes.height)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(w) w:StartMoving() end)
    f:SetScript("OnDragStop", function(w)
        w:StopMovingOrSizing()
        savePosition(w)
    end)
    Theme.ApplyWindowBackdrop(f) -- follows ui.backgroundOpacity
    f:Hide()
    tinsert(_G.UISpecialFrames, "BisJourneyMainFrame")

    createHeader(f)

    local tabs = {}
    for _, key in ipairs(UI.TABS) do
        tabs[#tabs + 1] = { key = key, text = L["TAB_" .. key] }
    end
    -- tabs share the window width (at most 130 px each)
    local inset = Theme.Skin().inset or 8
    local tabWidth = math.min(130, math.floor((Theme.sizes.width - 2 * inset - 4 * (#tabs - 1)) / #tabs))
    f.tabs = Widgets.CreateTabBar(f, tabs, function(key) UI:SelectTab(key) end, { context = "MAIN", tabWidth = tabWidth })

    local content = CreateFrame("Frame", nil, f)
    f.content = content
    local pad = Theme.Skin().inset or 8
    content:SetSize(Theme.sizes.width - 2 * pad, Theme.sizes.height - Theme.sizes.header - Theme.sizes.tabs - Theme.sizes.footer - 10 - 2 * pad)

    f.hints = Widgets.CreateHintBar(f)
    self:ApplySkin()

    f:SetScript("OnShow", function() UI:OnWindowShow() end)
    f:SetScript("OnHide", function() UI:OnWindowHide() end)
    f:SetScript("OnKeyDown", onKeyDown)
    f:SetScript("OnMouseDown", function()
        if ns.Gamepad and ns.Gamepad.OnMouseUsed then
            ns.Gamepad:OnMouseUsed()
        end
    end)
    f.lastFocus = {}

    restorePosition(f)
    self:ApplyScale()
    return f
end

local function currentView()
    return frame and frame.currentTab and UI.views[frame.currentTab] or nil
end

local function ensureViewCreated(view)
    if not view.frame then
        local vf = CreateFrame("Frame", nil, frame.content)
        vf:SetAllPoints(frame.content)
        vf:SetSize(frame.content:GetWidth(), frame.content:GetHeight())
        vf:Hide()
        view.frame = vf
        if view.Create then
            view:Create(vf)
        end
        dirty[view.key] = true
    end
end

function UI:SelectTab(key)
    if not frame then
        return
    end
    if not self.views[key] then
        key = "PAPERDOLL"
    end
    local old = currentView()
    if frame.currentTab and ns.FocusManager:GetContext() == "MAIN" then
        frame.lastFocus[frame.currentTab] = ns.FocusManager:GetFocus()
    end
    if old and old.frame and frame.currentTab ~= key then
        old.frame:Hide()
        if old.OnHide then
            old:OnHide()
        end
    end
    if ns.UI.CloseDetail then
        ns.UI:CloseDetail(true)
    end
    frame.currentTab = key
    ns.db.global.ui.lastTab = key
    frame.tabs:Select(key, true)
    local view = self.views[key]
    if view then
        ensureViewCreated(view)
        view.frame:Show()
        if view.OnShow then
            view:OnShow()
        end
        if dirty[key] and view.Refresh then
            dirty[key] = nil
            view:Refresh()
        end
        if ns.FocusManager:IsActive() then
            local remembered = frame.lastFocus[key]
            local def = (remembered and ns.FocusManager:IsFocusable(remembered) and remembered)
                or (view.GetDefaultFocus and view:GetDefaultFocus())
            if not (def and ns.FocusManager:SetFocus(def)) then
                ns.FocusManager:FocusDefault()
            end
        end
    end
    self:UpdateHints()
end

function UI:UpdateHints()
    if not frame then
        return
    end
    local fm = ns.FocusManager
    local showHints = fm:IsActive() and ns.db.global.controller.hints ~= false
    if showHints then
        local hints
        local ctx = fm:GetContext()
        if ctx == "DETAIL" and self.detail and self.detail.GetHints then
            hints = self.detail:GetHints(fm:GetFocus())
        elseif ctx == "MAIN" then
            local view = currentView()
            hints = view and view.GetHints and view:GetHints(fm:GetFocus())
        end
        hints = hints or {}
        local base = {}
        if ctx == "MAIN" then
            base = {
                { button = "PAD2", label = L["HINT_CLOSE"] },
                { button = "PADLSHOULDER", label = L["HINT_TABS"] },
            }
        elseif ctx == "DETAIL" then
            base = { { button = "PAD2", label = L["HINT_CLOSE"] } }
        end
        local merged = {}
        -- Keep the back and tab shortcuts visible even if long labels must be clipped.
        for _, h in ipairs(base) do merged[#merged + 1] = h end
        for _, h in ipairs(hints) do
            if #merged < 6 then merged[#merged + 1] = h end
        end
        frame.hints:SetHints(merged)
    else
        frame.hints:SetHints({})
    end
    frame.hints:SetStatus(L["FOOTER_STATUS"]:format(ns.version, ns.DataAPI:GetVersion() or "?"))
end

function UI:OnWindowShow()
    Theme.PlaySound("IG_MAINMENU_OPEN")
    self:ApplyScale()
    local fm = ns.FocusManager
    fm:PushContext("MAIN", {
        onBack = function() UI:Hide() end,
        defaultFocus = function()
            local view = currentView()
            return view and view.GetDefaultFocus and view:GetDefaultFocus() or nil
        end,
        buttons = {
            PADLSHOULDER = function() frame.tabs:Cycle(-1) end,
            PADRSHOULDER = function() frame.tabs:Cycle(1) end,
            PADLTRIGGER = function() frame.header.build:Cycle(-1) end,
            PADRTRIGGER = function() frame.header.build:Cycle(1) end,
            PADFORWARD = function() UI:SelectTab("SETTINGS") end,
            PADBACK = function()
                ns.db.global.controller.hints = not ns.db.global.controller.hints
                UI:UpdateHints()
            end,
        },
    })
    if ns.Gamepad and ns.Gamepad.AttachWindow then
        ns.Gamepad:AttachWindow(frame)
    end
    updateKeyboard(frame)
    self:RefreshHeader()
    self:SelectTab(frame.currentTab or ns.db.global.ui.lastTab or "PAPERDOLL")
end

function UI:OnWindowHide()
    Theme.PlaySound("IG_MAINMENU_CLOSE")
    Widgets.ClosePopupList()
    local view = currentView()
    if view and view.OnHide then
        view:OnHide()
    end
    if self.CloseDetail then
        self:CloseDetail(true)
    end
    ns.FocusManager:PopContext("MAIN")
    if ns.Gamepad and ns.Gamepad.DetachWindow then
        ns.Gamepad:DetachWindow(frame)
    end
    if not Compat.InCombat() then
        frame:EnableKeyboard(false)
    end
end

-- ---------------------------------------------------------------------------
-- Public entry points
-- ---------------------------------------------------------------------------

function UI:Show(tab)
    if ns.char and not ns.char.onboarded and ns.Onboarding and ns.Onboarding.ShouldShowOnOpen
        and ns.Onboarding:ShouldShowOnOpen() then
        ns.Onboarding:Show()
        return
    end
    self:Create()
    if frame:IsShown() then
        -- SelectTab hides the current view; currentTab must not be overwritten before (the old view
        -- would stay visible underneath the new one)
        if tab then
            self:SelectTab(tab)
        end
    else
        if tab then
            frame.currentTab = tab
        end
        frame:Show()
    end
end

function UI:Hide()
    if frame and frame:IsShown() then
        frame:Hide()
    end
end

function UI:Toggle()
    if frame and frame:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

function UI:ShowNextStep()
    self:Show("JOURNEY")
end

function UI:OpenSettings()
    self:Show("SETTINGS")
end

function UI:ShowInstanceLoot()
    if ns.Toast and ns.Toast.FocusOrShowCurrent and ns.Toast:FocusOrShowCurrent() then
        return
    end
    local loot = self.views.LOOT
    if loot and loot.ShowCurrentInstance then
        self:Show("LOOT")
        loot:ShowCurrentInstance()
    else
        self:Show("LOOT")
    end
end

--- Item detail overlay (UI/Views/ItemDetail.lua provides UI:OpenDetail).
function UI:ShowItem(itemId, context)
    self:Show()
    if self.OpenDetail then
        self:OpenDetail(itemId, context)
    end
end

-- ---------------------------------------------------------------------------
-- Refresh
-- ---------------------------------------------------------------------------

local function doRefresh()
    refreshPending = false
    if not frame or not frame:IsShown() then
        return
    end
    UI:RefreshHeader()
    local view = currentView()
    if view and view.Refresh and dirty[view.key] then
        dirty[view.key] = nil
        view:Refresh()
    end
    if UI.detail and UI.detail.IsOpen and UI.detail:IsOpen() and UI.detail.Refresh then
        UI.detail:Refresh()
    end
    UI:UpdateHints()
end

--- Mark every view dirty and refresh the visible one (debounced 0.1 s).
function UI:RequestRefresh()
    for key in pairs(self.views) do
        dirty[key] = true
    end
    if not frame or not frame:IsShown() or refreshPending then
        return
    end
    refreshPending = true
    Compat.After(0.1, doRefresh)
end

function UI:OnEnable()
    local function req()
        UI:RequestRefresh()
    end
    for _, msg in ipairs({
        "BJ_PROGRESS_CHANGED", "BJ_PLAN_CHANGED", "BJ_ITEMS_LOADED", "BJ_BUILDS_CHANGED", "BJ_ACTIVE_BUILD_CHANGED",
        "BJ_PHASE_CHANGED", "BJ_CUSTOMLIST_CHANGED", "BJ_INVENTORY_CHANGED", "BJ_WEEKLY_CHANGED", "BJ_SETTINGS_CHANGED",
    }) do
        ns:On(msg, UI, req)
    end
    ns:On("BJ_SKIN_CHANGED", UI, function()
        UI:ApplySkin()
    end)
    ns:On("BJ_FOCUS_CHANGED", UI, function()
        UI:UpdateHints()
    end)
    ns:On("BJ_CONTROLLER_MODE_CHANGED", UI, function()
        ns.FocusManager:RefreshVisual()
        UI:UpdateHints()
    end)
end
