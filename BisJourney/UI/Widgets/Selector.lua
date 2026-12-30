--[[
    BiS Journey – UI/Widgets/Selector.lua
    Controller-friendly selector `◀ value ▶` replacing dropdown menus (no UIDropDownMenu → no taint):
    builds, phases, filters, settings choices and toggles.
    Mouse: click arrows to cycle, click the value to open an own popup list.
    Controller: left/right cycles when focused, A opens the list, B closes it.

      local sel = Widgets.CreateSelector(parent, { width = 180, context = "MAIN", label = "Phase",
                    values = { {value = "PRERAID", text = "Pre-Raid"}, ... } | function() return list end,
                    get = function() return current end, set = function(value) ... end })
      sel:Refresh()

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2.5
]]
local _, ns = ...
local Theme = ns.Theme
ns.Widgets = ns.Widgets or {}
local Widgets = ns.Widgets

-- focus targets are at least 32 px (SPEC_UI_AND_INPUT, accessibility)
local FOCUS_SIZE = 32
local popup -- shared popup list frame

local function getValues(sel)
    local v = sel.opts.values
    if type(v) == "function" then
        v = v()
    end
    return v or {}
end

local function indexOf(values, value)
    for i, e in ipairs(values) do
        if e.value == value then
            return i
        end
    end
    return nil
end

local SelectorMixin = {}

function SelectorMixin:Refresh()
    local values = getValues(self)
    local cur = self.opts.get and self.opts.get()
    local i = indexOf(values, cur)
    local text = i and values[i].text or (self.opts.emptyText or "–")
    self.valueText:SetText(text)
    local enabled = #values > 1 or (#values == 1 and not i)
    if self.left then
        self.left:SetEnabled(enabled)
        self.right:SetEnabled(enabled)
    end
end

