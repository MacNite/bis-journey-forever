--[[
    BiS Journey – UI/Views/Settings.lua
    In-window settings tab (controller-navigable): General, Popups, Tooltip & loot, Controller, Planner,
    Waypoints, Data. Every control writes to ns.db.global and fires BJ_SETTINGS_CHANGED(path).
    Also registers a small category in the Blizzard settings panel (Compat.RegisterSettingsCategory) with
    an "Open BiS Journey settings" button and the most important toggles.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §14
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Util = ns.Util

local View = {}
ns.SettingsView = View

-- ---------------------------------------------------------------------------
-- Settings access
-- ---------------------------------------------------------------------------

local function getPath(path)
    local t = ns.db.global
    for part in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then
            return nil
        end
        t = t[part]
    end
    return t
end

local function setPath(path, value)
    local t = ns.db.global
    local parts = {}
    for part in path:gmatch("[^%.]+") do
        parts[#parts + 1] = part
    end
    for i = 1, #parts - 1 do
        t[parts[i]] = type(t[parts[i]]) == "table" and t[parts[i]] or {}
        t = t[parts[i]]
    end
    t[parts[#parts]] = value
    ns:Fire("BJ_SETTINGS_CHANGED", path, value)
end
View.Get, View.Set = getPath, setPath

local function choices(prefix, keys)
    local list = {}
    for _, k in ipairs(keys) do
        list[#list + 1] = { value = k, text = L[prefix .. k] }
    end
    return list
end

local function numbers(list, fmt)
    local out = {}
    for _, n in ipairs(list) do
        out[#out + 1] = { value = n, text = fmt and fmt(n) or tostring(n) }
    end
    return out
end

local function scaleValues()
    local out = {}
    for i = 7, 14 do
        local v = i / 10
        out[#out + 1] = { value = v, text = ("%d %%"):format(i * 10) }
    end
    return out
end

-- type = header | toggle | choice | slider | button | text
View.DEFINITIONS = {
    { type = "header", text = "SETTINGS_GENERAL" },
    { type = "toggle", path = "minimap.hide", invert = true, label = "OPT_MINIMAP" },
    { type = "choice", path = "ui.skin", label = "OPT_SKIN", tooltip = "TIP_SKIN", values = function() return choices("SKIN_", Theme.SKINS) end },
    { type = "choice", path = "ui.scale", label = "OPT_SCALE", values = scaleValues },
    { type = "slider", path = "ui.backgroundOpacity", label = "OPT_BG_OPACITY", tooltip = "TIP_BG_OPACITY",
      min = 40, max = 100, step = 5, default = 100, format = "%d %%",
      preview = function(v) Theme.PreviewOpacity(v) end },
    { type = "toggle", path = "ui.showModel", label = "OPT_MODEL" },
    { type = "toggle", path = "ui.showAlternatives", label = "OPT_SHOW_ALTERNATIVES", tooltip = "TIP_SHOW_ALTERNATIVES" },
    { type = "toggle", path = "ui.showPending", label = "OPT_SHOW_PENDING" },
    { type = "toggle", path = "ui.showUnverified", label = "OPT_SHOW_UNVERIFIED" },
    { type = "choice", path = "ui.symbolStyle", label = "OPT_SYMBOLS", values = function() return choices("SYMBOLS_", { "ICONS", "TEXT" }) end },
    { type = "toggle", path = "ui.hideOtherFaction", label = "OPT_HIDE_OTHER_FACTION" },

    { type = "header", text = "SETTINGS_POPUPS" },
    { type = "choice", path = "popups.mode", label = "OPT_POPUP_MODE", values = function() return choices("POPUP_MODE_", { "TOAST", "MODAL", "CHAT", "OFF" }) end },
    { type = "toggle", path = "popups.onInstanceEnter", label = "OPT_POPUP_ENTER" },
    { type = "toggle", path = "popups.beforeBoss", label = "OPT_POPUP_BOSS" },
    { type = "toggle", path = "popups.includeAlts", label = "OPT_POPUP_ALTS" },
    { type = "choice", path = "popups.duration", label = "OPT_POPUP_DURATION", values = function()
        return numbers({ 0, 6, 8, 12, 20, 30 }, function(n) return n == 0 and L["DURATION_STAY"] or (n .. " s") end)
    end },
    { type = "toggle", path = "popups.sound", label = "OPT_POPUP_SOUND" },
    { type = "toggle", path = "popups.showAllBosses", label = "OPT_POPUP_ALL_BOSSES" },
    { type = "toggle", path = "popups.nothingHere", label = "OPT_POPUP_NOTHING" },

    { type = "header", text = "SETTINGS_TOOLTIP" },
    { type = "toggle", path = "tooltip.enabled", label = "OPT_TOOLTIP" },
    { type = "toggle", path = "tooltip.showAlts", label = "OPT_TOOLTIP_ALTS" },
    { type = "toggle", path = "tooltip.showRank", label = "OPT_TOOLTIP_RANK" },
    { type = "toggle", path = "loot.highlight", label = "OPT_LOOT_HIGHLIGHT" },
    { type = "choice", path = "loot.minRank", label = "OPT_LOOT_RANK", values = function() return choices("RANK_", { "BIS", "ALT", "EASY" }) end },
    { type = "toggle", path = "loot.chatAlert", label = "OPT_LOOT_CHAT" },

    { type = "header", text = "SETTINGS_CONTROLLER" },
    { type = "choice", path = "controller.mode", label = "OPT_CONTROLLER_MODE", values = function() return choices("CONTROLLER_MODE_", { "AUTO", "NATIVE", "CONSOLEPORT", "OFF" }) end },
    { type = "choice", path = "controller.glyphs", label = "OPT_GLYPHS", values = function() return choices("GLYPHS_", { "AUTO", "XBOX", "PLAYSTATION", "TEXT" }) end },
    { type = "toggle", path = "controller.hints", label = "OPT_HINTS" },
    { type = "toggle", path = "controller.vibration", label = "OPT_VIBRATION" },
    { type = "toggle", path = "controller.keyboardNav", label = "OPT_KEYBOARD_NAV", tooltip = "TIP_KEYBOARD_NAV" },

    { type = "header", text = "SETTINGS_PLANNER" },
    { type = "choice", path = "planner.maxPinned", label = "OPT_MAX_PINNED", values = function() return numbers({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }) end },
    { type = "choice", path = "planner.otherWeight", label = "OPT_OTHER_WEIGHT", tooltip = "TIP_OTHER_WEIGHT", values = function()
        return numbers({ 0, 0.2, 0.4, 0.6, 0.8, 1 }, function(n) return ("%d %%"):format(n * 100) end)
    end },
    { type = "choice", path = "waypoints.provider", label = "OPT_WAYPOINTS", values = function() return choices("WAYPOINTS_", { "AUTO", "TOMTOM", "BLIZZARD" }) end },

    { type = "header", text = "SETTINGS_DATA" },
    { type = "text", id = "dataInfo" },
    { type = "button", label = "BTN_RUN_SETUP", action = function()
        if ns.Onboarding then
            ns.UI:Hide()
            ns.Onboarding:Show(true)
        end
    end },
    { type = "button", label = "BTN_RESET_CHAR", action = function()
        Widgets.Confirm(L["CONFIRM_RESET_CHAR"], function()
            ns:GetModule("DB"):ResetCurrentChar()
        end)
    end },
    { type = "button", label = "BTN_REMOVE_STALE", action = function()
        local n = ns:GetModule("DB"):CountStale()
        if n == 0 then
            ns:Print(L["NO_STALE_CHARS"])
            return
        end
        Widgets.Confirm(L["CONFIRM_REMOVE_STALE"]:format(n), function()
            ns:Print(L["REMOVED_STALE"]:format(ns:GetModule("DB"):RemoveStale()))
        end)
    end },
    { type = "button", label = "BTN_EXPORT", action = function()
        if ns.ExportUI then ns.ExportUI:ShowExport() end
    end, enabled = function() return ns.ExportUI ~= nil end },
    { type = "button", label = "BTN_IMPORT", action = function()
        if ns.ExportUI then ns.ExportUI:ShowImport() end
    end, enabled = function() return ns.ExportUI ~= nil end },
}

-- Side effects of settings (kept here so every UI path behaves the same).
local function onSettingChanged(_, _, path)
    if path == "ui.scale" and ns.UI.ApplyScale then
        ns.UI:ApplyScale()
    elseif path == "ui.backgroundOpacity" then
        Theme.RefreshOpacity()
    elseif path == "controller.keyboardNav" and ns.UI.UpdateKeyboard then
        ns.UI.UpdateKeyboard()
        ns.FocusManager:RefreshVisual()
    end
end

-- ---------------------------------------------------------------------------
-- Building controls
-- ---------------------------------------------------------------------------

local ROW = 34

--- Builds controls for `defs` into `parent` starting at y; returns list of controls and the end y.
function View.BuildControls(parent, defs, context, panel, width)
    local controls = {}
    local y = 4
    for _, def in ipairs(defs) do
        local c
        if def.type == "header" then
            y = y + (y > 4 and 10 or 0)
            c = Theme.CreateHeader(parent, L[def.text])
            c:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -y)
            y = y + 26
        elseif def.type == "toggle" then
            c = Widgets.CreateToggle(parent, {
                label = L[def.label], labelWidth = 300, width = 140, context = context, scrollList = panel,
                tooltip = def.tooltip and L[def.tooltip] or nil,
                get = function()
                    local v = getPath(def.path)
                    if def.invert then
                        return not v
                    end
                    return v == true
                end,
                set = function(v)
                    if def.invert then
                        v = not v
                    end
                    setPath(def.path, v)
                end,
            })
            c:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -y)
            c.value.bjScrollY = y
            y = y + ROW
        elseif def.type == "choice" then
            c = Widgets.CreateSelector(parent, {
                label = L[def.label], labelWidth = 300, width = 220, context = context, scrollList = panel,
                tooltip = def.tooltip and L[def.tooltip] or nil,
                values = def.values,
                get = function() return getPath(def.path) end,
                set = function(v)
                    if def.path == "controller.mode" and v == "OFF" and ns.Gamepad and ns.Gamepad:IsVisualActive() then
                        Widgets.Confirm(L["CONTROLLER_DISABLE_CONFIRM"], function() setPath(def.path, v) end)
                    else
                        setPath(def.path, v)
                    end
                end,
            })
            c:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -y)
            c.value.bjScrollY = y
            y = y + ROW
        elseif def.type == "slider" then
            c = Widgets.CreateSlider(parent, {
                label = L[def.label], labelWidth = 300, width = 140, context = context, scrollList = panel,
                tooltip = def.tooltip and L[def.tooltip] or nil,
                min = def.min, max = def.max, step = def.step, default = def.default, format = def.format,
                get = function() return getPath(def.path) end,
                set = function(v) setPath(def.path, v) end,
                preview = def.preview,
            })
            c:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -y)
            c.value.bjScrollY = y
            c.reset.bjScrollY = y
            y = y + ROW
        elseif def.type == "button" then
            c = Theme.CreateButton(parent, L[def.label], 300, 28)
            c:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -y)
            c:SetScript("OnClick", def.action)
            c.bjScrollY = y
            c.def = def
            ns.FocusManager:Register(c, { context = context, scrollList = panel })
            y = y + ROW
        elseif def.type == "text" then
            c = Theme.FontString(parent, "GameFontHighlightSmall")
            c:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -y)
            c:SetWidth((width or 600) - 40)
            c:SetWordWrap(true)
            c.id = def.id
            y = y + 110
        end
        c.def = def
        controls[#controls + 1] = c
    end
    return controls, y
end

function View:DataInfoText()
    local stats = ns.DataAPI:GetStats()
    local status = {}
    for _, s in ipairs({ "STUB", "DRAFT", "REVIEWED", "VERIFIED" }) do
        if stats.byStatus[s] then
            status[#status + 1] = ("%s %d"):format(s, stats.byStatus[s])
        end
    end
    local invalid = ns.ItemCache:GetInvalidIds()
    local invalidText = #invalid > 0 and table.concat(invalid, ", ", 1, math.min(#invalid, 30)) or L["NONE"]
    local lines = {
        L["DATA_VERSION_LINE"]:format(ns.version, ns.DataAPI:GetVersion() or "?"),
        L["DATA_COUNTS_LINE"]:format(stats.builds, table.concat(status, ", "), stats.items, stats.unverified, stats.pending, stats.instances),
        L["DATA_CHARS_LINE"]:format(Util.Count(ns.db.chars), ns:GetModule("DB"):CountStale()),
        L["DATA_INVALID_LINE"]:format(#invalid, invalidText),
    }
    return table.concat(lines, "\n")
end

function View:Create(parent)
    local w, h = parent:GetWidth(), parent:GetHeight()
    local panel = Widgets.CreateScrollPanel(parent, w, h)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    self.panel = panel
    local controls, endY = View.BuildControls(panel.child, View.DEFINITIONS, "MAIN", panel, w)
    self.controls = controls
    panel:SetContentHeight(endY + 10)
end

function View:Refresh()
    for _, c in ipairs(self.controls or {}) do
        if c.Refresh then
            c:Refresh()
        elseif c.id == "dataInfo" then
            c:SetText(self:DataInfoText())
        elseif c.def and c.def.enabled and c.SetEnabledState then
            c:SetEnabledState(c.def.enabled())
        end
    end
end

function View:OnShow()
    self:Refresh()
end

function View:GetDefaultFocus()
    for _, c in ipairs(self.controls or {}) do
        if c.value then
            return c.value
        end
    end
end

function View:GetHints()
    return {
        { button = "PADDLEFT", label = L["HINT_CHANGE"] },
        { button = "PAD1", label = L["HINT_SELECT"] },
    }
end

ns.UI:RegisterView("SETTINGS", View)

-- ---------------------------------------------------------------------------
-- Blizzard settings panel category
-- ---------------------------------------------------------------------------

local BLIZZARD_DEFS = {
    { type = "choice", path = "ui.skin", label = "OPT_SKIN", tooltip = "TIP_SKIN", values = function() return choices("SKIN_", Theme.SKINS) end },
    { type = "toggle", path = "minimap.hide", invert = true, label = "OPT_MINIMAP" },
    { type = "toggle", path = "tooltip.enabled", label = "OPT_TOOLTIP" },
    { type = "choice", path = "popups.mode", label = "OPT_POPUP_MODE", values = function() return choices("POPUP_MODE_", { "TOAST", "MODAL", "CHAT", "OFF" }) end },
    { type = "toggle", path = "loot.highlight", label = "OPT_LOOT_HIGHLIGHT" },
}

local Blizzard = ns:NewModule("SettingsPanel")

function Blizzard:OnEnable()
    ns:On("BJ_SETTINGS_CHANGED", View, onSettingChanged)
    local f = CreateFrame("Frame")
    f:SetSize(600, 400)
    f:Hide()
    local title = Theme.FontString(f, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
    title:SetText(L["ADDON_TITLE"])
    local open = Theme.CreateButton(f, L["BTN_OPEN_SETTINGS"], 260, 28)
    open:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
    open:SetScript("OnClick", function()
        if _G.SettingsPanel and _G.SettingsPanel.Hide then
            pcall(_G.SettingsPanel.Hide, _G.SettingsPanel)
        end
        ns.UI:OpenSettings()
    end)
    local holder = CreateFrame("Frame", nil, f)
    holder:SetPoint("TOPLEFT", open, "BOTTOMLEFT", -12, -16)
    holder:SetSize(560, 200)
    local controls = View.BuildControls(holder, BLIZZARD_DEFS, "BLIZZARD_SETTINGS", nil, 560)
    f:SetScript("OnShow", function()
        for _, c in ipairs(controls) do
            if c.Refresh then
                c:Refresh()
            end
        end
    end)
    self.frame = f
    self.category = ns.Compat.RegisterSettingsCategory(f, L["ADDON_TITLE"])
end
