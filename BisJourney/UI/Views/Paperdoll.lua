--[[
    BiS Journey – UI/Views/Paperdoll.lua
    Character-sheet layout: left column HEAD..WRIST, right column HANDS..TRINKET, bottom row weapons,
    optional 3D model in the middle. Each slot row: slot label (opens the slot panel) → equipped item(s) →
    list entries in rank order with status overlay, "next" marker, pending entries greyed at the end.
    By default only BiS entries are shown (setting ui.showAlternatives); the "+N" button at the end of a
    row then opens the Alternatives tab at that slot (with alternatives shown it opens the slot panel).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §3
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Compat = ns.Compat
local Widgets = ns.Widgets

local View = {}
View.key = "PAPERDOLL"

local LEFT = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST" }
local RIGHT = { "HANDS", "WAIST", "LEGS", "FEET", "FINGER", "TRINKET" }
local BOTTOM = { "MAIN_HAND", "OFF_HAND", "RANGED" }
View.LEFT, View.RIGHT, View.BOTTOM = LEFT, RIGHT, BOTTOM

local ICON = 30
local GAP = 3
local ROW_H = 52
local LABEL_W = 74
local MAX_SIDE = 6 -- entry buttons per side row (incl. pending)
local MAX_BOTTOM = 5
local MORE_W = 28 -- "+N" button at the end of a row
local MODEL_W = 150
local ARROW_W = 10

--- Width of a slot row with `paired` equipped buttons and `entries` list buttons ("+N" button included).
local function rowWidth(paired, entries)
    return LABEL_W + 6 + paired * (ICON + GAP) + ARROW_W + entries * (ICON + GAP) + MORE_W
end
View.RowWidth = rowWidth

--- Entry buttons that fit into `width` (at most `max`, at least 1): rows never reach past their column,
--- the window edge or the model in the middle.
local function fitEntries(width, paired, max)
    local n = math.floor((width - rowWidth(paired, 0)) / (ICON + GAP))
    return math.max(1, math.min(max, n))
end
View.FitEntries = fitEntries

local function phaseAndBuild()
    local build = ns.Builds and ns.Builds:GetActive()
    local phase = ns.Builds and ns.Builds:GetPhase() or "PRERAID"
    return build, phase
end

--- Number of distinct selected builds (current phase) that list the item.
local function selectedBuildCount(itemId)
    local seen, n = {}, 0
    local phase = ns.Builds:GetPhase()
    for _, u in ipairs(ns.Builds:GetUsage(itemId)) do
        if u.phase == phase and ns.Builds:IsSelected(u.build) and not seen[u.build] then
            seen[u.build] = true
            n = n + 1
        end
    end
    return n
end
View.SelectedBuildCount = selectedBuildCount

local function createRow(parent, slot, maxEntries)
    local row = CreateFrame("Frame", nil, parent)
    row.slot = slot
    row.maxEntries = maxEntries
    local paired = Compat.PAIRED_SLOTS[slot] and 2 or 1
    row:SetSize(rowWidth(paired, maxEntries), ROW_H)

    local label = Theme.CreateButton(row, "", LABEL_W, ICON)
    label:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -8)
    label.label:SetFontObject("GameFontNormalSmall")
    label:SetLabel(L["SLOT_" .. slot])
    label:SetScript("OnClick", function()
        View:OpenSlot(slot)
    end)
    ns.FocusManager:Register(label, {
        context = "MAIN",
        onActivate = function() View:OpenSlot(slot) end,
        tooltip = function(self)
            local tip = _G.GameTooltip
            if tip then
                tip:SetOwner(self, "ANCHOR_RIGHT")
                tip:SetText(L["SLOT_" .. slot])
                tip:AddLine(self.statusText or "", 1, 1, 1, true)
                tip:Show()
            end
        end,
    })
    label:SetScript("OnEnter", function(self)
        local fo = ns.FocusManager:GetOptions(self)
        if fo and fo.tooltip then
            fo.tooltip(self)
        end
    end)
    label:SetScript("OnLeave", function()
        if _G.GameTooltip then
            _G.GameTooltip:Hide()
        end
    end)
    row.label = label

    row.status = Theme.FontString(row, "GameFontDisableSmall")
    row.status:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 2, -1)
    row.status:SetWidth(LABEL_W + 80)

    row.equipped = {}
    local x = LABEL_W + 6
    for i = 1, paired do
        local b = Widgets.CreateItemButton(row, { size = ICON, context = "MAIN" })
        b:SetPoint("TOPLEFT", row, "TOPLEFT", x, -8)
        row.equipped[i] = b
        x = x + ICON + GAP
    end
    row.arrow = Theme.FontString(row, "GameFontDisable")
    row.arrow:SetPoint("TOPLEFT", row, "TOPLEFT", x, -14)
    row.arrow:SetText(">")
    x = x + ARROW_W
    row.entries = {}
    for i = 1, maxEntries do
        local b = Widgets.CreateItemButton(row, { size = ICON, context = "MAIN" })
        b:SetPoint("TOPLEFT", row, "TOPLEFT", x, -8)
        row.entries[i] = b
        x = x + ICON + GAP
    end
    row.more = Theme.CreateButton(row, "+", MORE_W - 2, ICON)
    row.more:SetPoint("TOPLEFT", row, "TOPLEFT", x, -8)
    row.more:SetScript("OnClick", function() View:OpenMore(slot) end)
    ns.FocusManager:Register(row.more, {
        context = "MAIN",
        onActivate = function() View:OpenMore(slot) end,
        tooltip = function(self)
            local tip = _G.GameTooltip
            if tip and self.bjTip then
                tip:SetOwner(self, "ANCHOR_RIGHT")
                tip:SetText(self.bjTip, 1, 1, 1, 1, true)
                tip:Show()
            end
        end,
    })
    row.more:SetScript("OnEnter", function(self)
        local fo = ns.FocusManager:GetOptions(self)
        if fo and fo.tooltip then
            fo.tooltip(self)
        end
    end)
    row.more:SetScript("OnLeave", function()
        if _G.GameTooltip then
            _G.GameTooltip:Hide()
        end
    end)
    row.more:Hide()
    return row
