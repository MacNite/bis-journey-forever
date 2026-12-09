--[[
    BiS Journey – UI/Views/Journey.lua
    Left: next-step card (title, subtitle, item icons, actions), up next (Planner), easy wins (effort ≤ 2),
    pinned goals (move up/down, unpin), preparation (enchants, consumables), progress of every selected build.
    Right: route checklist of the active build (shared routes collapsible, ✓ / open / manual, manual tick,
    route progress).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §5
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Util = ns.Util

local View = {}
View.key = "JOURNEY"

local collapsed = {}
View.collapsed = collapsed

-- ---------------------------------------------------------------------------
-- Pooled content builder for a scroll panel
-- ---------------------------------------------------------------------------

local function newBuilder(panel, width)
    local b = { panel = panel, width = width, texts = {}, buttons = {}, items = {}, bars = {}, y = 0 }
    function b:Reset()
        for _, list in ipairs({ self.texts, self.buttons, self.bars }) do
            for _, w in ipairs(list) do
                w:Hide()
            end
        end
        for _, w in ipairs(self.items) do
            w:Clear()
        end
        self.nt, self.nb, self.ni, self.nbar = 0, 0, 0, 0
        self.y = 6
    end
    function b:Text(text, font, indent, color)
        self.nt = self.nt + 1
        local fs = self.texts[self.nt]
        if not fs then
            fs = Theme.FontString(self.panel.child, "GameFontHighlight")
            fs:SetWordWrap(true)
            self.texts[self.nt] = fs
        end
        fs:SetFontObject(font or "GameFontHighlight")
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (indent or 0), -self.y)
        fs:SetWidth(self.width - 20 - (indent or 0))
        fs:SetText(color and Theme.Color(text, color) or text or "")
        fs:Show()
        local h = math.max(fs:GetStringHeight() or 12, 12)
        self.y = self.y + h + 4
        return fs
    end
    function b:Header(text)
        self.y = self.y + 4
        return self:Text(text, "GameFontNormal", 0, "HEADER")
    end
    --- Button at the current line; `advance` = false keeps the line for more buttons.
    function b:Button(text, action, x, w, advance)
        self.nb = self.nb + 1
        local btn = self.buttons[self.nb]
        if not btn then
            btn = Theme.CreateButton(self.panel.child, "", 120, 26)
            btn.label:SetFontObject("GameFontHighlightSmall")
            btn:SetScript("OnClick", function(s) if s.bjAction then s.bjAction(s) end end)
            ns.FocusManager:Register(btn, {
                context = "MAIN", scrollList = self.panel,
                onActivate = function(s) if s.bjAction then s.bjAction(s) end end,
                onTertiary = function(s) if s.bjPin then s.bjPin(s) end end,
            })
            self.buttons[self.nb] = btn
        end
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (x or 0), -self.y)
        btn:SetSize(w or 120, 26)
        btn:SetLabel(text)
        btn:SetEnabledState(true)
        btn.bjAction, btn.bjPin = action, nil
        btn.bjScrollY = self.y
        btn:Show()
        if advance ~= false then
            self.y = self.y + 30
        end
        return btn
    end
    --- Left-aligned text button (checklist / list row).
    function b:Row(text, action, indent)
        local btn = self:Button(text, action, indent or 0, self.width - 24 - (indent or 0))
        btn.label:ClearAllPoints()
        btn.label:SetPoint("LEFT", btn, "LEFT", 6, 0)
        btn.label:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
        btn.label:SetJustifyH("LEFT")
        return btn
    end
    function b:Items(ids, x)
        local cx = 6 + (x or 0)
        for i, id in ipairs(ids) do
            if i > 10 then
                break
            end
            self.ni = self.ni + 1
            local it = self.items[self.ni]
            if not it then
                it = Widgets.CreateItemButton(self.panel.child, { size = 28, context = "MAIN", scrollList = self.panel })
                self.items[self.ni] = it
            end
            it:ClearAllPoints()
            it:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", cx, -self.y)
            it.bjScrollY = self.y
            local data = ns.DataAPI:GetItem(id)
            it:SetItem(id, { status = ns.Inventory:IsObtained(id) and "OWNED" or nil, verified = data and data.verified,
                effort = ns.Effort:ForItem(id).tier })
            cx = cx + 32
        end
        if #ids > 0 then
            self.y = self.y + 36
        end
    end
    function b:Bar(p, label)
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
    function b:Space(n)
        self.y = self.y + (n or 6)
    end
    function b:Finish()
        self.panel:SetContentHeight(self.y + 10)
    end
    return b
end
View.NewBuilder = newBuilder

-- ---------------------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------------------

local function showInLoot(step)
    local loot = ns.UI:GetView("LOOT")
    if not loot then
        return
    end
    ns.UI:Show("LOOT")
    local key = step.activityKey or step.key
    local kind, a, b = strsplit(":", key)
    local sel = loot.sel
    if kind == "INSTANCE" then
        local inst = ns.DataAPI:GetInstance(a)
        sel.category = inst and inst.type == "RAID" and "RAIDS" or "DUNGEONS"
        sel.expanded = a
        sel.source = { kind = "instance", key = a }
        loot:Refresh()
    elseif step.items and step.items[1] then
        loot:ShowItem(step.items[1])
    end
    return b