function SelectorMixin:Cycle(delta)
    local values = getValues(self)
    if #values == 0 then
        return
    end
    local i = indexOf(values, self.opts.get and self.opts.get()) or 0
    local n = i + delta
    if self.opts.wrap ~= false then
        n = ((n - 1) % #values) + 1
    else
        n = math.max(1, math.min(#values, n))
    end
    if n ~= i and values[n] then
        self:Select(values[n].value)
    end
end

function SelectorMixin:Select(value)
    if self.opts.set then
        self.opts.set(value)
    end
    Theme.PlaySound("IG_CHARACTER_INFO_TAB")
    self:Refresh()
end

function SelectorMixin:OpenList()
    Widgets.OpenPopupList(self, getValues(self), self.opts.get and self.opts.get(), function(value)
        self:Select(value)
    end)
end

--- opts: width, label (left text), context (focus), values, get, set, wrap (default true), emptyText, tooltip,
---       arrows (default true; false = compact, no < > buttons)
function Widgets.CreateSelector(parent, opts)
    opts = opts or {}
    local width = opts.width or 200
    local f = CreateFrame("Frame", nil, parent)
    for k, v in pairs(SelectorMixin) do
        f[k] = v
    end
    f.opts = opts
    local labelWidth = 0
    if opts.label then
        labelWidth = opts.labelWidth or 150
        f.label = Theme.FontString(f, "GameFontNormal")
        f.label:SetPoint("LEFT", f, "LEFT", 0, 0)
        f.label:SetWidth(labelWidth - 6)
        f.label:SetText(opts.label)
    end
    f:SetSize(width + labelWidth, FOCUS_SIZE)

    local left, right, value
    if opts.arrows == false then
        -- compact: no < > buttons, the value button takes the whole width (clicking it cycles / opens)
        value = Theme.CreateButton(f, "", width, FOCUS_SIZE)
        value:SetPoint("LEFT", f, "LEFT", labelWidth, 0)
        value:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    else
        left = Theme.CreateButton(f, "<", FOCUS_SIZE, FOCUS_SIZE)
        left:SetPoint("LEFT", f, "LEFT", labelWidth, 0)
        left:SetScript("OnClick", function() f:Cycle(-1) end)
        right = Theme.CreateButton(f, ">", FOCUS_SIZE, FOCUS_SIZE)
        right:SetPoint("RIGHT", f, "RIGHT", 0, 0)
        right:SetScript("OnClick", function() f:Cycle(1) end)
        value = Theme.CreateButton(f, "", width - 2 * FOCUS_SIZE - 4, FOCUS_SIZE)
        value:SetPoint("LEFT", left, "RIGHT", 2, 0)
        value:SetPoint("RIGHT", right, "LEFT", -2, 0)
    end
    value:SetScript("OnClick", function() f:OpenList() end)
    value.label:SetFontObject("GameFontHighlight")
    f.left, f.right, f.value, f.valueText = left, right, value, value.label

    if opts.tooltip then
        value:SetScript("OnEnter", function(self)
            local tip = _G.GameTooltip
            tip:SetOwner(self, "ANCHOR_RIGHT")
            tip:SetText(opts.label or "", 1, 0.82, 0)
            tip:AddLine(opts.tooltip, 1, 1, 1, true)
            tip:Show()
        end)
        value:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
    end

    if opts.context and ns.FocusManager then
        -- The value button is the focus target; left/right cycle, A opens the list.
        ns.FocusManager:Register(value, {
            context = opts.context,
            scrollList = opts.scrollList,
            order = opts.order,
            onActivate = function() f:OpenList() end,
            onLeft = function() f:Cycle(-1) end,
            onRight = function() f:Cycle(1) end,
            tooltip = opts.tooltip and value:GetScript("OnEnter") or nil,
        })
    end
    f:Refresh()
    return f
end

--- Simple On/Off selector bound to a getter/setter of a boolean.
function Widgets.CreateToggle(parent, opts)
    local L = ns.L
    local get, set = opts.get, opts.set
    opts.values = { { value = true, text = L["ON"] }, { value = false, text = L["OFF"] } }
    opts.get = function() return get() == true end
    opts.set = function(v) set(v == true) end
    opts.width = opts.width or 120
    local sel = Widgets.CreateSelector(parent, opts)
    sel.value:SetScript("OnClick", function() sel:Cycle(1) end)
    local fo = ns.FocusManager and ns.FocusManager:GetOptions(sel.value)
    if fo then
        fo.onActivate = function() sel:Cycle(1) end
    end
    return sel
end

-- ---------------------------------------------------------------------------
-- Popup list (own frame, not UIDropDownMenu)
-- ---------------------------------------------------------------------------

local MAX_ROWS = 12

local function closePopup()
    if popup and popup:IsShown() then
        popup:Hide()
    end
end
Widgets.ClosePopupList = closePopup

function Widgets.OpenPopupList(anchor, values, current, onPick)
    if not popup then
        popup = Theme.CreatePanel(_G.UIParent, "BisJourneyPopupList")
        popup:SetFrameStrata("FULLSCREEN_DIALOG")
        popup:SetClampedToScreen(true)
        popup:EnableMouse(true)
        Theme.ApplyBackdrop(popup, "POPUP")
        popup.rows = {}
        popup.hint, popup.refreshHints = Widgets.CreateDialogHints(popup, {
            { button = "PAD1", label = ns.L["HINT_SELECT"] }, { button = "PAD2", label = ns.L["HINT_BACK"] },
        })
        popup:SetScript("OnHide", function(self)
            if ns.FocusManager then
                ns.FocusManager:PopContext("POPUP")
            end
            if ns.Gamepad then ns.Gamepad:DetachWindow(self) end
            self.onPick = nil
        end)
        tinsert(_G.UISpecialFrames, "BisJourneyPopupList")
    end
    popup.onPick = onPick
    -- Same effective scale as the anchor (the main window may be scaled), so widths/positions match.
    local uiScale = _G.UIParent.GetEffectiveScale and _G.UIParent:GetEffectiveScale() or 1
    local anchorScale = anchor.GetEffectiveScale and anchor:GetEffectiveScale() or uiScale
    local scale = (uiScale > 0 and anchorScale > 0) and anchorScale / uiScale or 1
    popup:SetScale(scale)
    local width = math.max(anchor:GetWidth() or 160, 160)
    -- Rows that fit below / above the anchor on this screen (small screens, Steam Deck, large UI scale):
    -- open downwards when the list fits there, else upwards, else on the larger side with fewer rows.
    local _, screenH = Theme.ScreenSize()
    screenH = screenH / scale
    local bottom, top = anchor:GetBottom(), anchor:GetTop()
    local below, above = math.huge, math.huge
    if screenH > 0 and bottom and top then
        below = math.floor((bottom - 2 - 40 - Theme.SCREEN_MARGIN / 2) / FOCUS_SIZE)
        above = math.floor((screenH - top - 2 - 40 - Theme.SCREEN_MARGIN / 2) / FOCUS_SIZE)
    end
    local wanted = math.min(#values, MAX_ROWS)
    local openUp = wanted > below and above > below
    local count = math.min(wanted, openUp and above or below)
    if count < math.min(wanted, 3) then
        -- no usable room on either side (e.g. anchored to a full-screen frame): full list, clamped to screen
        openUp, count = false, wanted
    end
    popup.count = count
    popup:SetSize(width, count * FOCUS_SIZE + 40)
    popup:ClearAllPoints()
    if openUp then
        popup:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2)
    else
        popup:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    end
    popup.offset = 0
    local currentIndex = indexOf(values, current) or 1
    if currentIndex > count then
        popup.offset = currentIndex - count
    end
    popup.values = values

    local function render()
        for i = 1, MAX_ROWS do
            local row = popup.rows[i]
            local e = values[i + popup.offset]
            if row then
                if i <= count and e then
                    row.entry = e
                    row:SetLabel((e.value == current and "> " or "") .. e.text)
                    row:Show()
                else
                    row:Hide()
                end
            end
        end
    end
    popup.render = render

    for i = 1, MAX_ROWS do
        local row = popup.rows[i]
        if not row then
            row = Theme.CreateButton(popup, "", width - 10, FOCUS_SIZE)
            row.label:SetJustifyH("LEFT")
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", row, "LEFT", 6, 0)
            row.label:SetPoint("RIGHT", row, "RIGHT", -6, 0)
            row:SetPoint("TOPLEFT", popup, "TOPLEFT", 5, -5 - (i - 1) * FOCUS_SIZE)
            row:SetScript("OnClick", function(self)
                local pick = popup.onPick
                local value = self.entry and self.entry.value
                popup:Hide()
                if pick then
                    pick(value)
                end
            end)
            popup.rows[i] = row
            if ns.FocusManager then
                local rowIndex = i
                ns.FocusManager:Register(row, {
                    context = "POPUP",
                    scrollList = {
                        HandleFocusMove = function(_, _, dir)
                            local vals = popup.values
                            if dir == "down" and rowIndex == popup.count and popup.offset + rowIndex < #vals then
                                popup.offset = popup.offset + 1
                                popup.render()
                                return true
                            elseif dir == "up" and rowIndex == 1 and popup.offset > 0 then
                                popup.offset = popup.offset - 1
                                popup.render()
                                return true
                            end
                            return false
                        end,
                    },
                })
            end
        end
        row:SetWidth(width - 10)
    end
    render()
    popup:EnableMouseWheel(true)
    popup:SetScript("OnMouseWheel", function(_, delta)
        popup.offset = math.max(0, math.min(#values - count, popup.offset - delta))
        render()
    end)
    popup:Show()
    popup.refreshHints()
    if ns.FocusManager then
        ns.FocusManager:PushContext("POPUP", {
            onBack = closePopup,
            defaultFocus = function()
                return popup.rows[math.max(1, currentIndex - popup.offset)]
            end,
        })
    end
    if ns.Gamepad then ns.Gamepad:AttachWindow(popup) end
    return popup
end

-- ---------------------------------------------------------------------------
-- Slider (horizontal, stepped): label · slider · live value · Reset
-- ---------------------------------------------------------------------------

--- opts = { label, labelWidth, width (slider), min, max, step, default, get() → value, set(v) (commit),
---          preview(v) (live, while dragging), format = "%d %%", tooltip, context, scrollList }
--- Dragging previews only; the value is committed on release. Left/right (keyboard, controller) step and commit.
function Widgets.CreateSlider(parent, opts)
    local L = ns.L
    local min, max, step = opts.min or 0, opts.max or 100, opts.step or 1
    local default = opts.default or max
    local fmt = opts.format or "%d"
    local function snap(v)
        if type(v) ~= "number" or v ~= v then
            return default
        end
        v = math.floor((v - min) / step + 0.5) * step + min
        return math.max(min, math.min(max, v))
    end
    local labelWidth = opts.label and (opts.labelWidth or 150) or 0
    local width = opts.width or 140
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(labelWidth + width + 56 + 84, FOCUS_SIZE)
    f.opts = opts
    if opts.label then
        f.label = Theme.FontString(f, "GameFontNormal")
        f.label:SetPoint("LEFT", f, "LEFT", 0, 0)
        f.label:SetWidth(labelWidth - 6)
        f.label:SetText(opts.label)
    end
    local s = CreateFrame("Slider", nil, f)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(width, FOCUS_SIZE) -- full-height hit / focus target, thin track drawn inside
    s:SetPoint("LEFT", f, "LEFT", labelWidth, 0)
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)
    s:EnableMouse(true)
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", s, "LEFT", 4, 0)
    track:SetPoint("RIGHT", s, "RIGHT", -4, 0)
    track:SetHeight(6)
    track:SetColorTexture(0.25, 0.25, 0.30, 0.95)
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    f.slider = s
    f.valueText = Theme.FontString(f, "GameFontHighlight")
    f.valueText:SetPoint("LEFT", s, "RIGHT", 8, 0)
    f.valueText:SetWidth(48)
    f.valueText:SetJustifyH("LEFT")
    f.reset = Theme.CreateButton(f, L["BTN_RESET"], 80, FOCUS_SIZE)
    f.reset:SetPoint("LEFT", f.valueText, "RIGHT", 4, 0)

    function f:Display(v)
        self.updating = true -- programmatic SetValue fires OnValueChanged: no preview / write from it
        self.slider:SetValue(v)
        self.updating = false
        self.valueText:SetText(fmt:format(v))
    end
    function f:Current()
        return snap(self.pending or opts.get())
    end
    function f:Commit()
        local v = self.pending
        self.pending = nil
        if v ~= nil then
            opts.set(v)
        end
    end
    function f:Step(dir)
        local v = snap(self:Current() + dir * step)
        self:Display(v)
        if opts.preview then
            opts.preview(v)
        end
        self.pending = v
        self:Commit()
    end
    function f:Reset()
        self.pending = nil
        opts.set(default)
        self:Refresh()
    end
    function f:Refresh()
        if self.pending == nil then
            self:Display(snap(opts.get()))
        end
    end

    s:SetScript("OnValueChanged", function(_, value)
        if f.updating then
            return
        end
        local v = snap(value)
        f.pending = v
        f.valueText:SetText(fmt:format(v))
        if opts.preview then
            opts.preview(v)
        end
    end)
    s:SetScript("OnMouseUp", function() f:Commit() end)
    s:SetScript("OnHide", function() f:Commit() end)
    f.reset:SetScript("OnClick", function() f:Reset() end)

    if opts.tooltip then
        local function tip(self)
            local t = _G.GameTooltip
            t:SetOwner(self, "ANCHOR_RIGHT")
            t:SetText(opts.label or "", 1, 0.82, 0)
            t:AddLine(opts.tooltip, 1, 1, 1, true)
            t:Show()
        end
        s:SetScript("OnEnter", tip)
        s:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
    end
    if opts.context and ns.FocusManager then
        ns.FocusManager:Register(s, {
            context = opts.context, scrollList = opts.scrollList,
            onLeft = function() f:Step(-1) end,
            onRight = function() f:Step(1) end,
            onActivate = function() end,
            tooltip = opts.tooltip and s:GetScript("OnEnter") or nil,
        })
        ns.FocusManager:Register(f.reset, { context = opts.context, scrollList = opts.scrollList,
            onActivate = function() f:Reset() end })
    end
    f.value = s -- focus target (settings view: default focus, scroll position)
    f:Refresh()
    return f
end