end

function View:Create(parent)
    self.parent = parent
    local w = parent:GetWidth() or 880
    self.headerText = Theme.FontString(parent, "GameFontHighlight")
    self.headerText:SetPoint("TOPLEFT", parent, "TOPLEFT", Theme.sizes.pad, -4)
    self.headerText:SetPoint("RIGHT", parent, "RIGHT", -200, 0)

    self.empty = Theme.FontString(parent, "GameFontDisableLarge")
    self.empty:SetPoint("CENTER")
    self.empty:SetWordWrap(true)
    self.empty:SetWidth(500)
    self.empty:SetJustifyH("CENTER")
    self.empty:SetText(L["PAPERDOLL_NO_BUILD"])
    self.empty:Hide()

    self.rows = {}
    local top = -24
    local pad = Theme.sizes.pad
    -- side columns share the width left and right of the model; bottom row: three equal columns
    local sideW = math.floor((w - 2 * pad - MODEL_W - 12) / 2)
    for i, slot in ipairs(LEFT) do
        local row = createRow(parent, slot, fitEntries(sideW, 1, MAX_SIDE))
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", pad, top - (i - 1) * ROW_H)
        self.rows[slot] = row
    end
    for i, slot in ipairs(RIGHT) do
        local paired = Compat.PAIRED_SLOTS[slot] and 2 or 1
        local row = createRow(parent, slot, fitEntries(sideW, paired, MAX_SIDE - (paired - 1)))
        row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -pad, top - (i - 1) * ROW_H)
        self.rows[slot] = row
    end
    local bottomTop = top - #LEFT * ROW_H - 6
    local colW = (w - 2 * pad) / #BOTTOM
    for i, slot in ipairs(BOTTOM) do
        local row = createRow(parent, slot, fitEntries(colW - 2, 1, MAX_BOTTOM))
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + (i - 1) * colW, bottomTop)
        self.rows[slot] = row
    end

    -- Model (optional, DressUpModel may not exist on every client build)
    local ok, model = pcall(CreateFrame, "DressUpModel", nil, parent)
    if ok and model then
        model:SetSize(MODEL_W, 250)
        model:SetPoint("TOP", parent, "TOP", 0, -36)
        self.model = model
    end
    self.modelMode = "BIS"
    self.modelToggle = Theme.CreateButton(parent, L["PAPERDOLL_MODEL_BIS"], MODEL_W, 26)
    self.modelToggle:SetPoint("TOP", parent, "TOP", 0, -292)
    self.modelToggle:SetScript("OnClick", function() View:ToggleModelMode() end)
    ns.FocusManager:Register(self.modelToggle, { context = "MAIN", onActivate = function() View:ToggleModelMode() end })