end

local function pinFor(step)
    if step.pin then
        return step.pin
    end
    if step.kind == "LEVEL" then
        return nil -- "Reach level 60" is shown automatically below 60 and cannot be pinned
    end
    if step.kind == "ITEM" then
        return { type = "ITEM", id = step.items[1] }
    elseif step.kind == "STEP" then
        return { type = "STEP", key = step.routeStepKey }
    end
    return { type = "ACTIVITY", key = step.key }
end
View.PinFor = pinFor

local function setWaypoint(step)
    if step.waypoint and ns.Waypoints and ns.Waypoints.Set then
        ns.Waypoints:Set(step.waypoint)
    end
end

-- ---------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------

function View:Create(parent)
    local w = parent:GetWidth() or 880
    local h = parent:GetHeight() or 480
    local leftW = math.floor((w - 24) * 0.58)
    local rightW = w - 24 - leftW
    self.left = Widgets.CreateScrollPanel(parent, leftW, h - 8)
    self.left:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -4)
    self.right = Widgets.CreateScrollPanel(parent, rightW, h - 8)
    self.right:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -4)
    self.lb = newBuilder(self.left, leftW)
    self.rb = newBuilder(self.right, rightW)
end

function View:RenderCard(b, step)
    b:Header(L["JOURNEY_NEXT"])
    if not step then
        b:Text(L["NEXT_STEP_NONE"], "GameFontDisable", 6)
        return
    end
    b:Text(step.title, "GameFontNormalLarge", 6)
    b:Text(step.subtitle or "", "GameFontHighlightSmall", 6, "DIM")
    if step.routeStepKey then
        b:Text(L["STEP_ROUTE"], "GameFontDisableSmall", 6)
    end
    b:Items(step.items or {}, 6)
    local x = 6
    local function action(text, fn)
        b:Button(text, fn, x, 130, false)
        x = x + 136
    end
    if step.waypoint and ns.Waypoints then
        action(L["BTN_WAYPOINT"], function() setWaypoint(step) end)
    end
    local pin = pinFor(step)
    if pin then
        local pinned = ns.Planner:IsPinned(pin)
        action(pinned and L["BTN_UNPIN"] or L["BTN_PIN"], function() ns.Planner:TogglePin(pin) end)
    end
    if step.kind ~= "STEP" and step.kind ~= "LEVEL" then
        action(L["BTN_LOOT_BROWSER"], function() showInLoot(step) end)
    end
    if step.kind == "STEP" and step.routeStepKey then
        action(L["BTN_MARK_DONE"], function() ns.Routes:SetManual(step.routeStepKey, true) end)
    end
    b:Space(30)
end

