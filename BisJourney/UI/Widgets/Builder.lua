--[[
    BiS Journey – UI/Widgets/Builder.lua
    Pooled content builder for a scroll panel (Journey, Sets, Alternatives, Tracker). Each Refresh calls
    Reset, adds widgets top to bottom and calls Finish; widgets are reused from pools.

      b = Widgets.NewBuilder(panel, width)
      b:Text(text, font?, indent?, color?)       wrapping text line
      b:Header(text)                             section heading
      b:Button(text, action, x?, w?, advance?)   action button (32 px)
      b:ListRow(o)                               quiet list row: o = { title, sub?, action?, indent?, width?,
                                                 key?, advance?, selected? } – wrapping title + one supporting line
      b:Row(text, action, indent?, w?, advance?) ListRow with a title only
      b:Items(ids, x?) / b:ItemLine(id, info, text, indent?) / b:ItemRow(entries, label?, labelW?, x?)
      b:Labels(labels, x?, step?) / b:Bar(p, label) / b:Space(n?) / b:Advance(h) / b:Finish()

    Reuse never leaks state: every bj* field (callbacks, flags, keys), label geometry and an open tooltip of a
    pooled widget are cleared on Reset. Rows/buttons with a logical key (bjKey) keep the controller focus across
    a refresh; if the key disappears (filter, collapse) the nearest visible widget is focused instead.
    Every widget registers with the FocusManager (A = action, X = bjSecondary, Y = bjPin).
]]
local _, ns = ...
local Theme = ns.Theme
local Widgets = ns.Widgets

local BUTTON_H = 32 -- minimum focus/click target
local ROW_MIN_H = 32
local ICON = 32

Widgets.BUILDER_BUTTON_H = BUTTON_H

-- bj* fields that belong to the widget itself, not to the row it currently shows
local KEEP = { bjBg = true, bjBuilder = true }

local function clearFlags(w)
    for k in pairs(w) do
        if type(k) == "string" and k:sub(1, 2) == "bj" and not KEEP[k] then
            w[k] = nil
        end
    end
end

local function hideOwnTooltip(w)
    local tip = _G.GameTooltip
    if tip and tip.GetOwner and tip:GetOwner() == w then
        tip:Hide()
    end
end

--- Shared click / focus behaviour of builder buttons and rows. Right-click only ever runs the secondary
--- action (map pin, …) and never falls through to the primary one.
local function wire(self, btn)
    btn.bjBuilder = self
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(s, button)
        if button == "RightButton" then
            if s.bjSecondary then
                s.bjSecondary(s)
            end
            return
        end
        if s.bjAction then
            s.bjAction(s)
        end
    end)
    -- tooltip on mouse-over; the FocusManager calls OnEnter/OnLeave for controller focus too
    btn:SetScript("OnEnter", function(s) if s.bjTooltip then s.bjTooltip(s) end end)
    btn:SetScript("OnLeave", function(s)
        if s.bjTooltip then
            hideOwnTooltip(s)
        end
    end)
    ns.FocusManager:Register(btn, {
        context = "MAIN", scrollList = self.panel,
        onActivate = function(s) if s.bjAction then s.bjAction(s) end end,
        onSecondary = function(s) if s.bjSecondary then s.bjSecondary(s) end end,
        onTertiary = function(s) if s.bjPin then s.bjPin(s) end end,
    })
end

local Builder = {}
Builder.__index = Builder

function Widgets.NewBuilder(panel, width)
    return setmetatable({ panel = panel, width = width, texts = {}, buttons = {}, rows = {}, items = {}, bars = {},
        y = 0, nt = 0, nb = 0, nr = 0, ni = 0, nbar = 0 }, Builder)
end

