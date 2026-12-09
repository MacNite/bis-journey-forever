--[[
    BiS Journey – UI/Views/ItemDetail.lua
    Overlay over the right half of the main window (focus context "DETAIL", B closes). Two modes:
      * item: icon, name, slot, item level, bind type, "not verified" badge, used by (this character + alts),
              sources sorted by effort with requirement status, reagents have/need, effort + drop chance,
              actions (pin, mark obtained, waypoint, link, dressing room, custom list, loot browser).
      * slot: every entry of one slot of the active build/phase (incl. pending), each opens item mode.

      ns.UI:OpenDetail(itemId, context)  ns.UI:OpenSlotPanel(slot)  ns.UI:CloseDetail(silent)
      ns.UI.detail:IsOpen() / :Refresh() / :GetHints()

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §7
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Util = ns.Util

local Detail = ns:NewModule("ItemDetailView")
ns.UI.detail = Detail

local WIDTH = 440
local LINE_GAP = 4

local frame, panel
local texts, buttons, items = {}, {}, {}
local usedTexts, usedButtons, usedItems = 0, 0, 0
local y = 0
local state = { mode = nil, itemId = nil, slot = nil, fromSlot = nil }
Detail.state = state

-- ---------------------------------------------------------------------------
-- Pools
-- ---------------------------------------------------------------------------

local function resetPools()
    for i = 1, #texts do
        texts[i]:Hide()
    end
    for i = 1, #buttons do
        buttons[i]:Hide()
        buttons[i].bjAction = nil
    end
    for i = 1, #items do
        items[i]:Clear()
    end
    usedTexts, usedButtons, usedItems = 0, 0, 0
    y = 8
end

local function addText(text, font, indent)
    usedTexts = usedTexts + 1
    local fs = texts[usedTexts]
    if not fs then
        fs = Theme.FontString(panel.child, "GameFontHighlight")
        fs:SetWordWrap(true)
        texts[usedTexts] = fs
    end
    fs:SetFontObject(font or "GameFontHighlight")
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", panel.child, "TOPLEFT", 8 + (indent or 0), -y)
    fs:SetWidth(WIDTH - 40 - (indent or 0))
    fs:SetText(text or "")
    fs:Show()
    local h = fs:GetStringHeight() or 14
    if not h or h < 12 then
        h = 14
    end
    y = y + h + LINE_GAP
    return fs
end

local function addButton(text, action, x, width)
    usedButtons = usedButtons + 1
    local b = buttons[usedButtons]
    if not b then
        b = Theme.CreateButton(panel.child, "", 130, 26)
        b:SetScript("OnClick", function(self)
            if self.bjAction then
                self.bjAction(self)
            end
        end)
        ns.FocusManager:Register(b, {
            context = "DETAIL",
            scrollList = panel,
            onActivate = function(self)
                if self.bjAction then
                    self.bjAction(self)
                end
            end,
        })
        buttons[usedButtons] = b
    end
    b:SetSize(width or 130, 26)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", panel.child, "TOPLEFT", 8 + (x or 0), -y)
    b:SetLabel(text)
    b:SetEnabledState(true)
    b.bjAction = action
    b.bjScrollY = y
    b:Show()
    return b
end

local function addItem(itemId, info, onClick)
    usedItems = usedItems + 1
    local b = items[usedItems]
    if not b then
        b = Widgets.CreateItemButton(panel.child, {
            size = 30, list = true, width = WIDTH - 50, context = "DETAIL", scrollList = panel,
            onClick = function(self) if self.bjClick then self.bjClick(self) else self:OpenDetail() end end,
        })
        items[usedItems] = b
    end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", panel.child, "TOPLEFT", 8, -y)
    b.bjClick = onClick
    b.bjScrollY = y
    b:SetItem(itemId, info)
    y = y + 36
    return b
end

local function space(n)
    y = y + (n or 6)
end

-- ---------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------

local function create()
    if frame then
        return frame
    end
    local main = ns.UI:GetFrame()
    local content = main and main.content or _G.UIParent
    frame = Theme.CreatePanel(content, "BisJourneyDetail")
    frame:SetFrameLevel((content:GetFrameLevel() or 1) + 20)
    frame:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, 0)
    frame:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
    frame:SetWidth(WIDTH)
    frame:SetSize(WIDTH, content:GetHeight() or 500)
    frame:EnableMouse(true)
    Theme.ApplyBackdrop(frame, { 0.06, 0.06, 0.08, 0.98 })
    frame.title = Theme.FontString(frame, "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -8)
    frame.title:SetPoint("RIGHT", frame, "RIGHT", -40, 0)
    local close = Theme.CreateButton(frame, "X", 28, 26)
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() Detail:Back() end)
    ns.FocusManager:Register(close, { context = "DETAIL", onActivate = function() Detail:Back() end })
    frame.close = close
    panel = Widgets.CreateScrollPanel(frame, WIDTH - 8, (content:GetHeight() or 500) - 40)
    panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -36)
    panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    frame:Hide()
    return frame
