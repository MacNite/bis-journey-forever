--[[
    BiS Journey – UI/Views/Tracker.lua
    Left: shopping list (reagents of missing crafted items: need / have incl. bank / missing, reagent source,
    "only pinned" toggle) and currencies (have / needed for missing vendor items, gold).
    Right: reputation (relevant factions: current → target standing, how to farm, repeatables) and the weekly
    checklist (raids "x/y bosses", weekly quests, manual tasks) with reset countdown.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §6
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Compat = ns.Compat
local Util = ns.Util

local View = {}
View.key = "TRACKER"
View.onlyPinned = false

function View.FormatCountdown(seconds)
    if not seconds then
        return "?"
    end
    local d = math.floor(seconds / 86400)
    local h = math.floor((seconds % 86400) / 3600)
    local m = math.floor((seconds % 3600) / 60)
    if d > 0 then
        return L["COUNTDOWN_DH"]:format(d, h)
    end
    return L["COUNTDOWN_HM"]:format(h, m)
end

function View:Create(parent)
    local w = parent:GetWidth() or 880
    local h = parent:GetHeight() or 480
    local half = math.floor((w - 24) / 2)
    self.left = Widgets.CreateScrollPanel(parent, half, h - 8)
    self.left:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -4)
    self.right = Widgets.CreateScrollPanel(parent, half, h - 8)
    self.right:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -4)
    local NewBuilder = ns.JourneyView.NewBuilder
    self.lb = NewBuilder(self.left, half)
    self.rb = NewBuilder(self.right, half)
end

local function itemName(id, fallback)
    return ns.ItemCache:GetName(id) or (fallback and Util.Loc(fallback)) or ns.DataAPI:GetItemDisplayName(id) or ("#" .. tostring(id))
end

function View:RenderLeft()
    local b = self.lb
    b:Reset()
    b:Header(L["TRACKER_SHOPPING"])
    b:Button((View.onlyPinned and L["TRACKER_ONLY_PINNED"] or L["TRACKER_ALL_GOALS"]), function()
        View.onlyPinned = not View.onlyPinned
        View:Refresh()
    end, 0, 220)
    local list = ns.Professions:GetShoppingList(View.onlyPinned)
    if #list == 0 then
        b:Text(L["TRACKER_NO_REAGENTS"], "GameFontDisableSmall", 6)
    else
        b:Text(L["TRACKER_COLUMNS"], "GameFontNormalSmall", 6, "DIM")
    end
    for _, e in ipairs(list) do
        local col = e.missing == 0 and "OWNED" or "WARN"
        local line = ("%s  %s"):format(Theme.Color(("%d / %d"):format(e.have, e.need), col), itemName(e.item, e.name))
        if e.missing > 0 then
            line = line .. Theme.Color(" (" .. L["TRACKER_MISSING"]:format(e.missing) .. ")", "WARN")
        end
        b:Text(line, "GameFontHighlightSmall", 6)
        if e.source then
            b:Text(ns.Format.SourceLine(e.source), "GameFontDisableSmall", 22)
        end
    end

    b:Header(L["TRACKER_CURRENCIES"])
    local keys = ns.Currency:GetRelevantKeys()
    if #keys == 0 then
        b:Text(L["TRACKER_NO_CURRENCIES"], "GameFontDisableSmall", 6)
    end
    for _, key in ipairs(keys) do
        local need = ns.Currency:GetNeeded(key)
        local have
        if key == "GOLD" then
            have = Compat.GetMoneyGold()
            have = have and math.floor(have)
        else
            have = ns.Currency:Get(key)
        end
        local col = (have and have >= need) and "OWNED" or "WARN"
        local text = L["TRACKER_HAVE_NEED"]:format(ns.Format.CurrencyName(key), have and tostring(have) or "?", tostring(need))
        b:Text(Theme.Color(text, col), "GameFontHighlightSmall", 6)
    end
    b:Finish()
end

local WEEKLY_MARK = { DONE = "[x]", PARTIAL = "[~]", ACTIVE = "[>]", OPEN = "[ ]", MANUAL = "[ ]" }

function View:RenderRight()
    local b = self.rb
    b:Reset()
    b:Header(L["TRACKER_REPUTATION"])
    local reps = ns.Reputation:GetRelevant()
    if #reps == 0 then
        b:Text(L["TRACKER_NO_REPUTATION"], "GameFontDisableSmall", 6)
    end
    for _, r in ipairs(reps) do
        local f = ns.DataAPI:GetFaction(r.faction)
        b:Text(ns.Format.FactionName(r.faction), "GameFontHighlight", 6)
        local cur = r.current
        local label = L["TRACKER_REP_TARGET"]:format(cur and ns.Format.StandingName(cur.standing) or "?", ns.Format.StandingName(r.target))
        local p = 0
        if cur then
            local span = (cur.max or 0) - (cur.min or 0)
            local within = span > 0 and ((cur.value or 0) - (cur.min or 0)) / span or 0
            p = math.min(1, (cur.standing - 1 + within) / math.max(1, r.targetIndex - 1))
        end
        b:Bar(r.met and 1 or p, label)
        if f and f.howToFarm then
            b:Text(Util.Loc(f.howToFarm), "GameFontDisableSmall", 12)
        end
        for _, rep in ipairs(f and f.repeatables or {}) do
            local text = Util.Loc(rep.text) or ""
            if rep.item then
                text = text .. " " .. Theme.Color(L["TRACKER_IN_BAGS"]:format(ns.Inventory:GetCount(rep.item)), "DIM")
            end
            b:Text(text, "GameFontHighlightSmall", 12)
        end
        b:Space(4)
    end

    b:Header(L["TRACKER_WEEKLY"])
    b:Text(L["TRACKER_RESET_IN"]:format(View.FormatCountdown(ns.Weekly:GetSecondsLeft())), "GameFontDisableSmall", 6)
    for _, e in ipairs(ns.Weekly:GetEntries()) do
        local mark = WEEKLY_MARK[e.status] or "[ ]"
        if e.status == "DONE" then
            mark = Theme.Color(mark, "OWNED")
        end
        local text = mark .. " " .. (e.name or e.key)
        if e.kind == "RAID" then
            text = text .. " " .. Theme.Color(L["TRACKER_BOSSES"]:format(e.killed or 0, e.total or 0), "DIM")
        elseif e.status == "ACTIVE" then
            text = text .. " " .. Theme.Color(L["TRACKER_ACTIVE"], "DIM")
        elseif e.status == "MANUAL" then
            text = text .. " " .. Theme.Color(L["ROUTE_MANUAL"], "DIM")
        end
        local btn = b:Row(text, function() ns.Weekly:Toggle(e.key) end)
        btn.bjWeekly = e.key
        btn.bjKey = "weekly:" .. e.key
    end
    b:Finish()
end

function View:Refresh()
    if not self.lb then
        return
    end
    self:RenderLeft()
    self:RenderRight()
end

function View:OnShow()
    if ns.Weekly then
        ns.Weekly:CheckReset()
    end
end

function View:GetDefaultFocus()
    return self.lb and self.lb.buttons[1]
end

function View:GetHints(focus)
    if focus and focus.bjWeekly then
        return { { button = "PAD1", label = L["HINT_TICK"] } }
    end
    return { { button = "PAD1", label = L["HINT_SELECT"] } }
end

ns.UI:RegisterView("TRACKER", View)
ns.TrackerView = View
