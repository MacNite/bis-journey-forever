--[[
    BiS Journey – UI/Widgets/ScrollList.lua
    Lightweight virtualised scroll list with FocusManager integration. A fixed pool of row frames is
    re-bound to data on scroll (no ScrollBox/FauxScrollFrame templates: identical behaviour on every
    client build and easy to drive from the focus manager – technical decision, see SPEC_UI §2.4).

      local list = Widgets.CreateScrollList(parent, { rowHeight = 40, width = 400, height = 300,
                     createRow = function(listFrame, index) return row end,   -- row may register focus widgets
                     updateRow = function(row, data, dataIndex) end })        -- with scrollList = list
      list:SetData(array) / list:Refresh() / list:ScrollTo(offset) / list:ScrollBy(delta)

    Focus: widgets registered with `scrollList = list` and `row.bjRowIndex` set (done automatically for
    widgets created in createRow when the row passes them in row.focusWidgets) make the list scroll when the
    focus moves past the first/last visible row (focus stays on the same row frame, content moves).
    Mouse wheel and the right stick (ScrollBy) scroll.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2.4
]]
local _, ns = ...
local Theme = ns.Theme
ns.Widgets = ns.Widgets or {}
local Widgets = ns.Widgets

local ListMixin = {}

function ListMixin:NumVisible()
    return #self.rows
end

function ListMixin:MaxOffset()
    return math.max(0, #self.data - #self.rows)
end

function ListMixin:Refresh()
    for i, row in ipairs(self.rows) do
        local dataIndex = self.offset + i
        local item = self.data[dataIndex]
        if item ~= nil then
            row.dataIndex = dataIndex
            row:Show()
            self.opts.updateRow(row, item, dataIndex)
        else
            row.dataIndex = nil
            row:Hide()
        end
    end
    local max = self:MaxOffset()
    if self.scrollbar then
        self.scrollbar:SetShown(max > 0)
        self.scrollbar:SetMinMaxValues(0, max)
        self.scrollbar.updating = true
        self.scrollbar:SetValue(self.offset)
        self.scrollbar.updating = false
    end
    if self.emptyText then
        self.emptyText:SetShown(#self.data == 0)
    end
end

function ListMixin:SetData(data, keepOffset)
    self.data = data or {}
    if not keepOffset then
        self.offset = 0
    end
    self.offset = math.max(0, math.min(self.offset, self:MaxOffset()))
    self:Refresh()
end

function ListMixin:ScrollTo(offset)
    offset = math.max(0, math.min(math.floor(offset + 0.5), self:MaxOffset()))
    if offset ~= self.offset then
        self.offset = offset
        self:Refresh()
        return true
    end
    return false
end

function ListMixin:ScrollBy(delta)
    return self:ScrollTo(self.offset + delta)
end

--- Called by the FocusManager before spatial navigation; returns true if it scrolled.
function ListMixin:HandleFocusMove(widget, dir)
    local rowIndex = widget.bjRowIndex
    if not rowIndex then
        return false
    end
    local lastVisible = math.min(#self.rows, #self.data - self.offset)
    if dir == "down" and rowIndex >= lastVisible and self.offset < self:MaxOffset() then
        return self:ScrollBy(1)
    elseif dir == "up" and rowIndex <= 1 and self.offset > 0 then
        return self:ScrollBy(-1)
    end
    return false
end

function ListMixin:EnsureVisible()
    -- rows are always visible (pooled); nothing to do
end

function ListMixin:SetEmptyText(text)
    if not self.emptyText then
        self.emptyText = Theme.FontString(self, "GameFontDisable")
        -- both sides anchored + word wrap: long (translated) texts stay inside narrow columns
        self.emptyText:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -20)
        self.emptyText:SetPoint("TOPRIGHT", self, "TOPRIGHT", -18, -20)
        self.emptyText:SetWordWrap(true)
        self.emptyText:SetJustifyH("CENTER")
    end
    self.emptyText:SetText(text)
end

function Widgets.CreateScrollList(parent, opts)
    local f = CreateFrame("Frame", nil, parent)
    for k, v in pairs(ListMixin) do
        f[k] = v
    end
    f.opts = opts
    f.data = {}
    f.offset = 0
    f.rows = {}
    local rowHeight = opts.rowHeight or Theme.sizes.row
    f:SetSize(opts.width or 300, opts.height or 300)
    local count = math.max(1, math.floor((opts.height or 300) / rowHeight))
    for i = 1, count do
        local row = opts.createRow(f, i)
        row:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(i - 1) * rowHeight)
        row:SetPoint("RIGHT", f, "RIGHT", -14, 0)
        row:SetHeight(rowHeight)
        row.bjRowIndex = i
        for _, w in ipairs(row.focusWidgets or {}) do
            w.bjRowIndex = i
        end
        f.rows[i] = row
    end
    local bar = CreateFrame("Slider", nil, f)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(10)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    bar:SetThumbTexture(Theme.textures.WHITE)
    local thumb = bar.GetThumbTexture and bar:GetThumbTexture()
    if thumb then
        thumb:SetSize(10, 30)
        thumb:SetVertexColor(0.6, 0.6, 0.6, 0.8)
    end
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0, 0, 0, 0.4)
    bar:SetValueStep(1)
    bar:SetScript("OnValueChanged", function(self, value)
        if not self.updating then
            f:ScrollTo(value)
        end
    end)
    f.scrollbar = bar
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(self, delta)
        self:ScrollBy(-delta * 3)
    end)
    return f
end

