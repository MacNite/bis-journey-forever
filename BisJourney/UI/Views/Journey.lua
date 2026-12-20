--[[
    BiS Journey – UI/Views/Journey.lua
    Left: next-step card (title, subtitle, item icons, actions), up next (Planner), easy wins (effort ≤ 2),
    pinned goals (move up/down, unpin), preparation (enchants, consumables), progress of every selected build.
    Right: route checklist of the active build (shared routes collapsible, ✓ / open / manual, manual tick,
    route progress). Every row has a tooltip (mouse-over / controller focus) explaining why the step matters
    (Routes:Explain) and where a quest starts; rows with a known location get a "Map" button (also
    right-click / controller X) that sets a map pin via Waypoints.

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
            btn:SetScript("OnClick", function(s, button)
                if button == "RightButton" and s.bjSecondary then
                    s.bjSecondary(s)
                elseif s.bjAction then
                    s.bjAction(s)
                end
            end)
            -- tooltip on mouse-over; the FocusManager calls OnEnter/OnLeave for controller focus too
            btn:SetScript("OnEnter", function(s) if s.bjTooltip then s.bjTooltip(s) end end)
            btn:SetScript("OnLeave", function(s)
                local tip = _G.GameTooltip
                if s.bjTooltip and tip and tip:GetOwner() == s then
                    tip:Hide()
                end
            end)
            ns.FocusManager:Register(btn, {
                context = "MAIN", scrollList = self.panel,
                onActivate = function(s) if s.bjAction then s.bjAction(s) end end,
                onSecondary = function(s) if s.bjSecondary then s.bjSecondary(s) end end,
                onTertiary = function(s) if s.bjPin then s.bjPin(s) end end,
            })
            self.buttons[self.nb] = btn
        end
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (x or 0), -self.y)
        btn:SetSize(w or 120, 26)
        btn:SetLabel(text)
        btn:SetEnabledState(true)
        btn.bjAction, btn.bjPin, btn.bjSecondary, btn.bjTooltip = action, nil, nil, nil
        btn.bjRouteEntry, btn.bjMapFor = nil, nil
        btn.bjScrollY = self.y
        btn:Show()
        if advance ~= false then
            self.y = self.y + 30
        end
        return btn
    end
    --- Left-aligned text button (checklist / list row). `w` defaults to the full width; `advance` as in Button.
    function b:Row(text, action, indent, w, advance)
        local btn = self:Button(text, action, indent or 0, w or (self.width - 24 - (indent or 0)), advance)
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
    local function itemButton(self, x, y)
        self.ni = self.ni + 1
        local it = self.items[self.ni]
        if not it then
            it = Widgets.CreateItemButton(self.panel.child, { size = 28, context = "MAIN", scrollList = self.panel })
            self.items[self.ni] = it
        end
        it:ClearAllPoints()
        it:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", x, -y)
        it.bjScrollY = y
        return it
    end
    --- Item icon with a text block to its right (name, source lines …). `info` goes to ItemButton:SetItem.
    function b:ItemLine(id, info, text, indent)
        local y0 = self.y
        local it = itemButton(self, 6 + (indent or 0), y0)
        it:SetItem(id, info or {})
        self:Text(text, "GameFontHighlightSmall", (indent or 0) + 34)
        self.y = math.max(self.y, y0 + 34)
        return it
    end
    --- One line of item icons with explicit infos: entries = { {item=, info=} }; `label` text in front.
    function b:ItemRow(entries, label, labelW, x)
        local y0 = self.y
        local cx = 6 + (x or 0)
        if label then
            local fs = self:Text(label, "GameFontNormalSmall", x or 0)
            fs:SetWidth(labelW or 80)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", cx, -(y0 + 8))
            cx = cx + (labelW or 80)
        end
        local buttons = {}
        local startX, y = cx, y0
        for _, e in ipairs(entries) do
            if cx + 28 > self.width - 12 and cx > startX then
                cx, y = startX, y + 34 -- wrap instead of running past the panel edge
            end
            local it = itemButton(self, cx, y)
            it:SetItem(e.item, e.info or {})
            buttons[#buttons + 1] = it
            cx = cx + 36
        end
        self.y = y + 34
        return buttons
    end
    --- Small labels at fixed x offsets on one line (column headings above an ItemRow).
    function b:Labels(labels, x, step)
        local y0 = self.y
        for i, text in ipairs(labels) do
            local fs = self:Text(text, "GameFontDisableSmall", (x or 0) + (i - 1) * (step or 36))
            fs:SetWidth((step or 36) + 4)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", self.panel.child, "TOPLEFT", 6 + (x or 0) + (i - 1) * (step or 36), -y0)
        end
        self.y = y0 + 14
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
-- Route step explanation (tooltip of the checklist rows, reasons on the card)
-- ---------------------------------------------------------------------------

local MAP_BUTTON_W = 54

local function itemName(id)
    return ns.ItemCache:GetName(id) or ns.DataAPI:GetItemDisplayName(id) or ("#" .. tostring(id))
end

local function usageText(rec)
    local parts = {}
    for i, u in ipairs(rec.uses) do
        if i > 2 then
            parts[#parts + 1] = "…"
            break
        end
        parts[#parts + 1] = ns.Format.UsageLine(u)
    end
    local text = itemName(rec.item) .. " – " .. table.concat(parts, ", ")
    if rec.owned then
        text = text .. " " .. Theme.StatusMarkup("OWNED")
    end
    return text
end

--- Location of a route entry for a map pin, or nil.
local function routeLocation(entry)
    if not entry or entry.group or not (ns.Waypoints and ns.Waypoints.LocationForRouteStep) then
        return nil
    end
    return ns.Waypoints:LocationForRouteStep(entry)
end
View.RouteLocation = routeLocation

--- "Why this step" lines of a route entry (plain text, most specific first).
function View.RouteReasons(entry)
    local ex = ns.Routes:Explain(entry)
    local out = {}
    if ex.description then
        out[#out + 1] = Util.Loc(ex.description)
    end
    if ex.note then
        out[#out + 1] = Util.Loc(ex.note)
    end
    for i, rec in ipairs(ex.rewards or {}) do
        if i > 5 then
            break
        end
        out[#out + 1] = L["ROUTE_TIP_REWARD"]:format(usageText(rec))
    end
    if (ex.otherRewards or 0) > 0 and #(ex.rewards or {}) > 0 then
        out[#out + 1] = L["ROUTE_TIP_REWARD_OTHER"]:format(ex.otherRewards)
    end
    for i, rec in ipairs(ex.neededFor or {}) do
        if i > 5 then
            break
        end
        out[#out + 1] = L["ROUTE_TIP_NEEDED_FOR"]:format(usageText(rec))
    end
    for _, rec in ipairs(ex.items or {}) do
        out[#out + 1] = usageText(rec)
    end
    for _, key in ipairs(ex.unlocks or {}) do
        out[#out + 1] = L["ROUTE_TIP_UNLOCKS"]:format(ns.Format.InstanceName(key))
    end
    for _, key in ipairs(ex.followUps or {}) do
        out[#out + 1] = L["ROUTE_TIP_LEADS_TO"]:format(ns.Format.QuestName(key))
    end
    if ex.itemsLeft and ex.itemsLeft > 0 then
        out[#out + 1] = L["ROUTE_TIP_INSTANCE_ITEMS"]:format(ex.itemsLeft)
    end
    if ex.faction and ex.faction.howToFarm then
        out[#out + 1] = L["ROUTE_TIP_HOW_TO_FARM"]:format(Util.Loc(ex.faction.howToFarm))
    end
    if ex.route then
        local desc = ex.route.description and Util.Loc(ex.route.description)
        local name = Util.Loc(ex.route.name) or ""
        out[#out + 1] = L["ROUTE_TIP_PART_OF"]:format(desc and (name .. " – " .. desc) or name)
    end
    if #out == 0 then
        out[#out + 1] = L["ROUTE_TIP_ROUTE_ONLY"]:format(ns.Format.BuildFullName(ns.Builds:GetActive()))
    end
    return out, ex
end

local function coordsText(zone, x, y)
    if type(x) == "number" and type(y) == "number" then
        return L["ROUTE_TIP_COORDS"]:format(zone or "?", x * 100, y * 100)
    end
    return zone and L["ROUTE_TIP_NO_COORDS"]:format(zone) or L["ROUTE_TIP_NO_POSITION"]
end

--- Fill a GameTooltip-like object (AddLine) with the explanation of a route entry.
function View.FillRouteTooltip(tip, entry)
    local function add(text, color)
        tip:AddLine(color and Theme.Color(text, color) or text, 1, 1, 1, true)
    end
    add(ns.Planner.RouteStepText(entry), "TEXT")
    local reasons, ex = View.RouteReasons(entry)
    if not entry.group then
        add(L["ROUTE_TIP_WHY"], "HEADER")
    end
    for _, line in ipairs(reasons) do
        add(line)
    end
    local q = ex.quest
    if q then
        add(" ")
        add(L["ROUTE_TIP_QUEST"], "HEADER")
        local facts = {}
        if q.level and q.minLevel and q.minLevel < q.level then
            facts[#facts + 1] = L["ROUTE_TIP_LEVEL_RANGE"]:format(q.level, q.minLevel)
        elseif q.level or q.minLevel then
            facts[#facts + 1] = L["REQ_LEVEL"]:format(q.level or q.minLevel)
        end
        if q.groupSize then
            facts[#facts + 1] = ns.Format.GroupSize(q.groupSize)
        end
        if q.side == "ALLIANCE" or q.side == "HORDE" then
            facts[#facts + 1] = L["SIDE_" .. q.side]
        end
        if #facts > 0 then
            add((table.concat(facts, " · "):gsub("^%l", string.upper)))
        end
        if q.note then
            add(Util.Loc(q.note), "DIM")
        end
        for _, pre in ipairs(ex.prereqs or {}) do
            local mark = pre.done == true and (" " .. Theme.StatusMarkup("OWNED")) or ""
            add(L["ROUTE_TIP_REQUIRES"]:format(ns.Format.QuestName(pre.key)) .. mark)
        end
        add(ex.questIdKnown and L["ROUTE_TIP_DETECTED"] or L["ROUTE_TIP_NO_QUEST_ID"], "DIM")

        add(" ")
        add(L["ROUTE_TIP_START"], "HEADER")
        local giver = ex.giver
        local point = giver and giver.location or {}
        local zone = (point.zone and Util.Loc(point.zone)) or (q.zone and Util.Loc(q.zone))
        if giver then
            add(L["ROUTE_TIP_GIVER"]:format(Util.Loc(giver.name) or "?"))
            add(coordsText(zone, point.x, point.y))
        else
            add(L["ROUTE_TIP_NO_GIVER"], "DIM")
            if zone then
                add(L["ROUTE_TIP_ZONE"]:format(zone))
            end
        end
    elseif entry.type == "INSTANCE" then
        local inst = ns.DataAPI:GetInstance(entry.step.instance)
        local point = inst and inst.entrance
        if point and type(point.x) == "number" then
            add(L["ROUTE_TIP_ENTRANCE"]:format(coordsText(point.zone and Util.Loc(point.zone), point.x, point.y)))
        end
    end
    add(" ")
    add(entry.group and L["ROUTE_TIP_CLICK_GROUP"] or L["ROUTE_TIP_CLICK"], "EASY")
    if routeLocation(entry) then
        add(L["ROUTE_TIP_MAP"], "EASY")
    end
end

local function showRouteTooltip(owner, entry)
    local tip = _G.GameTooltip
    if not (tip and entry) then
        return
    end
    tip:SetOwner(owner, "ANCHOR_LEFT")
    View.FillRouteTooltip(tip, entry)
    tip:Show()
end
View.ShowRouteTooltip = showRouteTooltip

--- Route entry of the active build by key (for planner STEP steps).
local function routeEntry(key)
    for _, e in ipairs(ns.Routes:Expand(ns.Builds:GetActive())) do
        if e.key == key then
            return e
        end
    end
    return nil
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
        local entry = routeEntry(step.routeStepKey)
        if entry then
            local reasons = View.RouteReasons(entry)
            for i = 1, math.min(2, #reasons) do
                b:Text(reasons[i], "GameFontHighlightSmall", 6)
            end
        end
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
        local entry = s.routeStepKey and routeEntry(s.routeStepKey)
        if entry then
            btn.bjTooltip = function(owner) showRouteTooltip(owner, entry) end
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
        local entry = s and s.routeStepKey and routeEntry(s.routeStepKey)
        if entry then
            btn.bjTooltip = function(owner) showRouteTooltip(owner, entry) end
        end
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
            local function action()
                if e.group then
                    collapsed[e.key] = not collapsed[e.key]
                    View:Refresh()
                else
                    ns.Routes:Toggle(e)
                end
            end
            local indent = e.depth * 14
            local loc = routeLocation(e)
            local btn
            if loc then
                local rowW = b.width - 24 - indent - MAP_BUTTON_W - 4
                btn = b:Row(mark .. " " .. text, action, indent, rowW, false)
                local mapBtn = b:Button(L["BTN_MAP"], function() ns.Waypoints:Set(loc) end, indent + rowW + 4, MAP_BUTTON_W)
                mapBtn.bjTooltip = function(owner) showRouteTooltip(owner, e) end
                mapBtn.bjMapFor = e
                btn.bjSecondary = function() ns.Waypoints:Set(loc) end
            else
                btn = b:Row(mark .. " " .. text, action, indent)
            end
            btn.bjRouteEntry = e
            btn.bjTooltip = function(owner) showRouteTooltip(owner, e) end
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
        local hints = { { button = "PAD1", label = L["HINT_TICK"] } }
        if focus.bjSecondary then
            hints[#hints + 1] = { button = "PAD3", label = L["HINT_MAP_PIN"] }
        end
        hints[#hints + 1] = { button = "PAD4", label = L["HINT_PIN"] }
        return hints
    elseif focus and focus.bjMapFor then
        return { { button = "PAD1", label = L["HINT_MAP_PIN"] } }
    end
    return { { button = "PAD1", label = L["HINT_SELECT"] } }
end

ns.UI:RegisterView("JOURNEY", View)
ns.JourneyView = View