end

function Detail:IsOpen()
    return frame ~= nil and frame:IsShown()
end

local function firstFocus()
    for i = 1, usedItems do
        if items[i]:IsShown() then
            return items[i]
        end
    end
    for i = 1, usedButtons do
        if buttons[i]:IsShown() then
            return buttons[i]
        end
    end
    return frame and frame.close
end

local function show()
    create()
    local wasOpen = frame:IsShown()
    frame:Show()
    Detail:Render()
    panel:ScrollTo(0)
    if not wasOpen then
        ns.FocusManager:PushContext("DETAIL", {
            onBack = function() Detail:Back() end,
            defaultFocus = firstFocus,
        })
    else
        ns.FocusManager:ClearFocus()
        if ns.FocusManager:IsActive() then
            ns.FocusManager:SetFocus(firstFocus())
        end
    end
    ns.UI:UpdateHints()
end

function Detail:OpenItem(itemId, context)
    state.fromSlot = (self:IsOpen() and state.mode == "slot") and state.slot or nil
    state.mode, state.itemId, state.context = "item", itemId, context
    show()
end

function Detail:OpenSlot(slot)
    state.mode, state.slot, state.fromSlot = "slot", slot, nil
    show()
end

--- B / close: item opened from a slot panel returns to it, otherwise closes.
function Detail:Back()
    if state.mode == "item" and state.fromSlot then
        local slot = state.fromSlot
        state.fromSlot = nil
        self:OpenSlot(slot)
        return
    end
    self:Close()
end

function Detail:Close(silent)
    if not frame or not frame:IsShown() then
        return
    end
    frame:Hide()
    state.mode = nil
    ns.FocusManager:PopContext("DETAIL")
    if not silent then
        Theme.PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
    end
    ns.UI:UpdateHints()
end

function Detail:Refresh()
    if self:IsOpen() then
        self:Render()
    end
end

-- ---------------------------------------------------------------------------
-- Item mode
-- ---------------------------------------------------------------------------

local function bindText(bind)
    return bind and L["BIND_" .. bind] or nil
end

