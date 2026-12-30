--[[
    BiS Journey – UI/Onboarding.lua
    First-run wizard per character (own frame, fully controller-navigable, ≤ 6 steps):
      1 Welcome (Skip → defaults)   2 Builds (class fixed, multi-select, pre-checked by Builds:DetectDefault)
      3 Dual spec (≥ 2 builds)      4 Phase    5 Preferences    6 Controller extras (gamepad active only)
    Shown automatically ~5 s after the first login of a character (char.onboarded == false), never in combat
    or inside an instance (then a one-line chat hint + minimap button pulse instead). "Run setup again" in
    Settings calls Onboarding:Show(true).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §8
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Compat = ns.Compat
local Util = ns.Util

local Onboarding = ns:NewModule("Onboarding")
ns.Onboarding = Onboarding

local CONTEXT = "ONBOARDING"
local frame
local state -- wizard state while open
local dismissedThisSession = false

local ROLE_KEYS = { TANK = "ROLE_TANK", HEALER = "ROLE_HEALER", DPS_MELEE = "ROLE_DPS_MELEE", DPS_RANGED = "ROLE_DPS_RANGED", DPS_CASTER = "ROLE_DPS_CASTER" }

function Onboarding:ShouldShowOnOpen()
    return ns.char ~= nil and not ns.char.onboarded and not dismissedThisSession
end

local function steps()
    local list = { "WELCOME", "BUILDS" }
    local n = 0
    for _, on in pairs(state.builds) do
        if on then
            n = n + 1
        end
    end
    if n >= 2 then
        list[#list + 1] = "DUALSPEC"
    end
    list[#list + 1] = "PHASE"
    list[#list + 1] = "PREFS"
    if Compat.IsGamePadEnabled() or (ns.Gamepad and ns.Gamepad.IsVisualActive and ns.Gamepad:IsVisualActive()) then
        list[#list + 1] = "CONTROLLER"
    end
    return list
end
Onboarding.Steps = function() return steps() end

local function selectedList()
    local list = {}
    for _, key in ipairs(ns.DataAPI:GetBuildsForClass(ns.char.class)) do
        if state.builds[key] then
            list[#list + 1] = key
        end
    end
    return list
end

local function buildName(key)
    local b = ns.DataAPI:GetBuild(key)
    return b and Util.Loc(b.name) or key
end

-- ---------------------------------------------------------------------------
-- Applying
-- ---------------------------------------------------------------------------

function Onboarding:Apply()
    local c = ns.char
    ns.Builds:SetSelection(selectedList())
    ns.Builds:SetPhase(state.phase)
    c.talentGroupBuilds = {}
    for group, key in pairs(state.groups) do
        if key and state.builds[key] then
            ns.Builds:LinkTalentGroup(group, key)
        end
    end
    -- Active build: the one linked to the current talent group, else the detected one.
    local active = c.talentGroupBuilds[Compat.GetActiveTalentGroup()]
    if not active then
        for key in pairs(state.detected) do
            if state.builds[key] and (not active or key < active) then
                active = key
            end
        end
    end
    if active and state.builds[active] then
        ns.Builds:SetActive(active)
    end
    local g = ns.db.global
    g.popups.mode = state.popupMode
    g.minimap.hide = not state.minimap
    g.tooltip.enabled = state.tooltip
    g.controller.hints = state.hints
    c.onboarded = true
    ns:Fire("BJ_SETTINGS_CHANGED", "minimap.hide", g.minimap.hide)
    ns:Fire("BJ_ONBOARDED")
end

--- Skip: apply detected defaults and mark onboarded.
function Onboarding:Skip()
    self:Apply()
    self:Close()
    ns:Print(L["ONBOARDING_SKIPPED"])
end

-- ---------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------

local function clearPage()
    for _, w in ipairs(frame.pageWidgets or {}) do
        if ns.FocusManager:GetOptions(w) then
            ns.FocusManager:Unregister(w)
        end
        if w.value and ns.FocusManager:GetOptions(w.value) then
            ns.FocusManager:Unregister(w.value)
        end
        w:Hide()
    end
    frame.pageWidgets = {}
end

local function add(w)
    frame.pageWidgets[#frame.pageWidgets + 1] = w
    return w
end

local function text(str, font, y)
    local fs = add(Theme.FontString(frame.page, font or "GameFontHighlight"))
    fs:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -y)
    fs:SetPoint("RIGHT", frame.page, "RIGHT", 0, 0)
    fs:SetWordWrap(true)
    fs:SetText(str)
    return fs
end

local PAGES = {}

function PAGES.WELCOME()
    text(L["ONBOARDING_WELCOME_TITLE"], "GameFontNormalLarge", 0)
    text(L["ONBOARDING_WELCOME_TEXT"], "GameFontHighlight", 34)
end

function PAGES.BUILDS()
    local classKey = ns.char.class
    local class = ns.DataAPI:GetClass(classKey)
    text(L["ONBOARDING_BUILDS_TITLE"]:format(Theme.Color(class and Util.Loc(class.name) or tostring(classKey), Theme.ClassColor(classKey))), "GameFontNormalLarge", 0)
    text(L["ONBOARDING_BUILDS_TEXT"], "GameFontHighlightSmall", 30)
    local y = 70
    local builds = ns.DataAPI:GetBuildsForClass(classKey)
    if #builds == 0 then
        text(L["ONBOARDING_NO_BUILDS"], "GameFontDisable", y)
    end
    for _, key in ipairs(builds) do
        local b = ns.DataAPI:GetBuild(key)
        local label = buildName(key) .. "  " .. Theme.Color("(" .. L[ROLE_KEYS[b.role] or "ROLE_DPS_MELEE"] .. ")", "DIM")
        if b.status == "STUB" then
            label = label .. " " .. Theme.Color(L["BUILD_STUB"], "WARN")
        end
        if state.detected[key] then
            label = label .. " " .. Theme.Color(L["BUILD_DETECTED"], "OWNED")
        end
        local t = add(Widgets.CreateToggle(frame.page, {
            label = label, labelWidth = 380, width = 120, context = CONTEXT,
            get = function() return state.builds[key] == true end,
            set = function(v) state.builds[key] = v or nil; Onboarding:UpdateNav() end,
        }))
        t:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -y)
        y = y + 36
    end
end

function PAGES.DUALSPEC()
    text(L["ONBOARDING_DUAL_TITLE"], "GameFontNormalLarge", 0)
    text(L["ONBOARDING_DUAL_TEXT"], "GameFontHighlightSmall", 30)
    local values = { { value = false, text = L["NOT_LINKED"] } }
    for _, key in ipairs(selectedList()) do
        values[#values + 1] = { value = key, text = buildName(key) }
    end
    for group = 1, 2 do
        local sel = add(Widgets.CreateSelector(frame.page, {
            label = L["TALENT_GROUP"]:format(group), labelWidth = 220, width = 240, context = CONTEXT,
            values = values,
            get = function() return state.groups[group] or false end,
            set = function(v) state.groups[group] = v or nil end,
        }))
        sel:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -(80 + (group - 1) * 40))
    end
end

function PAGES.PHASE()
    text(L["ONBOARDING_PHASE_TITLE"], "GameFontNormalLarge", 0)
    text(L["ONBOARDING_PHASE_TEXT"], "GameFontHighlightSmall", 30)
    local values = {}
    for _, key in ipairs(ns.DataAPI:GetPhases()) do
        values[#values + 1] = { value = key, text = Util.Loc(ns.DataAPI:GetPhase(key).name) }
    end
    local sel = add(Widgets.CreateSelector(frame.page, {
        label = L["PHASE"], labelWidth = 220, width = 260, context = CONTEXT, values = values,
        get = function() return state.phase end,
        set = function(v) state.phase = v end,
    }))
    sel:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -80)
end

function PAGES.PREFS()
    text(L["ONBOARDING_PREFS_TITLE"], "GameFontNormalLarge", 0)
    local y = 44
    local modes = {}
    for _, m in ipairs({ "TOAST", "MODAL", "CHAT", "OFF" }) do
        modes[#modes + 1] = { value = m, text = L["POPUP_MODE_" .. m] }
    end
    local sel = add(Widgets.CreateSelector(frame.page, {
        label = L["OPT_POPUP_MODE"], labelWidth = 300, width = 200, context = CONTEXT, values = modes,
        get = function() return state.popupMode end,
        set = function(v) state.popupMode = v end,
    }))
    sel:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -y)
    for _, def in ipairs({ { "minimap", "OPT_MINIMAP" }, { "tooltip", "OPT_TOOLTIP" }, { "hints", "OPT_HINTS" } }) do
        y = y + 38
        local field = def[1]
        local t = add(Widgets.CreateToggle(frame.page, {
            label = L[def[2]], labelWidth = 300, width = 120, context = CONTEXT,
            get = function() return state[field] end,
            set = function(v) state[field] = v end,
        }))
        t:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -y)
    end
end

function PAGES.CONTROLLER()
    text(L["ONBOARDING_CONTROLLER_TITLE"], "GameFontNormalLarge", 0)
    text(L["ONBOARDING_CONTROLLER_TEXT"], "GameFontHighlightSmall", 30)
    local b = add(Theme.CreateButton(frame.page, L["BTN_CREATE_MACRO"], 260, 30))
    b:SetPoint("TOPLEFT", frame.page, "TOPLEFT", 0, -110)
    local result = add(Theme.FontString(frame.page, "GameFontHighlightSmall"))
    result:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -8)
    b:SetScript("OnClick", function()
        local ok, reason = Onboarding:CreateMacro()
        result:SetText(ok and Theme.Color(L["MACRO_CREATED"], "OWNED") or Theme.Color(L["MACRO_FAILED_" .. reason], "WARN"))
    end)
    ns.FocusManager:Register(b, { context = CONTEXT })
end

--- Create (or find) an account macro "BiS Journey" running /bis. Returns ok, reasonKey.
function Onboarding:CreateMacro()
    if Compat.InCombat() then
        return false, "COMBAT"
    end
    local GetMacroIndexByName, CreateMacro = _G.GetMacroIndexByName, _G.CreateMacro
    if type(CreateMacro) ~= "function" then
        return false, "API"
    end
    if type(GetMacroIndexByName) == "function" then
        local idx = Compat.Try(GetMacroIndexByName, "BiS Journey")
        if type(idx) == "number" and idx > 0 then
            return true, "EXISTS"
        end
    end
    local numGlobal = type(_G.GetNumMacros) == "function" and Compat.Try(_G.GetNumMacros) or 0
    local max = _G.MAX_ACCOUNT_MACROS or 120
    if type(numGlobal) == "number" and numGlobal >= max then
        return false, "FULL"
    end
    local ok = pcall(CreateMacro, "BiS Journey", Theme.textures.ICON_NAME, "/bis", nil)
    if not ok then
        return false, "API"
    end
    return true, "CREATED"
end

function Onboarding:UpdateNav()
    local list = steps()
    local i = state.step
    frame.back:SetEnabledState(i > 1)
    frame.next:SetLabel(i >= #list and L["BTN_FINISH"] or L["BTN_NEXT"])
    frame.stepText:SetText(L["STEP_X_OF_Y"]:format(i, #list))
end

function Onboarding:ShowStep(i)
    local list = steps()
    i = math.max(1, math.min(i, #list))
    state.step = i
    clearPage()
    PAGES[list[i]]()
    self:UpdateNav()
    local fm = ns.FocusManager
    if fm:IsActive() then
        fm:ClearFocus()
        local first
        for _, w in ipairs(frame.pageWidgets) do
            local target = w.value or w
            if fm:GetOptions(target) and target:IsVisible() then
                first = target
                break
            end
        end
        fm:SetFocus(first or frame.next)
    end
end

function Onboarding:Next()
    local list = steps()
    if state.step >= #list then
        self:Apply()
        self:Close()
        ns:Print(L["ONBOARDING_DONE"])
        if ns.UI then
            ns.UI:Show("JOURNEY")
        end
        return
    end
    self:ShowStep(state.step + 1)
end

function Onboarding:Back()
    if state.step > 1 then
        self:ShowStep(state.step - 1)
    else
        self:Close()
    end
end

local function createFrame()
    local f = Theme.CreatePanel(_G.UIParent, "BisJourneyOnboarding")
    f:SetSize(620, 498)
    f:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 40)
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(w) w:StartMoving() end)
    f:SetScript("OnDragStop", function(w) w:StopMovingOrSizing() end)
    Theme.ApplyBackdrop(f, "WINDOW")
    local title = Theme.FontString(f, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
    title:SetText(L["ONBOARDING_TITLE"])
    f.stepText = Theme.FontString(f, "GameFontDisableSmall")
    f.stepText:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -18)
    f.page = CreateFrame("Frame", nil, f)
    f.page:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -50)
    f.page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 88)
    f.page:SetSize(580, 360)
    f.skip = Theme.CreateButton(f, L["BTN_SKIP"], 120, 30)
    f.skip:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 44)
    f.skip:SetScript("OnClick", function() Onboarding:Skip() end)
    f.next = Theme.CreateButton(f, L["BTN_NEXT"], 140, 30)
    f.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 44)
    f.next:SetScript("OnClick", function() Onboarding:Next() end)
    f.back = Theme.CreateButton(f, L["BTN_BACK"], 120, 30)
    f.back:SetPoint("RIGHT", f.next, "LEFT", -8, 0)
    f.back:SetScript("OnClick", function() Onboarding:Back() end)
    for _, b in ipairs({ f.skip, f.back, f.next }) do
        ns.FocusManager:Register(b, { context = CONTEXT, order = 100 })
    end
    f:SetScript("OnHide", function()
        ns.FocusManager:PopContext(CONTEXT)
        if ns.Gamepad and ns.Gamepad.DetachWindow then
            ns.Gamepad:DetachWindow(f)
        end
    end)
    f.hint, f.refreshHints = Widgets.CreateDialogHints(f, {
        { button = "PAD1", label = L["HINT_SELECT"] }, { button = "PAD2", label = L["BTN_BACK"] },
        { button = "PADLSHOULDER", label = L["BTN_BACK"] }, { button = "PADRSHOULDER", label = L["BTN_NEXT"] },
    })
    f.pageWidgets = {}
    f:Hide()
    tinsert(_G.UISpecialFrames, "BisJourneyOnboarding")
    return f
end

function Onboarding:IsShown()
    return frame ~= nil and frame:IsShown()
end

--- Open the wizard. force = rerun from Settings (pre-fills the current selection).
function Onboarding:Show(force)
    if not ns.char then
        return
    end
    frame = frame or createFrame()
    local c = ns.char
    local detected = ns.Builds:DetectDefault()
    state = { step = 1, builds = {}, detected = {}, groups = {}, phase = ns.Builds:GetPhase(),
              popupMode = ns.db.global.popups.mode, minimap = not ns.db.global.minimap.hide,
              tooltip = ns.db.global.tooltip.enabled, hints = ns.db.global.controller.hints }
    for _, key in ipairs(detected) do
        state.detected[key] = true
    end
    if force and next(c.builds) then
        for key in pairs(c.builds) do
            state.builds[key] = true
        end
        for g, key in pairs(c.talentGroupBuilds or {}) do
            state.groups[g] = key
        end
    elseif detected[1] then
        state.builds[detected[1]] = true -- first candidate pre-checked (e.g. Feral Cat before Bear)
        state.groups[Compat.GetActiveTalentGroup()] = detected[1]
    end
    if ns.UI then
        ns.UI:Hide()
    end
    Theme.FitToScreen(frame)
    frame:Show()
    ns.FocusManager:PushContext(CONTEXT, {
        onBack = function() Onboarding:Back() end,
        defaultFocus = function() return frame.next end,
        -- controller shortcuts: Menu / RB = next step, LB = previous step
        buttons = {
            PADFORWARD = function() Onboarding:Next() end,
            PADRSHOULDER = function() Onboarding:Next() end,
            PADLSHOULDER = function() Onboarding:Back() end,
        },
    })
    if ns.Gamepad and ns.Gamepad.AttachWindow then
        ns.Gamepad:AttachWindow(frame)
    end
    frame.refreshHints()
    self:ShowStep(1)
end

function Onboarding:Close()
    if frame and frame:IsShown() then
        frame:Hide()
    end
    if ns.char and not ns.char.onboarded then
        dismissedThisSession = true
    end
end

function Onboarding:GetState()
    return state
end

-- ---------------------------------------------------------------------------
-- Automatic first-run
-- ---------------------------------------------------------------------------

function Onboarding:TryAutoShow()
    if not ns.char or ns.char.onboarded or dismissedThisSession or self:IsShown() then
        return
    end
    if Compat.InCombat() or Compat.IsInInstance() then
        if not self.hinted then
            self.hinted = true
            ns:Print(L["ONBOARDING_LATER_HINT"])
            if ns.Minimap and ns.Minimap.Pulse then
                ns.Minimap:Pulse()
            end
        end
        return
    end
    self:Show()
end

function Onboarding:OnEnable()
    Compat.After(5, function() Onboarding:TryAutoShow() end)
end