end

function View:ToggleModelMode()
    self.modelMode = self.modelMode == "BIS" and "GEAR" or "BIS"
    self:UpdateModel()
end

function View:UpdateModel()
    local show = ns.db.global.ui.showModel ~= false
    self.modelToggle:SetShown(show and self.model ~= nil)
    self.modelToggle:SetLabel(self.modelMode == "BIS" and L["PAPERDOLL_MODEL_BIS"] or L["PAPERDOLL_MODEL_GEAR"])
    if not self.model then
        return
    end
    self.model:SetShown(show)
    if not show or not self.parent:IsVisible() then
        return
    end
    local m = self.model
    pcall(m.SetUnit, m, "player")
    if self.modelMode == "BIS" and self.bisItems then
        pcall(m.Undress, m)
        for _, id in ipairs(self.bisItems) do
            local link = ns.ItemCache:GetLink(id)
            if link then
                pcall(m.TryOn, m, link)
            end
        end
    end
end

local function entryInfo(e, slotState, rowSlot)
    local info = {
        rank = e.rank,
        status = e.status,
        verified = ns.DataAPI:GetItem(e.item) and ns.DataAPI:GetItem(e.item).verified,
        isNext = slotState.nextUpgrade ~= nil and slotState.nextUpgrade.item == e.item,
        effort = ns.Effort and ns.Effort.ForItem and ns.Effort:ForItem(e.item).tier or nil,
    }
    if rowSlot == "OFF_HAND" and slotState.twoHand then
        info.dim = true
    end
    local n = selectedBuildCount(e.item)
    if n > 1 then
        info.badge = Theme.Color(tostring(n), "FOCUS")
        info.tooltipExtra = L["BUILDS_BADGE"]:format(n)
    end
    if e.note then
        local note = ns.Util.Loc(e.note)
        info.tooltipExtra = info.tooltipExtra and (info.tooltipExtra .. "\n" .. note) or note
    end
    return info
end