--- Every widget the builder currently shows (buttons, rows, item buttons).
function Builder:Widgets()
    local out = {}
    for _, list in ipairs({ self.buttons, self.rows, self.items }) do
        for _, w in ipairs(list) do
            if w:IsShown() then
                out[#out + 1] = w
            end
        end
    end
    return out
end

function Builder:Reset()
    local focus = ns.FocusManager:GetFocus()
    if focus and focus.bjBuilder == self then
        self.restore = { key = focus.bjKey, y = focus.bjScrollY }
    end
    for _, list in ipairs({ self.buttons, self.rows, self.items }) do
        for _, w in ipairs(list) do
            hideOwnTooltip(w)
            clearFlags(w)
        end
    end
    for _, list in ipairs({ self.texts, self.buttons, self.rows, self.bars }) do
        for _, w in ipairs(list) do
            w:Hide()
        end
    end
    for _, w in ipairs(self.items) do
        w:Clear()
    end
    self.nt, self.nb, self.nr, self.ni, self.nbar = 0, 0, 0, 0, 0
    self.y = 6
end

function Builder:Text(text, font, indent, color)
    self.nt = self.nt + 1
    local fs = self.texts[self.nt]
    if not fs then
        fs = Theme.FontString(self.panel.child, "GameFontHighlight")
        fs:SetWordWrap(true)
        self.texts[self.nt] = fs
    end
    fs:SetFontObject(font or "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (indent or 0), -self.y)
    fs:SetWidth(self.width - 20 - (indent or 0))
    fs:SetText(color and Theme.Color(text, color) or text or "")
    fs:Show()
    local h = math.max(fs:GetStringHeight() or 12, 12)
    self.y = self.y + h + 4
    return fs
end

function Builder:Header(text)
    self.y = self.y + 4
    return self:Text(text, "GameFontNormal", 0, "HEADER")
end

--- Action button at the current line; `advance` = false keeps the line for more buttons.
function Builder:Button(text, action, x, w, advance)
    self.nb = self.nb + 1
    local btn = self.buttons[self.nb]
    if not btn then
        btn = Theme.CreateButton(self.panel.child, "", 120, BUTTON_H)
        wire(self, btn)
        self.buttons[self.nb] = btn
    end
    -- default label geometry (a previous use may have changed font / anchors / justification)
    btn.label:SetFontObject("GameFontHighlightSmall")
    btn.label:ClearAllPoints()
    btn.label:SetPoint("LEFT", btn, "LEFT", 2, 0)
    btn.label:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    btn.label:SetJustifyH("CENTER")
    btn:ClearAllPoints()
    btn:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (x or 0), -self.y)
    btn:SetSize(w or 120, BUTTON_H)
    btn:SetLabel(text)
    btn:SetEnabledState(true)
    btn.bjAction = action
    btn.bjScrollY = self.y
    btn:Show()
    if advance ~= false then
        self.y = self.y + BUTTON_H + 2
    end
    return btn
end

local function newRow(self)
    local row = CreateFrame("Button", nil, self.panel.child)
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.07) -- hover: faint; controller focus: the FocusManager's ring
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    local c = Theme.colors.FOCUS
    row.sel:SetColorTexture(c[1], c[2], c[3], 0.14)
    row.line = row:CreateTexture(nil, "BACKGROUND")
    row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 0)
    row.line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 0)
    row.line:SetHeight(1)
    local r = Theme.colors.ROW
    row.line:SetColorTexture(r[1], r[2], r[3], 0.08)
    row.title = Theme.FontString(row, "GameFontHighlight")
    row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -5)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(true)
    row.sub = Theme.FontString(row, "GameFontHighlightSmall")
    row.sub:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
    row.sub:SetJustifyH("LEFT")
    row.sub:SetWordWrap(true)
    row.label = row.title
    wire(self, row)
    return row
end

--- Quiet list row: state + wrapping title, one supporting line; height grows with the text (min 32 px).
function Builder:ListRow(o)
    self.nr = self.nr + 1
    local row = self.rows[self.nr]
    if not row then
        row = newRow(self)
        self.rows[self.nr] = row
    end
    local indent = o.indent or 0
    local w = o.width or (self.width - 24 - indent)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + indent, -self.y)
    row:SetWidth(w)
    row.title:SetFontObject(o.titleFont or "GameFontHighlight")
    row.title:SetWidth(w - 12)
    row.title:SetText(o.title or "")
    local h = 5 + math.max(row.title:GetStringHeight() or 12, 12)
    if o.sub and o.sub ~= "" then
        row.sub:SetWidth(w - 12)
        row.sub:SetText(Theme.Color(o.sub, "DIM"))
        row.sub:Show()
        h = h + 2 + math.max(row.sub:GetStringHeight() or 10, 10)
    else
        row.sub:SetText("")
        row.sub:Hide()
    end
    h = math.max(ROW_MIN_H, h + 5)
    row:SetHeight(h)
    row.sel:SetShown(o.selected == true)
    row.bjAction = o.action
    row.bjKey = o.key
    row.bjScrollY = self.y
    row.bjHeight = h
    row:Show()
    if o.advance ~= false then
        self.y = self.y + h + 2
    end
    return row
end

--- Row with a title only (checklists, toggles).
function Builder:Row(text, action, indent, w, advance)
    return self:ListRow({ title = text, action = action, indent = indent, width = w, advance = advance })
end

--- Advance past a line of widgets placed with advance = false (h = tallest of them).
function Builder:Advance(h)
    self.y = self.y + math.max(h or 0, BUTTON_H) + 2
end

local function itemButton(self, x, y)
    self.ni = self.ni + 1
    local it = self.items[self.ni]
    if not it then
        it = Widgets.CreateItemButton(self.panel.child, { size = ICON - 4, context = "MAIN", scrollList = self.panel })
        it.bjBuilder = self
        self.items[self.ni] = it
    end
    it:ClearAllPoints()
    it:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", x, -y)
    it.bjScrollY = y
    return it
