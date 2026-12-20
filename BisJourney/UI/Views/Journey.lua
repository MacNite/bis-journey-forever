--[[
    BiS Journey – UI/Views/Journey.lua
    Left: next-step card (title, level goal / pin priority, subtitle, item icons, actions), the next two planner
    steps ("show more" for the rest), pinned goals (reorder / remove under "Manage pins") and folded sections
    (easy wins, preparation, other selected builds); empty sections are omitted. The active build's
    weighted percentage and BiS count are in the window header.
    Right: Gear goals (next upgrade per slot of the active build and phase, from Progress:GetSlotState; Undo for
    a manual ownership change) and – when the build has one – the Route checklist (default): authored order,
    collapsible groups with required steps done/total, "Hide done" / "Show all", manual override marker with an
    Auto button, reward icon, map pin for rows with valid coordinates, a link from the Tier 0.5 group to the
    Sets tab. Every row has a tooltip (mouse-over / controller focus) explaining why the step matters.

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

View.NewBuilder = Widgets.NewBuilder -- pooled builder (UI/Widgets/Builder.lua), shared by other views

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
    if not entry.group and View.IsOverridden(entry.key) then
        add(" ")
        add(L["ROUTE_TIP_OVERRIDE"], "WARN")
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
-- View state (session only)
-- ---------------------------------------------------------------------------

local state = {
    showMore = false, -- up next: all planner steps instead of the next two
    managePins = false, -- pinned goals: reorder / remove buttons
    open = {}, -- folded sections: EASY, PREP, OTHER
    rightMode = nil, -- nil = automatic (route if the build has one, else gear goals) | ROUTE | GOALS
    hideDone = false, -- route: hide completed steps
    revealKey = nil, -- route step kept visible after "show in route"
    undo = nil, -- { item, prev, build } last manual ownership change from a gear goal
}
View.state = state

local UP_NEXT_SHOWN = 2
local SIDE_W = 60
local TIER05_ROUTE = "TIER_05_QUESTLINE"

local function sideButton(b, text, fn, x, w)
    return b:Button(text, fn, x, w or SIDE_W, false)
end

local function sectionRow(b, id, title, count)
    local open = state.open[id] == true
    local text = (open and "- " or "+ ") .. title .. (count and Theme.Color(" (" .. count .. ")", "DIM") or "")
    local row = b:ListRow({ title = text, titleFont = "GameFontNormal", key = "section:" .. id, action = function()
        state.open[id] = not open
        View:Refresh()
    end })
    row.bjExpand = true
    return open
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
    self.lb = Widgets.NewBuilder(self.left, leftW)
    self.rb = Widgets.NewBuilder(self.right, rightW)
end

-- ---------------------------------------------------------------------------
-- Left: next step, up next, pins, folded extras
-- ---------------------------------------------------------------------------

function View:RenderCard(b, step)
    b:Header(L["JOURNEY_NEXT"])
    if not step then
        b:Text(L["NEXT_STEP_NONE"], "GameFontDisable", 6)
        return
    end
    local title = step.title
    if step.pinned then
        title = Theme.Color(L["JOURNEY_PIN_TAG"], "FOCUS") .. "  " .. title
    end
    b:Text(title, "GameFontNormalLarge", 6)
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
    local function action(text, fn, key)
        local btn = b:Button(text, fn, x, 130, false)
        btn.bjKey = "card:" .. key
        x = x + 136
        return btn
    end
    if step.waypoint and ns.Waypoints then
        action(L["BTN_WAYPOINT"], function() setWaypoint(step) end, "map")
    end
    local pin = pinFor(step)
    if pin then
        local pinned = ns.Planner:IsPinned(pin)
        action(pinned and L["BTN_UNPIN"] or L["BTN_PIN"], function() ns.Planner:TogglePin(pin) end, "pin")
    end
    if step.kind ~= "STEP" and step.kind ~= "LEVEL" then
        action(L["BTN_LOOT_BROWSER"], function() showInLoot(step) end, "loot")
    end
    if step.kind == "STEP" and step.routeStepKey then
        action(L["BTN_SHOW_IN_ROUTE"], function() View:ShowRouteStep(step.routeStepKey) end, "route")
        action(L["BTN_MARK_DONE"], function() ns.Routes:SetManual(step.routeStepKey, true) end, "done")
    end
    b:Advance(0)
end

local function stepRow(b, s, key, width, advance)
    local title = s.title
    if s.pinned then
        title = Theme.Color(L["JOURNEY_PIN_TAG"], "FOCUS") .. "  " .. title
    end
    if s.done then
        title = Theme.Color(title, "OWNED") .. " " .. Theme.StatusMarkup("OWNED")
    end
    local row = b:ListRow({ title = title, sub = s.subtitle, key = key, width = width, advance = advance,
        action = function() View:FocusStep(s) end })
    local pin = pinFor(s)
    if pin then
        row.bjPin = function() ns.Planner:TogglePin(pin) end
    end
    local entry = s.routeStepKey and routeEntry(s.routeStepKey)
    if entry then
        row.bjTooltip = function(owner) showRouteTooltip(owner, entry) end
    end
    return row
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

    if #steps > 1 then
        b:Header(L["JOURNEY_UP_NEXT"])
        local last = state.showMore and #steps or math.min(#steps, 1 + UP_NEXT_SHOWN)
        for i = 2, last do
            stepRow(b, steps[i], "next:" .. tostring(steps[i].key))
        end
        local hidden = #steps - 1 - UP_NEXT_SHOWN
        if hidden > 0 then
            local row = b:Row(Theme.Color(state.showMore and L["JOURNEY_SHOW_LESS"] or L["JOURNEY_SHOW_MORE"]:format(hidden), "DIM"),
                function()
                    state.showMore = not state.showMore
                    View:Refresh()
                end)
            row.bjKey = "next:more"
            row.bjExpand = true
        end
    end

    local pinned = ns.Planner:GetPinned()
    if #pinned > 0 then
        b:Header(L["JOURNEY_PINNED"] .. Theme.Color(" (" .. #pinned .. ")", "DIM"))
        for i, pin in ipairs(pinned) do
            local s = ns.Planner:StepForPin(pin) or { title = ns.Planner.PinKey(pin), key = ns.Planner.PinKey(pin), pin = pin }
            s.pinned = nil -- every row here is a pin; the tag would repeat
            local key = "pin:" .. ns.Planner.PinKey(pin)
            if state.managePins then
                local rowW = b.width - 24 - 3 * (SIDE_W + 4)
                local row = stepRow(b, s, key, rowW, false)
                local x = rowW + 4
                sideButton(b, L["BTN_UP"], function() ns.Planner:MovePin(i, -1) end, x).bjKey = key .. ":up"
                sideButton(b, L["BTN_DOWN"], function() ns.Planner:MovePin(i, 1) end, x + SIDE_W + 4).bjKey = key .. ":down"
                sideButton(b, L["BTN_REMOVE"], function() ns.Planner:TogglePin(pin) end, x + 2 * (SIDE_W + 4)).bjKey = key .. ":remove"
                b:Advance(row.bjHeight)
            else
                stepRow(b, s, key)
            end
        end
        local row = b:Row(Theme.Color(state.managePins and L["JOURNEY_MANAGE_DONE"] or L["JOURNEY_MANAGE_PINS"], "DIM"), function()
            state.managePins = not state.managePins
            View:Refresh()
        end)
        row.bjKey = "pins:manage"
    end

    b:Space(4)
    local wins = ns.Planner:GetEasyWins(5)
    if #wins > 0 and sectionRow(b, "EASY", L["JOURNEY_EASY"], #wins) then
        local ids = {}
        for _, c in ipairs(wins) do
            ids[#ids + 1] = c.item
        end
        b:Items(ids, 6)
    end

    local r = ns.Builds:Resolve(active)
    local nPrep = r and ((r.enchants and #r.enchants or 0) + (r.consumables and #r.consumables or 0)) or 0
    if nPrep > 0 and sectionRow(b, "PREP", L["JOURNEY_PREP"], nPrep) then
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

    -- the active build's progress is in the window header; this section lists the other selected builds
    local others = {}
    for _, key in ipairs(ns.Builds:GetSelected()) do
        if key ~= active then
            others[#others + 1] = key
        end
    end
    if #others > 0 and sectionRow(b, "OTHER", L["JOURNEY_OTHER_BUILDS"], #others) then
        local phase = ns.Builds:GetPhase()
        for _, key in ipairs(others) do
            local p = ns.Progress:GetBuildProgress(key, phase)
            b:Text(ns.Format.BuildFullName(key), "GameFontHighlightSmall", 6)
            b:Bar(p.percent, ("%d%% · BiS %d/%d"):format(math.floor(p.percent * 100 + 0.5), p.bisOwned, p.bisTotal))
        end
    end
    b:Finish()
end

-- ---------------------------------------------------------------------------
-- Right: gear goals / route
-- ---------------------------------------------------------------------------

function View:RightMode(hasRoute)
    if not hasRoute then
        return "GOALS"
    end
    return state.rightMode or "ROUTE"
end

local function itemLabel(id)
    local name = itemName(id)
    local _, _, _, hex = ns.Compat.GetItemQualityColor(ns.ItemCache:GetQuality(id))
    return hex and ("|c" .. hex .. name .. "|r") or name
end

function View:RenderGoals(b, active, noRoute)
    b:Header(L["JOURNEY_GOALS"])
    if noRoute then
        b:Text(L["JOURNEY_GOALS_NO_ROUTE"], "GameFontDisableSmall", 0)
    end
    local undo = state.undo
    if undo and undo.build == active then
        local now = ns.Inventory:IsObtained(undo.item)
        b:Text(L[now and "JOURNEY_UNDO_OBTAINED" or "JOURNEY_UNDO_MISSING"]:format(itemLabel(undo.item)), "GameFontHighlightSmall", 0)
        local btn = b:Button(L["BTN_UNDO"], function()
            state.undo = nil
            ns.Inventory:SetManual(undo.item, undo.prev)
            View:Refresh()
        end, 0, 120)
        btn.bjKey = "goals:undo"
    end
    local phase = ns.Builds:GetPhase()
    local anyList, shown = false, 0
    local onToggled = function(id, prev)
        state.undo = { item = id, prev = prev, build = active }
    end
    for _, slot in ipairs(ns.Compat.SLOT_ORDER) do
        local s = ns.Progress:GetSlotState(active, phase, slot)
        if not s.empty then
            anyList = true
        end
        local e = s.nextUpgrade
        if e and not s.done and not s.covered then
            local data = ns.DataAPI:GetItem(e.item)
            local text = ns.Format.SlotName(slot) .. ": " .. itemLabel(e.item) .. "  " .. Theme.RankLabel(e.rank) .. "\n" ..
                Theme.Color(ns.AlternativesView.SourceSummary(e.item), "DIM")
            local it = b:ItemLine(e.item, { rank = e.rank, status = e.status, verified = data and data.verified,
                effort = ns.Effort:ForItem(e.item).tier, onToggled = onToggled }, text, 0)
            it.bjKey = "goal:" .. slot
            it.bjGoal = slot
            shown = shown + 1
        end
    end
    if not anyList then
        b:Text(L["JOURNEY_GOALS_NO_PHASE"], "GameFontDisable", 6)
    elseif shown == 0 then
        b:Text(L["JOURNEY_GOALS_DONE"], "GameFontHighlight", 6, "OWNED")
    end
end

--- Supporting line of a route row: reward, first unmet prerequisite or where it starts, state notes.
function View.RouteSub(e, status, info)
    local parts, reward = {}, nil
    if e.type == "QUEST" then
        local ex = ns.Routes:Explain(e)
        local rec = ex.rewards and ex.rewards[1]
        if rec then
            reward = rec
            local u = rec.uses and rec.uses[1]
            local slot = u and u.slot and (" (" .. ns.Format.SlotName(u.slot) .. ")") or ""
            parts[#parts + 1] = L["ROUTE_SUB_REWARD"]:format(itemName(rec.item) .. slot)
        end
        local missing
        for _, pre in ipairs(ex.prereqs or {}) do
            if pre.done ~= true then
                missing = pre
                break
            end
        end
        if missing then
            parts[#parts + 1] = L["ROUTE_SUB_REQUIRES"]:format(ns.Format.QuestName(missing.key))
        elseif ex.giver then
            local point = ex.giver.location or {}
            local zone = (point.zone and Util.Loc(point.zone)) or (ex.quest and ex.quest.zone and Util.Loc(ex.quest.zone))
            parts[#parts + 1] = L["ROUTE_SUB_START"]:format(Util.Loc(ex.giver.name) or "?") .. (zone and (" – " .. zone) or "")
        elseif ex.quest and ex.quest.zone then
            parts[#parts + 1] = Util.Loc(ex.quest.zone)
        end
    elseif e.step.note and not e.group then
        parts[#parts + 1] = Util.Loc(e.step.note)
    end
    if info and info.itemsLeft and info.itemsLeft > 0 then
        parts[#parts + 1] = L["ROUTE_ITEMS_LEFT"]:format(info.itemsLeft)
    end
    if status == "MANUAL" then
        parts[#parts + 1] = L["ROUTE_MANUAL"]
    end
    if e.optional then
        parts[#parts + 1] = L["ROUTE_OPTIONAL"]
    end
    return table.concat(parts, " · "), reward
end

local function overridden(key)
    local c = ns.char
    return c and c.routeDone and c.routeDone[key] ~= nil
end
View.IsOverridden = overridden

function View:RenderRoute(b, active, steps)
    b:Header(L["JOURNEY_ROUTE"])
    local done, total, pct = ns.Routes:GetProgress(active)
    b:Bar(pct, L["ROUTE_PROGRESS"]:format(done, total, math.floor(pct * 100 + 0.5)))
    local filter = b:Button(state.hideDone and L["ROUTE_SHOW_ALL"] or L["ROUTE_HIDE_DONE"], function()
        state.hideDone = not state.hideDone
        state.revealKey = nil
        View:Refresh()
    end, 0, 150)
    filter.bjKey = "route:filter"

    local byKey, st = {}, {}
    for _, e in ipairs(steps) do
        byKey[e.key] = e
        local status, info = ns.Routes:GetStatus(e)
        st[e.key] = { status = status, info = info }
    end
    local function leafVisible(e)
        return not state.hideDone or st[e.key].status ~= "DONE" or e.key == state.revealKey
    end
    local function groupVisible(g)
        for _, c in ipairs(ns.Routes:ChildrenOf(g)) do
            if not c.group and leafVisible(c) then
                return true
            end
        end
        return false
    end
    local function underCollapsed(e)
        local gk = e.groupKey
        while gk do
            if collapsed[gk] then
                return true
            end
            gk = byKey[gk] and byKey[gk].groupKey
        end
        return false
    end

    local shown = 0
    for _, e in ipairs(steps) do
        local visible = (e.group and groupVisible(e)) or (not e.group and leafVisible(e))
        if visible and not underCollapsed(e) then
            shown = shown + 1
            self:RenderRouteRow(b, e, st[e.key])
        end
    end
    if shown == 0 then
        b:Text(L["ROUTE_ALL_DONE_HIDDEN"], "GameFontHighlightSmall", 6, "OWNED")
    end
end

local function statusMark(status)
    if status == "DONE" then
        return Theme.Color("[x]", "OWNED")
    elseif status == "MANUAL" then
        return Theme.Color("[?]", "DIM")
    end
    return "[ ]"
end

function View:RenderRouteRow(b, e, s)
    local indent = e.depth * 14
    local key = "route:" .. e.key
    if e.group then
        local req, reqDone = 0, 0
        for _, c in ipairs(ns.Routes:ChildrenOf(e)) do
            if not c.group and not c.optional then
                req = req + 1
                if ns.Routes:GetStatus(c) == "DONE" then
                    reqDone = reqDone + 1
                end
            end
        end
        local title = (collapsed[e.key] and "+ " or "- ") .. statusMark(s.status) .. " " .. ns.Planner.RouteStepText(e)
        local sub = L["ROUTE_GROUP_PROGRESS"]:format(reqDone, req)
        local isT05 = e.step.route == TIER05_ROUTE and ns.SetsView ~= nil
        local rowW = b.width - 24 - indent - (isT05 and (SIDE_W + 4) or 0)
        local row = b:ListRow({ title = title, sub = sub, indent = indent, width = rowW, key = key, advance = false,
            action = function()
                collapsed[e.key] = not collapsed[e.key]
                View:Refresh()
            end })
        row.bjRouteEntry = e
        row.bjExpand = true
        row.bjTooltip = function(owner) showRouteTooltip(owner, e) end
        if isT05 then
            local btn = sideButton(b, L["BTN_OPEN_SETS"], function() View:OpenSets() end, indent + rowW + 4)
            btn.bjKey = key .. ":sets"
            btn.bjTooltip = function(owner)
                local tip = _G.GameTooltip
                tip:SetOwner(owner, "ANCHOR_LEFT")
                tip:AddLine(L["TIP_OPEN_SETS"], 1, 1, 1, true)
                tip:Show()
            end
        end
        b:Advance(row.bjHeight)
        return row
    end

    local text = statusMark(s.status) .. " " .. ns.Planner.RouteStepText(e)
    local sub, reward = View.RouteSub(e, s.status, s.info)
    local isOverride = overridden(e.key)
    if isOverride then
        sub = (sub ~= "" and (sub .. " · ") or "") .. Theme.Color(L["ROUTE_OVERRIDE"], "WARN")
    end
    local loc = routeLocation(e)
    local sideW = (reward and reward.item and 36 or 0) + (isOverride and (SIDE_W + 4) or 0) + (loc and (MAP_BUTTON_W + 4) or 0)
    local rowW = b.width - 24 - indent - sideW
    local row = b:ListRow({ title = text, sub = sub, indent = indent, width = rowW, key = key, advance = false,
        action = function() ns.Routes:Toggle(e) end })
    row.bjRouteEntry = e
    row.bjTooltip = function(owner) showRouteTooltip(owner, e) end
    row.bjPin = function() ns.Planner:TogglePin({ type = "STEP", key = e.key }) end
    local x = indent + rowW + 4
    if reward and reward.item then
        local data = ns.DataAPI:GetItem(reward.item)
        local it = b:ItemAt(reward.item, { status = reward.owned and "OWNED" or nil, verified = data and data.verified }, x)
        it.bjKey = key .. ":reward"
        x = x + 36
    end
    if isOverride then
        local auto = sideButton(b, L["BTN_AUTO"], function() ns.Routes:SetManual(e.key, nil) end, x)
        auto.bjKey = key .. ":auto"
        auto.bjTooltip = function(owner)
            local tip = _G.GameTooltip
            tip:SetOwner(owner, "ANCHOR_LEFT")
            tip:AddLine(L["TIP_ROUTE_AUTO"], 1, 1, 1, true)
            tip:Show()
        end
        x = x + SIDE_W + 4
    end
    if loc then
        local mapBtn = sideButton(b, L["BTN_MAP"], function() ns.Waypoints:Set(loc) end, x, MAP_BUTTON_W)
        mapBtn.bjKey = key .. ":map"
        mapBtn.bjTooltip = function(owner) showRouteTooltip(owner, e) end
        mapBtn.bjMapFor = e
        row.bjSecondary = function() ns.Waypoints:Set(loc) end
    end
    b:Advance(row.bjHeight)
    return row
end

function View:RenderRight()
    local b = self.rb
    b:Reset()
    local active = ns.Builds:GetActive()
    if not active then
        b:Text(L["PAPERDOLL_NO_BUILD"], "GameFontDisable")
        b:Finish()
        return
    end
    local steps = ns.Routes:Expand(active)
    local mode = self:RightMode(#steps > 0)
    if #steps > 0 then
        local half = math.floor((b.width - 30) / 2)
        for i, m in ipairs({ "ROUTE", "GOALS" }) do
            local label = L[m == "ROUTE" and "JOURNEY_ROUTE" or "JOURNEY_GOALS"]
            local btn = b:Button(m == mode and Theme.Color(label, "HEADER") or Theme.Color(label, "DIM"), function()
                state.rightMode = m
                View:Refresh()
            end, (i - 1) * (half + 4), half, false)
            btn.bjKey = "mode:" .. m
            btn.bjMode = m
        end
        b:Advance(0)
    end
    if mode == "ROUTE" then
        self:RenderRoute(b, active, steps)
    else
        self:RenderGoals(b, active, #steps == 0)
    end
    b:Finish()
end

-- ---------------------------------------------------------------------------
-- Navigation
-- ---------------------------------------------------------------------------

--- Select the route, reveal a step (expand its groups, keep it visible under "hide done"), scroll to it and
--- focus it – without ticking it.
function View:ShowRouteStep(key)
    local entry = routeEntry(key)
    if not entry then
        return false
    end
    state.rightMode = "ROUTE"
    state.revealKey = key
    local byKey = {}
    for _, e in ipairs(ns.Routes:Expand(ns.Builds:GetActive())) do
        byKey[e.key] = e
    end
    local gk = entry.groupKey
    while gk do
        collapsed[gk] = nil
        gk = byKey[gk] and byKey[gk].groupKey
    end
    if ns.UI:GetFrame() and ns.UI:GetFrame().currentTab ~= "JOURNEY" then
        ns.UI:Show("JOURNEY")
    end
    self:Refresh()
    local w = self.rb and self.rb:FindKey("route:" .. key)
    if self.rb then
        self.rb:Reveal(w)
    end
    return w ~= nil
end

--- Open the Sets tab at the current Tier 0.5 stage for the active build's class and the character's faction.
function View:OpenSets()
    local build = ns.DataAPI:GetBuild(ns.Builds:GetActive() or "")
    if ns.SetsView then
        ns.SetsView:ShowCurrent(build and build.class, ns.Compat.GetPlayerSide())
    end
end

--- Primary action of an up-next / pinned row.
function View:FocusStep(step)
    if step.kind == "ITEM" and step.items and step.items[1] then
        ns.UI:OpenDetail(step.items[1])
    elseif step.kind == "STEP" and step.routeStepKey then
        self:ShowRouteStep(step.routeStepKey)
    elseif step.kind == "LEVEL" or not step.kind then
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
    local best, bestY
    for _, w in ipairs(self.lb and self.lb:Widgets() or {}) do
        if ns.FocusManager:IsFocusable(w) and (not bestY or (w.bjScrollY or 0) < bestY) then
            best, bestY = w, w.bjScrollY or 0
        end
    end
    return best
end

function View:GetHints(focus)
    if focus and focus.itemId then
        return {
            { button = "PAD1", label = L["HINT_DETAIL"] },
            { button = "PAD3", label = L["HINT_OBTAINED"] },
            { button = "PAD4", label = L["HINT_PIN"] },
        }
    end
    local hints = {}
    if focus and focus.bjExpand then
        hints[1] = { button = "PAD1", label = L["HINT_EXPAND"] }
    elseif focus and focus.bjRouteEntry then
        hints[1] = { button = "PAD1", label = L["HINT_TICK"] }
    elseif focus and focus.bjMapFor then
        hints[1] = { button = "PAD1", label = L["HINT_MAP_PIN"] }
    elseif focus and focus.bjAction then
        hints[1] = { button = "PAD1", label = L["HINT_SELECT"] }
    end
    if focus and focus.bjSecondary then
        hints[#hints + 1] = { button = "PAD3", label = L["HINT_MAP_PIN"] }
    end
    if focus and focus.bjPin then
        hints[#hints + 1] = { button = "PAD4", label = L["HINT_PIN"] }
    end
    return hints
end

ns.UI:RegisterView("JOURNEY", View)
ns.JourneyView = View
