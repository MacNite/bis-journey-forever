--[[
    BiS Journey – UI/Widgets/ItemButton.lua
    Item icon button: quality border, rank label (BiS / Alt / Easy), status overlay (equipped/owned/missing),
    effort pips, "?" badge for unverified data, greyed "ID pending" variant, optional name/subtitle (list mode).
    Tooltip on hover AND on controller focus. Mouse: left = detail, shift = link, ctrl = dressing room,
    right = toggle obtained. Controller (via FocusManager): A = detail, X = toggle obtained, Y = pin.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2.3
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
ns.Widgets = ns.Widgets or {}
local Widgets = ns.Widgets

local ItemButtonMixin = {}

local function cache()
    return ns.ItemCache
end

function ItemButtonMixin:SetItem(itemId, info)
    info = info or {}
    self.itemId = itemId
    self.info = info
    local size = self.iconSize
    self.icon:SetSize(size, size)
    if info.pending then
        self.icon:SetTexture(Theme.textures.QUESTION)
        self.icon:SetDesaturated(true)
        self.icon:SetAlpha(0.6)
        self.border:SetColorTexture(0.4, 0.4, 0.4, 1)
    else
        self.icon:SetTexture(itemId and cache():GetIcon(itemId) or Theme.textures.QUESTION)
        self.icon:SetDesaturated(info.dim == true)
        self.icon:SetAlpha(info.dim and 0.55 or 1)
        local r, g, b = 1, 1, 1
        if itemId then
            r, g, b = ns.Compat.GetItemQualityColor(cache():GetQuality(itemId))
        end
        self.border:SetColorTexture(r, g, b, 1)
    end
    self.rank:SetText(info.rank and Theme.RankLabel(info.rank) or "")
    self.status:SetText(info.status and Theme.StatusMarkup(info.status) or "")
    local showUnverified = not ns.db or ns.db.global.ui.showUnverified ~= false
    self.unverified:SetShown(info.verified == false and showUnverified and not info.pending)
    self.effort:SetText(info.effort and Theme.EffortPips(info.effort) or "")
    self.next:SetShown(info.isNext == true)
    self.badge:SetText(info.badge or "")
    if self.nameText then
        local name = info.name or (itemId and cache():GetName(itemId)) or ""
        if info.pending then
            name = Theme.Color(name, "PENDING")
        elseif itemId then
            local _, _, _, hex = ns.Compat.GetItemQualityColor(cache():GetQuality(itemId))
            if hex then
                name = "|c" .. hex .. name .. "|r"
            end
        end
        self.nameText:SetText(name)
        self.subText:SetText(info.subtitle or (info.pending and L["ID_PENDING"]) or "")
    end
    self:Show()
end

function ItemButtonMixin:Clear()
    self.itemId, self.info = nil, nil
    self:Hide()
end

function ItemButtonMixin:ShowTooltip()
    local tip = _G.GameTooltip
    if not tip then
        return
    end
    tip:SetOwner(self, "ANCHOR_RIGHT")
    local info = self.info or {}
    if info.pending then
        tip:SetText(info.name or "?", 0.6, 0.6, 0.6)
        tip:AddLine(L["ID_PENDING_TOOLTIP"], 1, 1, 1, true)
        if info.sourceText then
            tip:AddLine(info.sourceText, 0.9, 0.9, 0.9, true)
        end
    elseif self.itemId then
        tip:SetItemByID(self.itemId)
        if ns.Tooltip and ns.Tooltip.AddOwnLines and not ns.Tooltip.HooksItemTooltips then
            ns.Tooltip:AddOwnLines(tip, self.itemId)
        end
        if info.verified == false then
            tip:AddLine(L["DATA_NOT_VERIFIED"], 1, 0.5, 0.25)
        end
        if info.tooltipExtra then
            tip:AddLine(info.tooltipExtra, 0.8, 0.8, 0.8, true)
        end
    end
    tip:Show()
end

function ItemButtonMixin:HideTooltip()
    local tip = _G.GameTooltip
    if tip and tip:GetOwner() == self then
        tip:Hide()
    end
end

function ItemButtonMixin:OpenDetail()
    if self.itemId and ns.UI and ns.UI.ShowItem then
        ns.UI:ShowItem(self.itemId, self.info and self.info.context)
    end
end

--- Flip the obtained state; `info.onToggled(itemId, previousManualValue)` lets a view offer Undo.
function ItemButtonMixin:ToggleObtained()
    if self.itemId and ns.Inventory and ns.Inventory.ToggleManual then
        local id, info = self.itemId, self.info
        local prev = ns.char and ns.char.manual and ns.char.manual[id]
        ns.Inventory:ToggleManual(id)
        if info and info.onToggled then
            info.onToggled(id, prev)
        end
    end
end

function ItemButtonMixin:TogglePin()
    if self.itemId and ns.Planner and ns.Planner.TogglePin then
        ns.Planner:TogglePin({ type = "ITEM", id = self.itemId })
    end
end

local function onClick(self, button)
    if not self.itemId then
        return
    end
    if button == "RightButton" then
        self:ToggleObtained()
        return
    end
    if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
        local link = cache():GetLink(self.itemId)
        if _G.ChatEdit_InsertLink then
            _G.ChatEdit_InsertLink(link)
        end
        return
    end
    if _G.IsControlKeyDown and _G.IsControlKeyDown() then
        if _G.DressUpItemLink then
            _G.DressUpItemLink(cache():GetLink(self.itemId))
        end
        return
    end
    if self.onClick then
        self.onClick(self, button)
    else
        self:OpenDetail()
    end
end

--- opts = { size = 37, list = bool (name + subtitle to the right), width = list width, context = focus context,
---          onClick = fn(button) (default: item detail) }
function Widgets.CreateItemButton(parent, opts)
    opts = opts or {}
    local size = opts.size or Theme.sizes.icon
    local b = CreateFrame("Button", nil, parent)
    for k, v in pairs(ItemButtonMixin) do
        b[k] = v
    end
    b.iconSize = size
    local width = opts.list and (opts.width or 220) or size
    b:SetSize(width, math.max(size, Theme.sizes.focusMin))
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local border = b:CreateTexture(nil, "BACKGROUND")
    border:SetSize(size + 2, size + 2)
    border:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.border = border
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER", border, "CENTER")
    icon:SetSize(size, size)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.icon = icon

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(border)
    hl:SetColorTexture(1, 1, 1, 0.15)

    b.rank = Theme.FontString(b, "GameFontNormalSmall")
    b.rank:SetPoint("TOPLEFT", border, "TOPLEFT", 1, -1)
    b.status = Theme.FontString(b, "GameFontNormalSmall")
    b.status:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -1, 1)
    b.effort = Theme.FontString(b, "GameFontNormalSmall")
    b.effort:SetPoint("BOTTOMLEFT", border, "BOTTOMLEFT", 1, 1)
    b.unverified = Theme.FontString(b, "GameFontNormalSmall")
    b.unverified:SetPoint("TOPRIGHT", border, "TOPRIGHT", -1, -1)
    b.unverified:SetText(Theme.Color("?", "WARN"))
    b.next = Theme.FontString(b, "GameFontNormalSmall")
    b.next:SetPoint("BOTTOM", border, "TOP", 0, 0)
    b.next:SetText(Theme.Color(L["NEXT_MARKER"], "FOCUS"))
    b.next:Hide()
    b.badge = Theme.FontString(b, "GameFontNormalSmall")
    b.badge:SetPoint("RIGHT", border, "RIGHT", -1, 0)

    if opts.list then
        b.nameText = Theme.FontString(b, "GameFontHighlight")
        b.nameText:SetPoint("TOPLEFT", border, "TOPRIGHT", 6, -2)
        b.nameText:SetPoint("RIGHT", b, "RIGHT", -2, 0)
        b.subText = Theme.FontString(b, "GameFontDisableSmall")
        b.subText:SetPoint("BOTTOMLEFT", border, "BOTTOMRIGHT", 6, 2)
        b.subText:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    end

    b.onClick = opts.onClick
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        self:ShowTooltip()
    end)
    b:SetScript("OnLeave", function(self)
        self:HideTooltip()
    end)

    if opts.context and ns.FocusManager then
        ns.FocusManager:Register(b, {
            context = opts.context,
            scrollList = opts.scrollList,
            onActivate = function(self)
                if self.onClick then
                    self.onClick(self, "LeftButton")
                else
                    self:OpenDetail()
                end
            end,
            onSecondary = function(self) self:ToggleObtained() end,
            onTertiary = function(self) self:TogglePin() end,
            tooltip = function(self) self:ShowTooltip() end,
        })
    end
    b:Hide()
    return b
end