end

function Builder:Items(ids, x)
    local cx = 6 + (x or 0)
    for i, id in ipairs(ids) do
        if i > 10 then
            break
        end
        local it = itemButton(self, cx, self.y)
        local data = ns.DataAPI:GetItem(id)
        it:SetItem(id, { status = ns.Inventory:IsObtained(id) and "OWNED" or nil, verified = data and data.verified,
            effort = ns.Effort:ForItem(id).tier })
        it.bjKey = "item:" .. tostring(id)
        cx = cx + ICON + 4
    end
    if #ids > 0 then
        self.y = self.y + ICON + 4
    end
end

--- Item icon with a text block to its right (name, source lines …). `info` goes to ItemButton:SetItem.
function Builder:ItemLine(id, info, text, indent)
    local y0 = self.y
    local it = itemButton(self, 6 + (indent or 0), y0)
    it:SetItem(id, info or {})
    it.bjKey = "item:" .. tostring(id)
    self:Text(text, "GameFontHighlightSmall", (indent or 0) + ICON + 6)
    self.y = math.max(self.y, y0 + ICON + 4)
    return it
end

--- One line of item icons with explicit infos: entries = { {item=, info=} }; `label` text in front.
function Builder:ItemRow(entries, label, labelW, x)
    local y0 = self.y
    local cx = 6 + (x or 0)
    if label then
        local fs = self:Text(label, "GameFontNormalSmall", x or 0)
        fs:SetWidth(labelW or 80)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", cx, -(y0 + 10))
        cx = cx + (labelW or 80)
    end
    local buttons = {}
    local startX, y = cx, y0
    for _, e in ipairs(entries) do
        if cx + ICON > self.width - 12 and cx > startX then
            cx, y = startX, y + ICON + 4 -- wrap instead of running past the panel edge
        end
        local it = itemButton(self, cx, y)
        it:SetItem(e.item, e.info or {})
        it.bjKey = "item:" .. tostring(e.item)
        buttons[#buttons + 1] = it
        cx = cx + ICON + 4
    end
    self.y = y + ICON + 4
    return buttons
end

--- Small labels at fixed x offsets on one line (column headings above an ItemRow).
function Builder:Labels(labels, x, step)
    local y0 = self.y
    step = step or (ICON + 4)
    for i, text in ipairs(labels) do
        local fs = self:Text(text, "GameFontDisableSmall", (x or 0) + (i - 1) * step)
        fs:SetWidth(step + 4)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (x or 0) + (i - 1) * step, -y0)
    end
    self.y = y0 + 14
end

function Builder:Bar(p, label)
    self.nbar = self.nbar + 1
    local bar = self.bars[self.nbar]
    if not bar then
        bar = Widgets.CreateProgressBar(self.panel.child, self.width - 30, 16)
        self.bars[self.nbar] = bar
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6, -self.y)
    bar:SetProgress(p, label)
    bar:Show()
    self.y = self.y + 22
end

function Builder:Space(n)
    self.y = self.y + (n or 6)
end

--- Widget showing `key` (first match), or nil.
function Builder:FindKey(key)
    if key == nil then
        return nil
    end
    for _, w in ipairs(self:Widgets()) do
        if w.bjKey == key then
            return w
        end
    end
    return nil
end

--- Put the controller focus back after a refresh: same logical key, else the nearest visible widget.
function Builder:RestoreFocus()
    local r = self.restore
    self.restore = nil
    if not r then
        return
    end
    local FM = ns.FocusManager
    local target = self:FindKey(r.key)
    if not (target and FM:IsFocusable(target)) then
        target = nil
        local best
        for _, w in ipairs(self:Widgets()) do
            if FM:IsFocusable(w) and w.bjScrollY then
                local d = math.abs(w.bjScrollY - (r.y or 0))
                if not best or d < best then
                    best, target = d, w
                end
            end
        end
    end
    if not target then
        return
    end
    if target == FM:GetFocus() then
        FM:RefreshVisual() -- same pooled widget, new content: refresh ring + tooltip
    else
        FM:SetFocus(target)
    end
end

function Builder:Finish()
    self.panel:SetContentHeight(self.y + 10)
    self:RestoreFocus()
end

--- Scroll so the widget is visible and focus it (no activation).
function Builder:Reveal(w)
    if not w then
        return
    end
    if w.bjScrollY and self.panel.ScrollTo then
        self.panel:ScrollTo(math.max(0, w.bjScrollY - 8))
    end
    ns.FocusManager:SetFocus(w)
end

--- Item icon at x on the current line (no advance), e.g. a reward icon beside a row.
function Builder:ItemAt(id, info, x)
    local it = itemButton(self, 6 + (x or 0), self.y)
    it:SetItem(id, info or {})
    it.bjKey = "item:" .. tostring(id)
    return it
end