function View:RefreshRow(row, build, phase, pendingBySlot)
    local slot = row.slot
    local s = ns.Progress:GetSlotState(build, phase, slot)
    local equippedIds = s.equipped or {}
    for i, b in ipairs(row.equipped) do
        local id = equippedIds[i]
        if id then
            b:SetItem(id, { status = "EQUIPPED", subtitle = L["EQUIPPED_LABEL"] })
        else
            b:Clear()
        end
    end
    local list = {}
    local showAlts = View.ShowAlternatives()
    local hidden = 0
    for _, e in ipairs(s.entries) do
        if showAlts or e.rank == "BIS" then
            list[#list + 1] = { kind = "entry", e = e }
        else
            hidden = hidden + 1
        end
    end
    if ns.db.global.ui.showPending ~= false then
        for _, p in ipairs(pendingBySlot[slot] or {}) do
            if showAlts or p.rank == "BIS" then
                list[#list + 1] = { kind = "pending", p = p }
            else
                hidden = hidden + 1
            end
        end
    end
    for i, b in ipairs(row.entries) do
        local item = list[i]
        if not item then
            b:Clear()
        elseif item.kind == "entry" then
            b:SetItem(item.e.item, entryInfo(item.e, s, slot))
        else
            local p = item.p
            b:SetItem(nil, {
                pending = true, rank = p.rank, name = ns.Util.Loc(p.name),
                sourceText = p.sourceText and ns.Util.Loc(p.sourceText) or nil,
            })
        end
    end
    local overflow = math.max(0, #list - #row.entries) + hidden
    row.hiddenAlts = hidden
    row.more:SetShown(overflow > 0)
    if overflow > 0 then
        row.more:SetLabel("+" .. overflow)
        row.more.bjTip = hidden > 0 and L["PAPERDOLL_MORE_ALTS"]:format(hidden) or L["PAPERDOLL_MORE_SLOT"]
    end
    local status
    if s.empty then
        status = Theme.Color(L["PAPERDOLL_EMPTY_SLOT"], "PENDING")
    elseif s.covered then
        status = Theme.Color(L["PAPERDOLL_COVERED"], "OWNED")
    elseif slot == "OFF_HAND" and s.twoHand then
        status = Theme.Color(L["PAPERDOLL_TWOHAND"], "DIM")
    elseif s.done then
        status = Theme.Color(L["PAPERDOLL_DONE"], "OWNED")
    else
        status = ("%d/%d %s"):format(s.bisObtained, s.neededBis, L["RANK_BIS"])
    end
    row.status:SetText(status)
    row.label.statusText = status
    row.state = s
    return s
end

function View:Refresh()
    if not self.rows then
        return
    end
    local build, phase = phaseAndBuild()
    local valid = build and ns.Builds:Resolve(build)
    self.empty:SetShown(not valid)
    for _, row in pairs(self.rows) do
        row:SetShown(valid and true or false)
    end
    if not valid then
        self.headerText:SetText("")
        if self.model then
            self.model:Hide()
        end
        self.modelToggle:Hide()
        return
    end
    local pendingBySlot = {}
    for _, p in ipairs(ns.Builds:GetPending(build, phase)) do
        pendingBySlot[p.slot] = pendingBySlot[p.slot] or {}
        table.insert(pendingBySlot[p.slot], p)
    end
    local bis = {}
    for _, slot in ipairs(Compat.SLOT_ORDER) do
        local row = self.rows[slot]
        if row then
            local s = self:RefreshRow(row, build, phase, pendingBySlot)
            for _, e in ipairs(s.entries) do
                if e.rank == "BIS" then
                    bis[#bis + 1] = e.item
                    break
                end
            end
        end
    end
    self.bisItems = bis
    local p = ns.Progress:GetBuildProgress(build, phase)
    self.headerText:SetText(L["PAPERDOLL_HEADER"]:format(p.bisOwned, p.bisTotal, math.floor(p.percent * 100 + 0.5), p.pending))
    self:UpdateModel()
end

function View:OnShow()
    self:UpdateModel()
end

--- Alternatives (ALT / EASY) on the character page? Off by default – they live on the Alternatives tab.
function View.ShowAlternatives()
    return ns.db ~= nil and ns.db.global.ui.showAlternatives == true
end

--- "+N" button: hidden alternatives → Alternatives tab at the slot; otherwise the slot panel.
function View:OpenMore(slot)
    local row = self.rows and self.rows[slot]
    if row and (row.hiddenAlts or 0) > 0 and ns.UI:GetView("ALTS") then
        ns.UI:Show("ALTS")
        ns.UI:GetView("ALTS"):ScrollToSlot(slot)
        return
    end
    self:OpenSlot(slot)
end

function View:OpenSlot(slot)
    if ns.UI.OpenSlotPanel then
        ns.UI:OpenSlotPanel(slot)
    end
end

function View:GetDefaultFocus()
    local row = self.rows and self.rows.HEAD
    if row and row:IsShown() then
        return row.entries[1]:IsShown() and row.entries[1] or row.label
    end
    return nil
end

function View:GetHints(focus)
    if focus and focus.itemId then
        return {
            { button = "PAD1", label = L["HINT_DETAIL"] },
            { button = "PAD3", label = L["HINT_OBTAINED"] },
            { button = "PAD4", label = L["HINT_PIN"] },
        }
    end
    return { { button = "PAD1", label = L["HINT_SLOT"] } }
end

ns.UI:RegisterView("PAPERDOLL", View)
ns.PaperdollView = View
