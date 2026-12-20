--[[
    BiS Journey – UI/Views/Sets.lua
    Dungeon sets tab. Top: class selector (defaults to the character's class) and faction toggle.
    Left: Tier 0 (Dungeon Set 1) pieces with where they drop, Tier 0.5 (Dungeon Set 2) pieces – one icon per
    role variant (choose one at each turn-in) – and both sets' bonuses; ownership from the inventory scan.
    Right: the Tier 0.5 questline in four stages: Tier 0 pieces handed in, rewards, every quest step for the
    faction ([x] done / > next / [ ] open / [?] cannot be detected), map pins for quest givers with coordinates.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §3.5 · Logic: Logic/Sets.lua
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Compat = ns.Compat
local Util = ns.Util

local View = {}
View.key = "SETS"
View.classKey = nil -- nil = the character's class
View.side = nil -- nil = the character's faction

local TOP = 36
local LABEL_W = 84
local MAP_W = 54

function View:CurrentClass()
    return View.classKey or (ns.char and ns.char.class) or Compat.GetPlayerClass() or "WARRIOR"
end

function View:CurrentSide()
    return View.side or Compat.GetPlayerSide() or "ALLIANCE"
end

local function classValues()
    local list = {}
    for _, key in ipairs(ns.DataAPI:GetClassOrder()) do
        if ns.DataAPI:GetClassSet(key, "T0") or ns.DataAPI:GetClassSet(key, "T05") then
            local c = ns.DataAPI:GetClass(key)
            list[#list + 1] = { value = key, text = Theme.Color(c and Util.Loc(c.name) or key, Theme.ClassColor(key)) }
        end
    end
    return list
end

function View:Create(parent)
    local w = parent:GetWidth() or 880
    local h = parent:GetHeight() or 480
    self.classSel = Widgets.CreateSelector(parent, {
        width = 200, context = "MAIN", order = -50,
        values = classValues,
        get = function() return View:CurrentClass() end,
        set = function(v)
            View.classKey = v
            View:Refresh()
        end,
        tooltip = L["TIP_SETS_CLASS"],
    })
    self.classSel:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -2)
    self.sideBtn = Theme.CreateButton(parent, "", 150, 28)
    self.sideBtn:SetPoint("LEFT", self.classSel, "RIGHT", 10, 0)
    self.sideBtn:SetScript("OnClick", function() View:ToggleSide() end)
    ns.FocusManager:Register(self.sideBtn, { context = "MAIN", order = -49, onActivate = function() View:ToggleSide() end })
    self.summary = Theme.FontString(parent, "GameFontHighlightSmall")
    self.summary:SetPoint("LEFT", self.sideBtn, "RIGHT", 12, 0)
    self.summary:SetPoint("RIGHT", parent, "RIGHT", -8, 0)
    self.summary:SetJustifyH("LEFT")

    local half = math.floor((w - 24) / 2)
    self.left = Widgets.CreateScrollPanel(parent, half, h - TOP - 6)
    self.left:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -TOP)
    self.right = Widgets.CreateScrollPanel(parent, half, h - TOP - 6)
    self.right:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -TOP)
    self.lb = ns.JourneyView.NewBuilder(self.left, half)
    self.rb = ns.JourneyView.NewBuilder(self.right, half)
end

function View:ToggleSide()
    View.side = self:CurrentSide() == "ALLIANCE" and "HORDE" or "ALLIANCE"
    self:Refresh()
end

local function itemName(id)
    local name = ns.ItemCache:GetName(id) or ns.DataAPI:GetItemDisplayName(id) or ("#" .. tostring(id))
    local _, _, _, hex = Compat.GetItemQualityColor(ns.ItemCache:GetQuality(id))
    return hex and ("|c" .. hex .. name .. "|r") or name
end

local function itemInfo(id, status)
    local data = ns.DataAPI:GetItem(id)
    return { status = status, verified = data and data.verified }
end

--- First source of a piece for the current faction (Tier 0: the drop location).
local function sourceText(id, side)
    local sources = ns.AlternativesView and ns.AlternativesView.Sources(id) or {}
    for _, s in ipairs(sources) do
        if not s.src.side or s.src.side == "BOTH" or s.src.side == side then
            return ns.Format.SourceLine(s.src)
        end
    end
    return L["DETAIL_NO_SOURCES"]
end

local function renderBonuses(b, set)
    for _, bonus in ipairs(set.bonuses or {}) do
        b:Text(L["SETS_BONUS"]:format(bonus.count, Util.Loc(bonus.text) or ""), "GameFontHighlightSmall", 10, "EASY")
    end
end

local function setHeader(b, set, tierLabel)
    local owned, total = ns.Sets:GetSetProgress(set)
    b:Header(("%s · %s  %s"):format(tierLabel, Util.Loc(set.name) or set.key,
        Theme.Color(("%d/%d"):format(owned, total), owned == total and "OWNED" or "DIM")))
    return owned, total
end

function View:RenderLeft(t0, t05, side)
    local b = self.lb
    b:Reset()
    if t0 then
        setHeader(b, t0, L["SETS_T0"])
        b:Text(L["SETS_T0_INTRO"], "GameFontDisableSmall", 0)
        for _, piece in ipairs(t0.pieces or {}) do
            local state = ns.Sets:GetPieceState(t0, piece.slot)
            local id = piece.items[1]
            local text = ns.Format.SlotName(piece.slot) .. ": " .. itemName(id) .. "\n" .. Theme.Color(sourceText(id, side), "DIM")
            local it = b:ItemLine(id, itemInfo(id, state.status), text, 0)
            it.bjSetItem = true
        end
        b:Space(2)
        renderBonuses(b, t0)
    end
    if t05 then
        b:Space(6)
        setHeader(b, t05, L["SETS_T05"])
        b:Text(t05.variants and L["SETS_T05_VARIANTS"] or L["SETS_T05_INTRO"], "GameFontDisableSmall", 0)
        if t05.variants then
            local preferred = ns.Sets:GetPreferredVariant(t05)
            if preferred then
                b:Text(L["SETS_PREFERRED"]:format(L["SET_ROLE_" .. t05.variants[preferred]]), "GameFontDisableSmall", 0, "FOCUS")
            end
            local labels = {}
            for i, role in ipairs(t05.variants) do
                labels[i] = i == preferred and Theme.Color(L["SET_ROLE_" .. role], "FOCUS") or L["SET_ROLE_" .. role]
            end
            b:Labels(labels, LABEL_W, 36)
            for _, piece in ipairs(t05.pieces or {}) do
                local state = ns.Sets:GetPieceState(t05, piece.slot)
                local entries = {}
                for i, e in ipairs(state.items) do
                    local info = itemInfo(e.item, e.status)
                    info.isNext = i == preferred or nil
                    entries[#entries + 1] = { item = e.item, info = info }
                end
                for _, it in ipairs(b:ItemRow(entries, ns.Format.SlotName(piece.slot), LABEL_W, 0)) do
                    it.bjSetItem = true
                end
            end
        else
            for _, piece in ipairs(t05.pieces or {}) do
                local state = ns.Sets:GetPieceState(t05, piece.slot)
                local id = piece.items[1]
                local it = b:ItemLine(id, itemInfo(id, state.status), ns.Format.SlotName(piece.slot) .. ": " .. itemName(id), 0)
                it.bjSetItem = true
            end
        end
        b:Space(2)
        renderBonuses(b, t05)
    end
    if not t0 and not t05 then
        b:Text(L["SETS_NONE"], "GameFontDisable", 6)
    end
    b:Finish()
end

local function questLine(key)
    local q = ns.DataAPI:GetQuest(key)
    return q and Util.Loc(q.name) or key
end

local function showQuestTooltip(owner, step)
    local tip = _G.GameTooltip
    if not tip then
        return
    end
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    for i, key in ipairs(step.quests) do
        local q = ns.DataAPI:GetQuest(key)
        if q then
            if i > 1 then
                tip:AddLine(" ")
            end
            tip:AddLine(Util.Loc(q.name), 1, 0.82, 0)
            if q.giver then
                local zone = q.zone and Util.Loc(q.zone)
                tip:AddLine(L["SETS_TIP_GIVER"]:format(ns.Format.NpcName(q.giver) .. (zone and (" (" .. zone .. ")") or "")), 1, 1, 1, true)
            elseif q.zone then
                tip:AddLine(Util.Loc(q.zone), 1, 1, 1, true)
            end
            if q.note then
                tip:AddLine(Util.Loc(q.note), 0.8, 0.8, 0.8, true)
            end
        end
    end
    if step.anyOf then
        tip:AddLine(L["SETS_TIP_ANY_OF"], 0.6, 0.6, 0.6, true)
    end
    local detectable = #step.quests > 0 and #ns.DataAPI:GetQuestIds(step.quests[1]) > 0
    tip:AddLine(detectable and L["ROUTE_TIP_DETECTED"] or L["ROUTE_TIP_NO_QUEST_ID"], 0.6, 0.6, 0.6, true)
    tip:Show()
end

local function stepMark(step, isNext)
    if step.done then
        return Theme.Color("[x]", "OWNED")
    elseif isNext then
        return Theme.Color(" > ", "FOCUS")
    elseif step.done == nil then
        return Theme.Color("[?]", "DIM")
    end
    return "[ ]"
end

local function stepText(step)
    if step.turnIn then
        if #step.quests == 0 then
            return L["SETS_TURN_IN_UNKNOWN"]
        end
        return L["SETS_TURN_IN"]:format(questLine(step.quests[1]))
    end
    local names = {}
    for _, key in ipairs(step.quests) do
        names[#names + 1] = questLine(key)
    end
    if step.anyOf then
        -- the four summon variants share one name: list the distinguishing note
        local first = ns.DataAPI:GetQuest(step.quests[1])
        local same = true
        for _, key in ipairs(step.quests) do
            local q = ns.DataAPI:GetQuest(key)
            if not q or Util.Loc(q.name) ~= Util.Loc(first and first.name) then
                same = false
            end
        end
        if same then
            return L["SETS_ONE_OF"]:format(names[1], #names)
        end
        return L["SETS_ONE_OF_LIST"]:format(table.concat(names, " / "))
    end
    return table.concat(names, " / ")
end

function View:RenderRight(classKey, side)
    local b = self.rb
    b:Reset()
    local chain = ns.Sets:GetChain(classKey, side)
    b:Header(L["SETS_CHAIN"])
    if not chain.t05 or #chain.stages == 0 then
        b:Text(L["SETS_NO_CHAIN"], "GameFontDisable", 6)
        b:Finish()
        return chain
    end
    b:Text(L["SETS_CHAIN_INTRO"], "GameFontDisableSmall", 0)
    for i, stage in ipairs(chain.stages) do
        local mark = stage.done and Theme.Color("  [x]", "OWNED") or ""
        if chain.next and chain.next.stage == i then
            mark = Theme.Color("  " .. L["SETS_CURRENT"], "FOCUS")
        end
        b:Header(L["SETS_STAGE"]:format(i, #chain.stages, Util.Loc(stage.name) or stage.key) .. mark)
        if stage.note then
            b:Text(Util.Loc(stage.note), "GameFontDisableSmall", 4)
        end
        local base = {}
        for _, p in ipairs(stage.base) do
            if p.item then
                base[#base + 1] = { item = p.item, info = itemInfo(p.item, p.status) }
            end
        end
        if #base > 0 then
            for _, it in ipairs(b:ItemRow(base, L["SETS_HAND_IN"], LABEL_W, 4)) do
                it.bjSetItem = true
            end
        end
        -- rewards: the version for the build's role when known, else every version
        local rewards = {}
        for _, r in ipairs(stage.reward) do
            for col, e in ipairs(r.items) do
                if not chain.preferred or col == chain.preferred then
                    rewards[#rewards + 1] = { item = e.item, info = itemInfo(e.item, e.status) }
                end
            end
        end
        if #rewards > 0 then
            for _, it in ipairs(b:ItemRow(rewards, L["SETS_REWARD"], LABEL_W, 4)) do
                it.bjSetItem = true
            end
        end
        for j, step in ipairs(stage.steps) do
            local isNext = chain.next and chain.next.stage == i and chain.next.step == j
            local text = stepMark(step, isNext) .. " " .. stepText(step)
            local loc = #step.quests == 1 and ns.Waypoints and ns.Waypoints:LocationForActivity("QUEST", "QUEST:" .. step.quests[1]) or nil
            local btn
            if loc then
                local rowW = b.width - 24 - 8 - MAP_W - 4
                btn = b:Row(text, nil, 8, rowW, false)
                local mapBtn = b:Button(L["BTN_MAP"], function() ns.Waypoints:Set(loc) end, 8 + rowW + 4, MAP_W)
                mapBtn.bjMapFor = step
                mapBtn.bjTooltip = function(owner) showQuestTooltip(owner, step) end
                btn.bjSecondary = function() ns.Waypoints:Set(loc) end
            else
                btn = b:Row(text, nil, 8)
            end
            btn.bjSetStep = step
            btn.bjTooltip = function(owner) showQuestTooltip(owner, step) end
        end
        b:Space(4)
    end
    b:Finish()
    return chain
end

function View:Refresh()
    if not self.lb then
        return
    end
    local classKey = self:CurrentClass()
    local side = self:CurrentSide()
    self.classSel:Refresh()
    self.sideBtn:SetLabel(L["SETS_SIDE_" .. side])
    local t0, t05 = ns.Sets:GetClassSets(classKey)
    self:RenderLeft(t0, t05, side)
    local chain = self:RenderRight(classKey, side)
    local parts = {}
    if t0 then
        local o, t = ns.Sets:GetSetProgress(t0)
        parts[#parts + 1] = L["SETS_SUMMARY_T0"]:format(o, t)
    end
    if t05 then
        local o, t = ns.Sets:GetSetProgress(t05)
        parts[#parts + 1] = L["SETS_SUMMARY_T05"]:format(o, t)
    end
    if chain and chain.next then
        local stage = chain.stages[chain.next.stage]
        parts[#parts + 1] = L["SETS_SUMMARY_NEXT"]:format(stepText(stage.steps[chain.next.step]))
    end
    self.summary:SetText(table.concat(parts, "   ·   "))
end

function View:GetDefaultFocus()
    return self.classSel
end

function View:GetHints(focus)
    if focus and focus.itemId then
        return {
            { button = "PAD1", label = L["HINT_DETAIL"] },
            { button = "PAD3", label = L["HINT_OBTAINED"] },
            { button = "PAD4", label = L["HINT_PIN"] },
        }
    elseif focus and focus.bjSetStep and focus.bjSecondary then
        return { { button = "PAD3", label = L["HINT_MAP_PIN"] } }
    elseif focus and focus.bjMapFor then
        return { { button = "PAD1", label = L["HINT_MAP_PIN"] } }
    end
    return { { button = "PAD1", label = L["HINT_SELECT"] } }
end

ns.UI:RegisterView("SETS", View)
ns.SetsView = View