-- ---------------------------------------------------------------------------
-- Scroll panel: free-form content (settings, detail panels) in a ScrollFrame.
-- Widgets registered with `scrollList = panel` and a `bjScrollY` (offset from the top of the content)
-- are scrolled into view when they receive focus.
-- ---------------------------------------------------------------------------

local PanelMixin = {}

function PanelMixin:SetContentHeight(h)
    self.contentHeight = h
    self.child:SetHeight(math.max(h, 1))
    self:UpdateRange()
end

function PanelMixin:UpdateRange()
    local max = math.max(0, (self.contentHeight or 0) - (self:GetHeight() or 0))
    self.maxScroll = max
    self.bar:SetShown(max > 0)
    self.bar:SetMinMaxValues(0, max)
    if (self.scroll:GetVerticalScroll() or 0) > max then
        self:ScrollTo(max)
    end
end

function PanelMixin:ScrollTo(y)
    y = math.max(0, math.min(y, self.maxScroll or 0))
    self.scroll:SetVerticalScroll(y)
    self.bar.updating = true
    self.bar:SetValue(y)
    self.bar.updating = false
end

function PanelMixin:ScrollBy(delta)
    self:ScrollTo((self.scroll:GetVerticalScroll() or 0) + delta)
    return true
end

function PanelMixin:EnsureVisible(widget)
    local y = widget.bjScrollY
    if not y then
        return
    end
    local h = widget:GetHeight() or 30
    local top = self.scroll:GetVerticalScroll() or 0
    local view = self:GetHeight() or 0
    if y < top then
        self:ScrollTo(y - 8)
    elseif y + h > top + view then
        self:ScrollTo(y + h - view + 8)
    end
end

function PanelMixin:HandleFocusMove()
    return false
end

--- Returns panel; put content into panel.child (width = panel width - 16).
function Widgets.CreateScrollPanel(parent, width, height)
    local f = CreateFrame("Frame", nil, parent)
    for k, v in pairs(PanelMixin) do
        f[k] = v
    end
    f:SetSize(width, height)
    local scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 0)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 16, 1)
    scroll:SetScrollChild(child)
    f.scroll, f.child = scroll, child
    local bar = CreateFrame("Slider", nil, f)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(10)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    bar:SetThumbTexture(Theme.textures.WHITE)
    local thumb = bar.GetThumbTexture and bar:GetThumbTexture()
    if thumb then
        thumb:SetSize(10, 30)
        thumb:SetVertexColor(0.6, 0.6, 0.6, 0.8)
    end
    bar:SetValueStep(1)
    bar:SetScript("OnValueChanged", function(self, value)
        if not self.updating then
            f:ScrollTo(value)
        end
    end)
    f.bar = bar
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(self, delta)
        self:ScrollBy(-delta * 40)
    end)
    f.contentHeight = 0
    f.maxScroll = 0
    return f
end

-- ---------------------------------------------------------------------------
-- Confirmation dialog (own frame, controller-navigable; replaces StaticPopup for our actions)
-- ---------------------------------------------------------------------------

local confirm

function Widgets.Confirm(text, onYes, yesText)
    local L = ns.L
    if not confirm then
        confirm = Theme.CreatePanel(_G.UIParent, "BisJourneyConfirm")
        confirm:SetSize(380, 156)
        confirm:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 120)
        confirm:SetFrameStrata("FULLSCREEN_DIALOG")
        confirm:SetClampedToScreen(true)
        confirm:EnableMouse(true)
        Theme.ApplyBackdrop(confirm, "POPUP")
        confirm.text = Theme.FontString(confirm, "GameFontHighlight")
        confirm.text:SetPoint("TOPLEFT", confirm, "TOPLEFT", 14, -14)
        confirm.text:SetPoint("TOPRIGHT", confirm, "TOPRIGHT", -14, -14)
        confirm.text:SetWordWrap(true)
        confirm.text:SetJustifyH("CENTER")
        confirm.yes = Theme.CreateButton(confirm, L["YES"], 140, 28)
        confirm.yes:SetPoint("BOTTOMLEFT", confirm, "BOTTOMLEFT", 30, 40)
        confirm.no = Theme.CreateButton(confirm, L["CANCEL"], 140, 28)
        confirm.no:SetPoint("BOTTOMRIGHT", confirm, "BOTTOMRIGHT", -30, 40)
        confirm.no:SetScript("OnClick", function() confirm:Hide() end)
        confirm.yes:SetScript("OnClick", function()
            local fn = confirm.onYes
            confirm:Hide()
            if fn then
                fn()
            end
        end)
        confirm.hint, confirm.refreshHints = Widgets.CreateDialogHints(confirm, {
            { button = "PAD1", label = L["HINT_SELECT"] }, { button = "PAD2", label = L["CANCEL"] },
        })
        confirm:SetScript("OnHide", function()
            ns.FocusManager:PopContext("CONFIRM")
            if ns.Gamepad then ns.Gamepad:DetachWindow(confirm) end
        end)
        ns.FocusManager:Register(confirm.yes, { context = "CONFIRM" })
        ns.FocusManager:Register(confirm.no, { context = "CONFIRM" })
        tinsert(_G.UISpecialFrames, "BisJourneyConfirm")
    end
    confirm.text:SetText(text)
    confirm.yes:SetLabel(yesText or L["YES"])
    confirm.onYes = onYes
    Theme.FitToScreen(confirm)
    confirm:Show()
    confirm.refreshHints()
    ns.FocusManager:PushContext("CONFIRM", {
        onBack = function() confirm:Hide() end,
        defaultFocus = function() return confirm.no end,
    })
    if ns.Gamepad then ns.Gamepad:AttachWindow(confirm) end
    return confirm
end