--- Sources sorted by effort tier (ascending), then by type order.
function Detail.SortedSources(itemId)
    local list = {}
    for i, src in ipairs(ns.DataAPI:GetSources(itemId)) do
        local effort = ns.Effort and ns.Effort.ForSource and ns.Effort:ForSource(src, itemId) or nil
        list[#list + 1] = { src = src, effort = effort, order = i }
    end
    table.sort(list, function(a, b)
        local ta, tb = a.effort and a.effort.score or 0, b.effort and b.effort.score or 0
        if ta ~= tb then
            return ta < tb
        end
        return a.order < b.order
    end)
    return list
end

local function sourceLocation(src)
    if ns.Waypoints and ns.Waypoints.LocationForSource then
        return ns.Waypoints:LocationForSource(src)
    end
    return nil
end

local function renderItem()
    local itemId = state.itemId
    local data = ns.DataAPI:GetItem(itemId)
    local cache = ns.ItemCache
    local name = cache:GetName(itemId) or (data and Util.Loc(data.name)) or ("#" .. tostring(itemId))
    frame.title:SetText(L["DETAIL_TITLE"])

    local header = addItem(itemId, {
        name = name,
        verified = data and data.verified,
        status = ns.Inventory and (ns.Inventory:IsObtained(itemId) and (ns.Inventory:GetStatus(itemId) == "EQUIPPED" and "EQUIPPED" or "OWNED") or "MISSING"),
        subtitle = (function()
            local parts = {}
            local slot = cache:GetEquipLoc(itemId)
            local usage = ns.Builds:GetUsage(itemId)[1]
            if usage then
                parts[#parts + 1] = ns.Format.SlotName(usage.slot)
            elseif slot and _G[slot] then
                parts[#parts + 1] = _G[slot]
            end
            local ilvl = cache:GetItemLevel(itemId) or (data and data.itemLevel)
            if ilvl then
                parts[#parts + 1] = L["DETAIL_ILVL"]:format(ilvl)
            end
            local b = bindText(data and data.bind)
            if b then
                parts[#parts + 1] = b
            end
            return table.concat(parts, " · ")
        end)(),
    }, function() end)
    header.bjHeader = true
    if cache:IsInvalid(itemId) then
        addText(Theme.Color(L["INVALID_ITEM"], "WARN"), "GameFontNormalSmall")
    end
    if data and data.verified == false then
        addText(Theme.Color(L["DATA_NOT_VERIFIED"], "WARN"), "GameFontNormalSmall")
    end
    if data and data.notes then
        addText(Util.Loc(data.notes), "GameFontDisableSmall")
    end
    space(4)

    -- Actions (two per line)
    local actions = {}
    local pinned = ns.Planner and ns.Planner.IsPinned and ns.Planner:IsPinned({ type = "ITEM", id = itemId })
    if ns.Planner and ns.Planner.TogglePin then
        actions[#actions + 1] = { pinned and L["BTN_UNPIN"] or L["BTN_PIN"], function()
            ns.Planner:TogglePin({ type = "ITEM", id = itemId })
            Detail:Refresh()
        end }
    end
    local obtained = ns.Inventory:IsObtained(itemId)
    actions[#actions + 1] = { obtained and L["BTN_MARK_MISSING"] or L["BTN_MARK_OBTAINED"], function()
        ns.Inventory:ToggleManual(itemId)
        Detail:Refresh()
    end }
    actions[#actions + 1] = { L["BTN_LINK"], function()
        local link = cache:GetLink(itemId)
        if link and _G.ChatEdit_InsertLink then
            _G.ChatEdit_InsertLink(link)
        end
    end }
    if _G.DressUpItemLink then
        actions[#actions + 1] = { L["BTN_DRESSUP"], function()
            _G.DressUpItemLink(cache:GetLink(itemId))
        end }
    end
    if ns.CustomLists and ns.Builds:GetActive() then
        actions[#actions + 1] = { L["BTN_CUSTOM"], function(btn)
            ns.UI:OpenCustomMenu(btn, itemId, state.fromSlot)
        end }
    end
    local loot = ns.UI:GetView("LOOT")
    if loot and loot.ShowItem then
        actions[#actions + 1] = { L["BTN_LOOT_BROWSER"], function()
            Detail:Close(true)
            ns.UI:Show("LOOT")
            loot:ShowItem(itemId)
        end }
    end
    for i, a in ipairs(actions) do
        local col = (i - 1) % 2
        addButton(a[1], a[2], col * 200, 190)
        if col == 1 or i == #actions then
            y = y + 30
        end
    end
    space(6)

    -- Used by
    addText(Theme.Color(L["DETAIL_USED_BY"], "HEADER"), "GameFontNormal")
    local any = false
    for _, need in ipairs(ns.Progress:WhoNeeds(itemId)) do
        any = true
        addText(ns.Format.CharName(need.charKey) .. ": " .. ns.Format.UsageLine(need), "GameFontHighlightSmall", 8)
    end
    if not any then
        local phase = ns.Builds:GetPhase()
        for _, u in ipairs(ns.Builds:GetUsage(itemId)) do
            if ns.Builds:IsSelected(u.build) and u.phase == phase then
                any = true
                addText(ns.Format.UsageLine(u), "GameFontHighlightSmall", 8)
            end
        end
    end
    if not any then
        addText(L["DETAIL_NOT_USED"], "GameFontDisableSmall", 8)
    end
    space(6)

    -- Sources
    addText(Theme.Color(L["DETAIL_SOURCES"], "HEADER"), "GameFontNormal")
    local sources = Detail.SortedSources(itemId)
    if #sources == 0 then
        addText(L["DETAIL_NO_SOURCES"], "GameFontDisableSmall", 8)
    end
    for _, s in ipairs(sources) do
        local src = s.src
        addText(ns.Format.SourceLine(src), "GameFontHighlight", 8)
        if s.effort then
            addText(ns.Format.EffortText(s.effort), "GameFontDisableSmall", 16)
        end
        for _, r in ipairs(ns.Format.Requirements(src.requires)) do
            addText(ns.Format.RequirementMarkup(r), "GameFontHighlightSmall", 16)
        end
        if src.type == "craft" then
            local raw = src.raw or {}
            local recipe = raw.recipe
            if recipe and recipe.sources then
                for _, rs in ipairs(recipe.sources) do
                    local n = ns.DataAPI.NormalizeSource and ns.DataAPI:NormalizeSource(rs) or { type = rs.type, raw = rs }
                    addText(L["DETAIL_RECIPE_FROM"]:format(ns.Format.SourceLine(n)), "GameFontDisableSmall", 16)
                end
            end
            if raw.reagents and #raw.reagents > 0 then
                addText(L["DETAIL_REAGENTS"], "GameFontNormalSmall", 16)
                for _, r in ipairs(raw.reagents) do
                    local have = ns.Inventory:GetCount(r.item)
                    local rname = cache:GetName(r.item) or (r.name and Util.Loc(r.name)) or ("#" .. r.item)
                    local col = have >= r.count and "OWNED" or "WARN"
                    addText(("%s  %s"):format(Theme.Color(L["DETAIL_HAVE_NEED"]:format(have, r.count), col), rname),
                        "GameFontHighlightSmall", 24)
                end
            end
        end
        local loc = sourceLocation(src)
        if loc then
            addButton(L["BTN_WAYPOINT"], function()
                ns.Waypoints:Set(loc)
            end, 16, 130)
            y = y + 30
        end
        space(4)
    end
end

-- ---------------------------------------------------------------------------
-- Slot mode
-- ---------------------------------------------------------------------------

local function bestSourceText(itemId)
    local sources = Detail.SortedSources(itemId)
    local s = sources[1]
    if not s then
        return L["DETAIL_NO_SOURCES"]
    end
    local text = ns.Format.SourceLine(s.src)
    if #sources > 1 then
        text = text .. " (+" .. (#sources - 1) .. ")"
    end
    return text
end
Detail.BestSourceText = bestSourceText

local function renderSlot()
    local slot = state.slot
    frame.title:SetText(L["PAPERDOLL_SLOT_TITLE"]:format(ns.Format.SlotName(slot)))
    local build, phase = ns.Builds:GetActive(), ns.Builds:GetPhase()
    if not build then
        addText(L["PAPERDOLL_NO_BUILD"], "GameFontDisable")
        return
    end
    local s = ns.Progress:GetSlotState(build, phase, slot)
    for _, id in ipairs(s.equipped or {}) do
        addItem(id, { status = "EQUIPPED", subtitle = L["EQUIPPED_LABEL"] })
    end
    if s.equipped and #s.equipped > 0 then
        space(6)
    end
    for _, e in ipairs(s.entries) do
        local data = ns.DataAPI:GetItem(e.item)
        local effort = ns.Effort and ns.Effort.ForItem and ns.Effort:ForItem(e.item) or nil
        addItem(e.item, {
            rank = e.rank, status = e.status, verified = data and data.verified,
            effort = effort and effort.tier, isNext = s.nextUpgrade ~= nil and s.nextUpgrade.item == e.item,
            subtitle = (e.custom and (L["CUSTOM_ENTRY"] .. " · ") or "") .. (bestSourceText(e.item) or ""),
        })
    end
    if ns.CustomLists and ns.CustomLists:IsCustomized(build, phase, slot) then
        space(4)
        addButton(L["BTN_RESET_SLOT"], function()
            Widgets.Confirm(L["CONFIRM_RESET_SLOT"]:format(ns.Format.SlotName(slot)), function()
                ns.CustomLists:ResetSlot(build, phase, slot)
                Detail:Refresh()
            end)
        end, 0, 200)
        y = y + 30
    end
    if ns.db.global.ui.showPending ~= false then
        for _, p in ipairs(ns.Builds:GetPending(build, phase)) do
            if p.slot == slot then
                addItem(nil, {
                    pending = true, rank = p.rank, name = Util.Loc(p.name),
                    sourceText = p.sourceText and Util.Loc(p.sourceText) or nil,
                    subtitle = p.sourceText and Util.Loc(p.sourceText) or L["ID_PENDING"],
                }, function() end)
            end
        end
    end
    if #s.entries == 0 then
        addText(L["PAPERDOLL_EMPTY_SLOT"], "GameFontDisable")
    end
end

function Detail:Render()
    if not frame then
        return
    end
    resetPools()
    if state.mode == "item" and state.itemId then
        renderItem()
    elseif state.mode == "slot" and state.slot then
        renderSlot()
    end
    panel:SetContentHeight(y + 10)
end

function Detail:GetHints(focus)
    if focus and focus.itemId then
        return {
            { button = "PAD1", label = L["HINT_DETAIL"] },
            { button = "PAD3", label = L["HINT_OBTAINED"] },
            { button = "PAD4", label = L["HINT_PIN"] },
        }
    end
    return { { button = "PAD2", label = L["HINT_BACK"] } }
end

-- Public entry points on ns.UI
function ns.UI:OpenDetail(itemId, context)
    if itemId then
        Detail:OpenItem(itemId, context)
    end
end

function ns.UI:OpenSlotPanel(slot)
    Detail:OpenSlot(slot)
end

function ns.UI:CloseDetail(silent)
    Detail:Close(silent)
end

--- Slot an item would go into for the active build: explicit slot, current usage, else its equip location.
function Detail.CustomSlotFor(itemId, slot)
    if slot then
        return slot
    end
    local build = ns.Builds:GetActive()
    for _, u in ipairs(ns.Builds:GetUsage(itemId)) do
        if u.build == build then
            return u.slot
        end
    end
    return ns.Compat.SlotForEquipLoc(ns.ItemCache:GetEquipLoc(itemId))
end

--- Custom-list menu (popup list, controller friendly): rank, move, remove, reset.
function ns.UI:OpenCustomMenu(anchor, itemId, slot)
    local CL = ns.CustomLists
    local build, phase = ns.Builds:GetActive(), ns.Builds:GetPhase()
    slot = Detail.CustomSlotFor(itemId, slot)
    if not build or not slot then
        ns:Print(L["CUSTOM_NO_SLOT"])
        return
    end
    local inList
    for _, e in ipairs(ns.Builds:GetSlotEntries(build, phase, slot)) do
        if e.item == itemId then
            inList = e
        end
    end
    local values = {
        { value = "BIS", text = L["CUSTOM_SET_BIS"] },
        { value = "ALT", text = L["CUSTOM_SET_ALT"] },
        { value = "EASY", text = L["CUSTOM_SET_EASY"] },
    }
    if inList then
        values[#values + 1] = { value = "UP", text = L["CUSTOM_MOVE_UP"] }
        values[#values + 1] = { value = "DOWN", text = L["CUSTOM_MOVE_DOWN"] }
        values[#values + 1] = { value = "REMOVE", text = L["CUSTOM_REMOVE"] }
    end
    if CL:IsCustomized(build, phase, slot) then
        values[#values + 1] = { value = "RESET", text = L["BTN_RESET_SLOT"] }
    end
    Widgets.OpenPopupList(anchor, values, inList and inList.rank, function(choice)
        local ok, reason = true, nil
        if CL.RANKS[choice] then
            if inList then
                ok = CL:SetRank(build, phase, slot, itemId, choice)
            else
                ok, reason = CL:AddEntry(build, phase, slot, itemId, choice)
            end
        elseif choice == "UP" or choice == "DOWN" then
            ok = CL:Move(build, phase, slot, itemId, choice == "UP" and -1 or 1)
            reason = not ok and "MOVE" or nil
        elseif choice == "REMOVE" then
            CL:RemoveEntry(build, phase, slot, itemId)
        elseif choice == "RESET" then
            CL:ResetSlot(build, phase, slot)
        end
        if not ok then
            ns:Print(L["CUSTOM_FAIL_" .. (reason or "INVALID")] or L["CUSTOM_FAIL_INVALID"])
        else
            ns:Print(L["CUSTOM_SAVED"]:format(ns.Format.SlotName(slot), ns.Format.BuildName(build)))
        end
        Detail:Refresh()
    end)
end
