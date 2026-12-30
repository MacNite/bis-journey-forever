--[[
    BiS Journey – UI/Views/Sets.lua
    Dungeon sets tab. Top: class selector (defaults to the character's class) and faction toggle.
    Left: Tier 0 (Dungeon Set 1) pieces with where they drop (sources of the selected faction), Tier 0.5
    (Dungeon Set 2) pieces – one icon per role variant – and both sets' bonuses on demand.
    Right: the Tier 0.5 questline in four stages. The current stage (Sets:GetChain().next) is open, the others
    are collapsed but reachable; expansion choices survive refreshes, and when the chain advances the new
    stage opens. An open current stage shows the next quest first, then the Tier 0 pieces still missing for
    the hand-in (name + source), then the reward (preferred version; all versions on demand), then the other
    steps. Step state: [x] done / [ ] open / [?] completion unavailable (no quest ID) – "Next" is a separate
    tag. Clicking a step shows its quest details; quests with a known giver position get a map pin.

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
View.expanded = {} -- ["CLASS|SIDE|STAGE"] = true | false (user choice, kept across refreshes)
View.lastNext = {} -- ["CLASS|SIDE"] = stage index of the last seen next step (false = chain complete)
View.details = {} -- ["CLASS|SIDE|STAGE|j"] = true: quest details of a step shown
View.allVersions = false -- rewards: every role version instead of the preferred one
View.showBonuses = false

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
    self.lb = Widgets.NewBuilder(self.left, half)
    self.rb = Widgets.NewBuilder(self.right, half)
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

--- Source summary of a piece for the selected faction (filtered once, by that side).
local function sourceText(id, side)
    return ns.AlternativesView.SourceSummary(id, side)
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
    end
    if (t0 and t0.bonuses) or (t05 and t05.bonuses) then
        b:Space(6)
        local row = b:Row((View.showBonuses and "- " or "+ ") .. L["SETS_BONUSES"], function()
            View.showBonuses = not View.showBonuses
            View:Refresh()
        end)
        row.bjKey = "bonuses"
        row.bjExpand = true
        if View.showBonuses then
            for _, set in ipairs({ t0 or false, t05 or false }) do
                if set and set.bonuses then
                    b:Text(Util.Loc(set.name) or set.key, "GameFontNormalSmall", 4)
                    renderBonuses(b, set)
                end
            end
        end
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

local function questDetailLines(step)
    local out = {}
    for _, key in ipairs(step.quests) do
        local q = ns.DataAPI:GetQuest(key)
        if q then
            local line = Util.Loc(q.name) or key
            if q.giver then
                local zone = q.zone and Util.Loc(q.zone)
                line = line .. " – " .. L["SETS_TIP_GIVER"]:format(ns.Format.NpcName(q.giver) .. (zone and (" (" .. zone .. ")") or ""))
            elseif q.zone then
                line = line .. " – " .. Util.Loc(q.zone)
            end
            out[#out + 1] = { text = line }
            if q.note then
                out[#out + 1] = { text = Util.Loc(q.note), dim = true }
            end
        end
    end
    if step.anyOf then
        out[#out + 1] = { text = L["SETS_TIP_ANY_OF"], dim = true }
    end
    return out
end

local function detectable(step)
    for _, key in ipairs(step.quests) do
        if #ns.DataAPI:GetQuestIds(key) > 0 then
            return true
        end
    end
    return false
end

local function showQuestTooltip(owner, step)
    local tip = _G.GameTooltip
    if not tip then
        return
    end
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    for i, line in ipairs(questDetailLines(step)) do
        if i == 1 then
            tip:AddLine(line.text, 1, 0.82, 0, true)
        elseif line.dim then
            tip:AddLine(line.text, 0.7, 0.7, 0.7, true)
        else
            tip:AddLine(line.text, 1, 1, 1, true)
        end
    end
    if step.done == nil then
        tip:AddLine(detectable(step) and L["SETS_TIP_NO_ANSWER"] or L["SETS_TIP_UNAVAILABLE"], 1, 0.5, 0.25, true)
    else
        tip:AddLine(L["ROUTE_TIP_DETECTED"], 0.6, 0.6, 0.6, true)
    end
    tip:AddLine(L["SETS_TIP_CLICK"], 0.4, 0.9, 0.4, true)
    tip:Show()
end

--- State column of a step: [x] done, [ ] detectably open, [?] completion unavailable. "Next" is separate.
local function stepMark(step)
    if step.done then
        return Theme.Color("[x]", "OWNED")
    elseif step.done == nil then
        return Theme.Color("[?]", "DIM")
    end
    return "[ ]"
end
View.StepMark = stepMark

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

--- Supporting line: giver (and zone) or the objective; "Completion unavailable" when it cannot be detected.
local function stepSub(step)
    local parts = {}
    local q = step.quests[1] and ns.DataAPI:GetQuest(step.quests[1])
    if q and q.giver then
        local zone = q.zone and Util.Loc(q.zone)
        parts[#parts + 1] = L["SETS_TIP_GIVER"]:format(ns.Format.NpcName(q.giver) .. (zone and (" (" .. zone .. ")") or ""))
    elseif q and q.note then
        parts[#parts + 1] = Util.Loc(q.note)
    elseif q and q.zone then
        parts[#parts + 1] = Util.Loc(q.zone)
    end
    if step.done == nil then
        parts[#parts + 1] = Theme.Color(L["SETS_UNAVAILABLE"], "WARN")
    end
    return table.concat(parts, " · ")
end

function View:StageKey(classKey, side, stage)
    return classKey .. "|" .. side .. "|" .. stage.key
end

--- Open the stage of the next step on first view and whenever the chain advances; keep user choices otherwise.
function View:SyncExpansion(chain, classKey, side)
    local ck = classKey .. "|" .. side
    local nextStage = chain.next and chain.next.stage or false
    if View.lastNext[ck] ~= nextStage then
        View.lastNext[ck] = nextStage
        if nextStage then
            View.expanded[self:StageKey(classKey, side, chain.stages[nextStage])] = true
        end
    end
end

function View:RenderStep(b, chain, classKey, side, i, j, isNext)
    local stage = chain.stages[i]
    local step = stage.steps[j]
    local key = self:StageKey(classKey, side, stage) .. "|" .. j
    local title = stepMark(step) .. " " .. stepText(step)
    if isNext then
        title = Theme.Color(L["SETS_NEXT_TAG"], "FOCUS") .. "  " .. title
    end
    local loc = #step.quests == 1 and ns.Waypoints and ns.Waypoints:LocationForActivity("QUEST", "QUEST:" .. step.quests[1]) or nil
    local rowW = b.width - 24 - 8 - (loc and (MAP_W + 4) or 0)
    local row = b:ListRow({ title = title, sub = stepSub(step), indent = 8, width = rowW, key = "step:" .. key,
        selected = isNext, advance = false, action = function()
            View.details[key] = not View.details[key]
            View:Refresh()
        end })
    row.bjSetStep = step
    row.bjTooltip = function(owner) showQuestTooltip(owner, step) end
    if loc then
        local mapBtn = b:Button(L["BTN_MAP"], function() ns.Waypoints:Set(loc) end, 8 + rowW + 4, MAP_W, false)
        mapBtn.bjKey = "step:" .. key .. ":map"
        mapBtn.bjMapFor = step
        mapBtn.bjTooltip = function(owner) showQuestTooltip(owner, step) end
        row.bjSecondary = function() ns.Waypoints:Set(loc) end
    end
    b:Advance(row.bjHeight)
    if View.details[key] then
        for _, line in ipairs(questDetailLines(step)) do
            b:Text(line.text, "GameFontHighlightSmall", 22, line.dim and "DIM" or nil)
        end
    end
end

function View:RenderStageBody(b, chain, classKey, side, i)
    local stage = chain.stages[i]
    local isCurrent = chain.next and chain.next.stage == i
    if stage.note then
        b:Text(Util.Loc(stage.note), "GameFontDisableSmall", 8)
    end
    local nextStep = isCurrent and chain.next.step or nil
    if nextStep then
        self:RenderStep(b, chain, classKey, side, i, nextStep, true)
    end
    if not stage.done then
        local missing = {}
        for _, p in ipairs(stage.base) do
            if p.item and not p.status then
                missing[#missing + 1] = p
            end
        end
        if #missing > 0 then
            b:Text(L["SETS_MISSING_HAND_IN"], "GameFontNormalSmall", 8)
            for _, p in ipairs(missing) do
                local text = ns.Format.SlotName(p.slot) .. ": " .. itemName(p.item) .. "\n" .. Theme.Color(sourceText(p.item, side), "DIM")
                local it = b:ItemLine(p.item, itemInfo(p.item, p.status), text, 8)
                it.bjSetItem = true
            end
        elseif #stage.base > 0 then
            b:Text(L["SETS_HAND_IN_READY"], "GameFontHighlightSmall", 8, "OWNED")
        end
    end
    -- reward: the version for the build's role when known, all versions on demand
    local rewards, hasVariants = {}, false
    for _, r in ipairs(stage.reward) do
        if #r.items > 1 then
            hasVariants = true
        end
        for col, e in ipairs(r.items) do
            if View.allVersions or not chain.preferred or col == chain.preferred then
                rewards[#rewards + 1] = { item = e.item, info = itemInfo(e.item, e.status) }
            end
        end
    end
    if #rewards > 0 then
        for _, it in ipairs(b:ItemRow(rewards, L["SETS_REWARD"], LABEL_W, 8)) do
            it.bjSetItem = true
        end
    end
    if hasVariants and chain.preferred then
        local row = b:Row(Theme.Color(View.allVersions and L["SETS_PREFERRED_ONLY"] or L["SETS_ALL_VERSIONS"], "DIM"), function()
            View.allVersions = not View.allVersions
            View:Refresh()
        end, 8)
        row.bjKey = "versions:" .. stage.key
    end
    for j = 1, #stage.steps do
        if j ~= nextStep then
            self:RenderStep(b, chain, classKey, side, i, j, false)
        end
    end
    b:Space(4)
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
    self:SyncExpansion(chain, classKey, side)
    if chain.next then
        b:Text(L["SETS_CHAIN_INTRO"], "GameFontDisableSmall", 0)
    else
        b:Text(L["SETS_CHAIN_COMPLETE"], "GameFontHighlight", 0, "OWNED")
    end
    for i, stage in ipairs(chain.stages) do
        local sk = self:StageKey(classKey, side, stage)
        local open = View.expanded[sk] == true
        local isCurrent = chain.next and chain.next.stage == i
        local doneSteps = 0
        for _, st in ipairs(stage.steps) do
            if st.done then
                doneSteps = doneSteps + 1
            end
        end
        local mark = ""
        if stage.done then
            mark = Theme.Color("  [x]", "OWNED")
        elseif isCurrent then
            mark = Theme.Color("  " .. L["SETS_CURRENT"], "FOCUS")
        end
        b:Space(2)
        local row = b:ListRow({
            title = (open and "- " or "+ ") .. L["SETS_STAGE"]:format(i, #chain.stages, Util.Loc(stage.name) or stage.key) .. mark,
            sub = L["SETS_STAGE_PROGRESS"]:format(doneSteps, #stage.steps), titleFont = "GameFontNormal",
            key = "stage:" .. stage.key, selected = isCurrent or nil,
            action = function()
                View.expanded[sk] = not open
                View:Refresh()
            end,
        })
        row.bjExpand = true
        row.bjStage = stage.key
        if open then
            self:RenderStageBody(b, chain, classKey, side, i)
        end
    end
    b:Finish()
    return chain
end

--- Show the class's current stage (opened from the Journey route's Tier 0.5 group).
function View:ShowCurrent(classKey, side)
    View.classKey = classKey
    View.side = side
    ns.UI:Show("SETS")
    local cls, sd = self:CurrentClass(), self:CurrentSide()
    local chain = ns.Sets:GetChain(cls, sd)
    if chain.next then
        View.expanded[self:StageKey(cls, sd, chain.stages[chain.next.stage])] = true
    end
    self:Refresh()
    if self.rb then
        local target = chain.next and self.rb:FindKey("stage:" .. chain.stages[chain.next.stage].key)
        self.rb:Reveal(target)
    end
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
    return self.classSel and self.classSel.value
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
    elseif focus and focus.bjSetStep then
        hints[1] = { button = "PAD1", label = L["HINT_DETAIL"] }
    elseif focus and focus.bjMapFor then
        hints[1] = { button = "PAD1", label = L["HINT_MAP_PIN"] }
    elseif focus and (focus.bjAction or focus == self.classSel.value or focus == self.sideBtn) then
        hints[1] = { button = "PAD1", label = L["HINT_SELECT"] }
    end
    if focus and focus.bjSecondary then
        hints[#hints + 1] = { button = "PAD3", label = L["HINT_MAP_PIN"] }
    end
    return hints
end

ns.UI:RegisterView("SETS", View)
ns.SetsView = View