function View:RenderLeft()
    local b = self.lb
    b:Reset()
    local active = ns.Builds:GetActive()
    if not active then
        b:Text(L["PAPERDOLL_NO_BUILD"], "GameFontDisable")
        b:Finish()
        return
    end
    local steps = ns.Planner:GetNextSteps(6)
    self:RenderCard(b, steps[1])

    b:Header(L["JOURNEY_UP_NEXT"])
    for i = 2, #steps do
        local s = steps[i]
        local btn = b:Row(("%s%s  %s"):format(s.pinned and "* " or "", s.title, Theme.Color(s.subtitle or "", "DIM")),
            function() View:FocusStep(s) end)
        local pin = pinFor(s)
        if pin then
            btn.bjPin = function() ns.Planner:TogglePin(pin) end
        end
    end

    b:Header(L["JOURNEY_EASY"])
    local wins = ns.Planner:GetEasyWins(5)
    if #wins == 0 then
        b:Text(L["JOURNEY_NO_EASY"], "GameFontDisableSmall", 6)
    end
    local ids = {}
    for _, c in ipairs(wins) do
        ids[#ids + 1] = c.item
    end
    b:Items(ids, 6)

    b:Header(L["JOURNEY_PINNED"])
    local pinned = ns.Planner:GetPinned()
    if #pinned == 0 then
        b:Text(L["JOURNEY_NO_PINS"], "GameFontDisableSmall", 6)
    end
    for i, pin in ipairs(pinned) do
        local s = ns.Planner:StepForPin(pin)
        local title = s and s.title or ns.Planner.PinKey(pin)
        if s and s.done then
            title = Theme.Color(title, "OWNED") .. " " .. Theme.StatusMarkup("OWNED")
        end
        local rowW = b.width - 24 - 3 * 64
        local btn = b:Button(title, function() if s then View:FocusStep(s) end end, 0, rowW, false)
        btn.label:SetJustifyH("LEFT")
        b:Button(L["BTN_UP"], function() ns.Planner:MovePin(i, -1) end, rowW + 4, 60, false)
        b:Button(L["BTN_DOWN"], function() ns.Planner:MovePin(i, 1) end, rowW + 68, 60, false)
        b:Button("X", function() ns.Planner:TogglePin(pin) end, rowW + 132, 60)
    end

    local r = ns.Builds:Resolve(active)
    if r and ((r.enchants and #r.enchants > 0) or (r.consumables and #r.consumables > 0)) then
        b:Header(L["JOURNEY_PREP"])
        for _, e in ipairs(r.enchants or {}) do
            b:Text(L["PREP_ENCHANT"]:format(ns.Format.SlotName(e.slot), Util.Loc(e.name) or "?"), "GameFontHighlightSmall", 6)
        end
        for _, c in ipairs(r.consumables or {}) do
            local name = ns.ItemCache:GetName(c.item) or ns.DataAPI:GetItemDisplayName(c.item) or ("#" .. c.item)
            local have = ns.Inventory:GetCount(c.item)
            local col = have >= (c.target or 1) and "OWNED" or "WARN"
            b:Text(Theme.Color(L["PREP_CONSUMABLE"]:format(name, have, c.target or 1), col), "GameFontHighlightSmall", 6)
        end
    end

    b:Header(L["JOURNEY_PROGRESS"])
    local phase = ns.Builds:GetPhase()
    for _, key in ipairs(ns.Builds:GetSelected()) do
        local p = ns.Progress:GetBuildProgress(key, phase)
        b:Text(ns.Format.BuildFullName(key), "GameFontHighlightSmall", 6)
        b:Bar(p.percent, ("%d%% · BiS %d/%d"):format(math.floor(p.percent * 100 + 0.5), p.bisOwned, p.bisTotal))
    end
    b:Finish()
end

local STATUS_MARK = { DONE = "OWNED", OPEN = "MISSING", MANUAL = "DIM" }

function View:RenderRight()
    local b = self.rb
    b:Reset()
    local active = ns.Builds:GetActive()
    b:Header(L["JOURNEY_ROUTE"])
    local steps = active and ns.Routes:Expand(active) or {}
    if #steps == 0 then
        b:Text(L["JOURNEY_NO_ROUTE"], "GameFontDisableSmall", 6)
        b:Finish()
        return
    end
    local done, total, pct = ns.Routes:GetProgress(active)
    b:Bar(pct, L["ROUTE_PROGRESS"]:format(done, total, math.floor(pct * 100 + 0.5)))
    local hidden = {}
    for _, e in ipairs(steps) do
        if e.groupKey and (collapsed[e.groupKey] or hidden[e.groupKey]) then
            if e.group then
                hidden[e.key] = true
            end
        else
            local status, info = ns.Routes:GetStatus(e)
            local mark
            if status == "DONE" then
                mark = Theme.Color("[x]", "OWNED")
            elseif status == "MANUAL" then
                mark = Theme.Color("[?]", "DIM")
            else
                mark = "[ ]"
            end
            local text = ns.Planner.RouteStepText(e)
            if e.group then
                text = (collapsed[e.key] and "+ " or "- ") .. text
            end
            local extra = {}
            if info and info.itemsLeft and info.itemsLeft > 0 then
                extra[#extra + 1] = L["ROUTE_ITEMS_LEFT"]:format(info.itemsLeft)
            end
            if status == "MANUAL" then
                extra[#extra + 1] = L["ROUTE_MANUAL"]
            end
            if e.optional then
                extra[#extra + 1] = L["ROUTE_OPTIONAL"]
            end
            if #extra > 0 then
                text = text .. " " .. Theme.Color("(" .. table.concat(extra, ", ") .. ")", STATUS_MARK[status] == "OWNED" and "DIM" or "DIM")
            end
            local btn = b:Row(mark .. " " .. text, function()
                if e.group then
                    collapsed[e.key] = not collapsed[e.key]
                    View:Refresh()
                else
                    ns.Routes:Toggle(e)
                end
            end, e.depth * 14)
            btn.bjRouteEntry = e
            btn.bjPin = not e.group and function() ns.Planner:TogglePin({ type = "STEP", key = e.key }) end or nil
        end
    end
    b:Finish()
end

--- Show a step in the card position (temporary highlight: opens loot browser for activities).
function View:FocusStep(step)
    if step.kind == "ITEM" and step.items[1] then
        ns.UI:OpenDetail(step.items[1])
    elseif step.kind == "STEP" or step.kind == "LEVEL" then
        return
    else
        showInLoot(step)
    end
end

function View:Refresh()
    if not self.lb then
        return
    end
    self:RenderLeft()
    self:RenderRight()
end

function View:GetDefaultFocus()
    for _, btn in ipairs(self.lb and self.lb.buttons or {}) do
        if btn:IsShown() then
            return btn
        end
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
    elseif focus and focus.bjRouteEntry then
        return { { button = "PAD1", label = L["HINT_TICK"] }, { button = "PAD4", label = L["HINT_PIN"] } }
    end
    return { { button = "PAD1", label = L["HINT_SELECT"] } }
end

ns.UI:RegisterView("JOURNEY", View)
ns.JourneyView = View
