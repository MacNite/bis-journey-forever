--[[
    BiS Journey – UI/Views/LootBrowser.lua
    AtlasLoot-style browser in three columns: category → source (instance/wing/boss, quest by zone,
    profession, faction, vendor, world, custom) → items with relevance for the active builds and alts.
    Filters: relevant only, include alts, browse class (read-only lists of another class), hide other
    faction, hide auction-house-only sources. Phase = header phase.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §4
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Compat = ns.Compat
local Util = ns.Util

local View = {}
View.key = "LOOT"

local CATEGORIES = { "DUNGEONS", "RAIDS", "QUESTS", "CRAFTING", "REPUTATION", "VENDORS", "WORLD", "CUSTOM" }
View.CATEGORIES = CATEGORIES

local sel = { category = nil, source = nil, expanded = nil }
View.sel = sel

local function opts()
    return ns.db.global.browser
end

local function DA()
    return ns.DataAPI
end

-- ---------------------------------------------------------------------------
-- Relevance (pure functions, covered by specs)
-- ---------------------------------------------------------------------------

--- { mine = {usage}, alts = {need}, class = {usage}, bestRank } for the current phase.
function View.Relevance(itemId)
    local phase = ns.Builds:GetPhase()
    local r = { mine = {}, alts = {}, class = {} }
    local browse = opts().browseClass
    for _, u in ipairs(ns.Builds:GetUsage(itemId)) do
        if u.phase == phase then
            if ns.Builds:IsSelected(u.build) then
                r.mine[#r.mine + 1] = u
            end
            if browse and browse ~= "MINE" then
                local b = DA():GetBuild(u.build)
                if b and b.class == browse then
                    r.class[#r.class + 1] = u
                end
            end
        end
    end
    if opts().includeAlts then
        for _, need in ipairs(ns.Progress:WhoNeeds(itemId)) do
            if not need.isCurrentChar then
                r.alts[#r.alts + 1] = need
            end
        end
    end
    local order = ns.Builds.RANK_ORDER or { BIS = 1, ALT = 2, EASY = 3 }
    local list = (browse and browse ~= "MINE") and r.class or r.mine
    for _, u in ipairs(list) do
        if not r.bestRank or (order[u.rank] or 9) < (order[r.bestRank] or 9) then
            r.bestRank = u.rank
        end
    end
    return r
end

local function isOtherFaction(itemId)
    local side = Compat.GetPlayerSide()
    if not side then
        return false
    end
    local item = DA():GetItem(itemId)
    if item and item.side and item.side ~= "BOTH" and item.side ~= side then
        return true
    end
    local sources = DA():GetSources(itemId)
    if #sources == 0 then
        return false
    end
    for _, s in ipairs(sources) do
        if s.side == "BOTH" or s.side == side then
            return false
        end
    end
    return true
end
View.IsOtherFaction = isOtherFaction

local function isAHOnly(itemId)
    local sources = DA():GetSources(itemId)
    if #sources == 0 then
        return false
    end
    for _, s in ipairs(sources) do
        if not (s.type == "world" and s.raw and s.raw.auctionHouse) then
            return false
        end
    end
    return true
end
View.IsAHOnly = isAHOnly

--- Does the item pass the filters? Returns visible, relevance.
function View.Passes(itemId)
    local o = opts()
    if o.hideAH and isAHOnly(itemId) then
        return false
    end
    if ns.db.global.ui.hideOtherFaction and isOtherFaction(itemId) then
        return false
    end
    local r = View.Relevance(itemId)
    if o.browseClass and o.browseClass ~= "MINE" then
        return #r.class > 0 or not o.relevantOnly, r
    end
    if o.relevantOnly and #r.mine == 0 and #r.alts == 0 then
        return false, r
    end
    return true, r
end

--- Counts for a list of item ids: mine, alts (only items passing the faction/AH filters).
function View.Count(ids)
    local mine, alts = 0, 0
    for _, id in ipairs(ids) do
        local ok, r = View.Passes(id)
        if r then
            if ok and (#r.mine > 0 or #r.class > 0) then
                mine = mine + 1
            elseif ok and #r.alts > 0 then
                alts = alts + 1
            end
        end
    end
    return mine, alts
end

local function sortItems(ids, rel)
    local order = ns.Builds.RANK_ORDER or { BIS = 1, ALT = 2, EASY = 3 }
    table.sort(ids, function(a, b)
        local ra, rb = rel[a], rel[b]
        local oa = ra and ra.bestRank and order[ra.bestRank] or 9
        local ob = rb and rb.bestRank and order[rb.bestRank] or 9
        if oa ~= ob then
            return oa < ob
        end
        local na, nb = DA():GetItemDisplayName(a) or "", DA():GetItemDisplayName(b) or ""
        if na ~= nb then
            return na < nb
        end
        return a < b
    end)
end

-- ---------------------------------------------------------------------------
-- Source lists per category
-- ---------------------------------------------------------------------------

local function unionInstance(instKey)
    local seen, ids = {}, {}
    for _, list in pairs(DA():GetItemsForInstance(instKey)) do
        for _, id in ipairs(list) do
            if not seen[id] then
                seen[id] = true
                ids[#ids + 1] = id
            end
        end
    end
    return ids
end

local function customItems()
    if ns.CustomLists and ns.CustomLists.GetCustomItems then
        return ns.CustomLists:GetCustomItems()
    end
    return {}
end

--- Item ids of a source row.
function View.ItemsForSource(src)
    if not src then
        return {}
    end
    local k = src.kind
    if k == "instance" then
        return unionInstance(src.key)
    elseif k == "boss" then
        return DA():GetItemsForBoss(src.inst, src.boss)
    elseif k == "quest" then
        return DA():GetItemsForQuest(src.key)
    elseif k == "profession" then
        return DA():GetItemsForProfession(src.key)
    elseif k == "faction" then
        return DA():GetItemsForFaction(src.key)
    elseif k == "npc" then
        return DA():GetItemsForNpc(src.key)
    elseif k == "world" then
        return DA():GetWorldItems()
    elseif k == "custom" then
        return customItems()
    end
    return {}
end

local function instancesOfType(t)
    local list = {}
    for key, inst in pairs(DA():GetAllInstances()) do
        if inst.type == t then
            list[#list + 1] = key
        end
    end
    table.sort(list, function(a, b)
        local ia, ib = DA():GetInstance(a), DA():GetInstance(b)
        local la, lb = ia.minLevel or 0, ib.minLevel or 0
        if la ~= lb then
            return la < lb
        end
        return (Util.Loc(ia.name) or a) < (Util.Loc(ib.name) or b)
    end)
    return list
end

local function withCounts(row, ids)
    row.mine, row.alts = View.Count(ids)
    row.total = #ids
    return row
end

local function keepRow(row)
    local o = opts()
    if not o.relevantOnly then
        return row.total > 0 or row.kind == "custom"
    end
    return row.mine + row.alts > 0
end

--- Source rows of a category (header rows have kind "header").
function View.SourcesFor(category)
    local rows = {}
    if category == "DUNGEONS" or category == "RAIDS" then
        for _, key in ipairs(instancesOfType(category == "DUNGEONS" and "DUNGEON" or "RAID")) do
            local inst = DA():GetInstance(key)
            local row = withCounts({ kind = "instance", key = key, text = Util.Loc(inst.name) }, unionInstance(key))
            if keepRow(row) or sel.expanded == key then
                rows[#rows + 1] = row
                if sel.expanded == key then
                    local wings = {}
                    for _, w in ipairs(inst.wings or {}) do
                        wings[w.key] = Util.Loc(w.name)
                    end
                    local lastWing
                    local showAll = ns.db.global.popups.showAllBosses or not opts().relevantOnly
                    for _, boss in ipairs(DA():GetBossesSorted(key)) do
                        local b = withCounts({ kind = "boss", inst = key, boss = boss.key, text = Util.Loc(boss.name), indent = 1 },
                            DA():GetItemsForBoss(key, boss.key))
                        if showAll or keepRow(b) then
                            if boss.wing and boss.wing ~= lastWing and wings[boss.wing] then
                                rows[#rows + 1] = { kind = "header", text = wings[boss.wing], indent = 1 }
                                lastWing = boss.wing
                            end
                            rows[#rows + 1] = b
                        end
                    end
                    local trash = withCounts({ kind = "boss", inst = key, boss = nil, text = L["TRASH"], indent = 1 },
                        DA():GetItemsForBoss(key, nil))
                    if trash.total > 0 and (showAll or keepRow(trash)) then
                        rows[#rows + 1] = trash
                    end
                end
            end
        end
    elseif category == "QUESTS" then
        local byZone, zones = {}, {}
        for _, key in ipairs(DA():GetQuestKeysWithItems()) do
            local q = DA():GetQuest(key)
            local zone = q and q.zone and Util.Loc(q.zone) or L["UNKNOWN_ZONE"]
            local row = withCounts({ kind = "quest", key = key, text = ns.Format.QuestName(key), indent = 1 }, DA():GetItemsForQuest(key))
            if keepRow(row) then
                if not byZone[zone] then
                    byZone[zone] = {}
                    zones[#zones + 1] = zone
                end
                table.insert(byZone[zone], row)
            end
        end
        table.sort(zones)
        for _, zone in ipairs(zones) do
            rows[#rows + 1] = { kind = "header", text = zone }
            table.sort(byZone[zone], function(a, b) return a.text < b.text end)
            for _, r in ipairs(byZone[zone]) do
                rows[#rows + 1] = r
            end
        end
    elseif category == "CRAFTING" then
        for _, prof in ipairs(DA():GetProfessionsWithItems()) do
            local row = withCounts({ kind = "profession", key = prof, text = ns.Format.ProfessionName(prof) }, DA():GetItemsForProfession(prof))
            local skill = ns.Professions and ns.Professions:Get(prof)
            if skill then
                row.extra = tostring(skill)
            end
            if keepRow(row) then
                rows[#rows + 1] = row
            end
        end
    elseif category == "REPUTATION" then
        for _, key in ipairs(DA():GetFactionKeysWithItems()) do
            local row = withCounts({ kind = "faction", key = key, text = ns.Format.FactionName(key) }, DA():GetItemsForFaction(key))
            local cur = ns.Reputation and ns.Reputation:Get(key)
            if cur then
                row.extra = ns.Format.StandingName(cur.standing)
            end
            if keepRow(row) then
                rows[#rows + 1] = row
            end
        end
    elseif category == "VENDORS" then
        for _, key in ipairs(DA():GetNpcKeysWithItems()) do
            local row = withCounts({ kind = "npc", key = key, text = ns.Format.NpcName(key) }, DA():GetItemsForNpc(key))
            if keepRow(row) then
                rows[#rows + 1] = row
            end
        end
        table.sort(rows, function(a, b) return a.text < b.text end)
    elseif category == "WORLD" then
        local row = withCounts({ kind = "world", text = L["SRC_WORLD_AH"] }, DA():GetWorldItems())
        if keepRow(row) then
            rows[#rows + 1] = row
        end
    elseif category == "CUSTOM" then
        rows[#rows + 1] = withCounts({ kind = "custom", text = L["CUSTOM_ITEMS"] }, customItems())
    end
    return rows
end

--- Source-specific subtitle part for an item.
local function sourceDetail(src, itemId)
    if not src then
        return nil
    end
    for _, s in ipairs(DA():GetSources(itemId)) do
        if src.kind == "boss" and s.type == "drop" and s.instanceKey == src.inst and s.bossKey == src.boss then
            return s.dropChance and L["DROP_CHANCE"]:format(s.dropChance) or nil
        elseif src.kind == "instance" and s.type == "drop" and s.instanceKey == src.key then
            return ns.Format.BossName(s.instanceKey, s.bossKey)
        elseif src.kind == "faction" and s.requires and s.requires.reputation and s.requires.reputation.faction == src.key then
            local r = ns.Format.Requirements({ reputation = s.requires.reputation })[1]
            return r and ns.Format.RequirementMarkup(r)
        elseif src.kind == "profession" and s.type == "craft" and s.profession == src.key then
            local raw = s.raw or {}
            local ready, total = 0, 0
            for _, rg in ipairs(raw.reagents or {}) do
                total = total + 1
                if ns.Inventory:GetCount(rg.item) >= rg.count then
                    ready = ready + 1
                end
            end
            local text = L["SKILL_N"]:format(s.skill or "?")
            if total > 0 then
                text = text .. " · " .. L["REAGENTS_READY"]:format(ready, total)
            end
            return text
        elseif src.kind == "npc" and s.type == "vendor" and s.npcKey == src.key then
            return s.raw and s.raw.cost and ns.Format.Cost(s.raw.cost) or nil
        end
    end
    return nil
end

local function relevanceText(r)
    local parts = {}
    local list = (#r.class > 0) and r.class or r.mine
    if list[1] then
        parts[#parts + 1] = ns.Format.UsageLine(list[1])
        if #list > 1 then
            parts[#parts] = parts[#parts] .. " (+" .. (#list - 1) .. ")"
        end
    end
    if #r.alts > 0 then
        parts[#parts + 1] = L["FOR_ALTS"]:format(ns.Format.CharName(r.alts[1].charKey) .. (#r.alts > 1 and (" +" .. (#r.alts - 1)) or ""))
    end
    return table.concat(parts, " · ")
end

--- Item rows for the selected source (filtered and sorted).
function View.ItemRows(src)
    local ids, rel = {}, {}
    for _, id in ipairs(View.ItemsForSource(src)) do
        local ok, r = View.Passes(id)
        if ok then
            ids[#ids + 1] = id
            rel[id] = r
        end
    end
    sortItems(ids, rel)
    local rows = {}
    for _, id in ipairs(ids) do
        rows[#rows + 1] = { id = id, rel = rel[id], detail = sourceDetail(src, id) }
    end
    return rows
end

-- ---------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------

local function classValues()
    local values = { { value = "MINE", text = L["BROWSE_MINE"] } }
    for _, classKey in ipairs(DA():GetClassOrder()) do
        local c = DA():GetClass(classKey)
        values[#values + 1] = { value = classKey, text = c and Util.Loc(c.name) or classKey }
    end
    return values
end

local function setOpt(key, value)
    opts()[key] = value
    View:Refresh()
end

function View:Create(parent)
    local w = parent:GetWidth() or 880
    local h = parent:GetHeight() or 480
    local pad = Theme.sizes.pad
    self.parent = parent

    -- Filter bar
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", pad, -2)
    bar:SetSize(w - 2 * pad, 32)
    self.filters = {}
    -- Four compact on/off toggles + the class selector share the bar width; everything stays inside the
    -- window (before: 4 × 180 + 200 px = 920 px in an ~860 px bar, the class selector stuck out).
    local CLASS_LABEL_W, CLASS_W = 50, 150
    local step = math.floor((w - 2 * pad - CLASS_LABEL_W - CLASS_W) / 4)
    local toggleW = math.min(64, math.max(44, step - 100))
    local labelW = math.max(60, step - toggleW - 6)
    local x = 0
    local function toggle(key, label, get, set)
        local t = Widgets.CreateToggle(bar, {
            label = label, labelWidth = labelW, width = toggleW, arrows = false, context = "MAIN",
            get = get or function() return opts()[key] end,
            set = set or function(v) setOpt(key, v) end,
        })
        t:SetPoint("LEFT", bar, "LEFT", x, 0)
        x = x + step
        self.filters[key] = t
    end
    toggle("relevantOnly", L["FILTER_RELEVANT"])
    toggle("includeAlts", L["FILTER_ALTS"])
    toggle("hideOtherFaction", L["FILTER_FACTION"], function() return ns.db.global.ui.hideOtherFaction end,
        function(v) ns.db.global.ui.hideOtherFaction = v; View:Refresh() end)
    toggle("hideAH", L["FILTER_AH"])
    local cls = Widgets.CreateSelector(bar, {
        label = L["FILTER_CLASS"], labelWidth = CLASS_LABEL_W, width = CLASS_W, context = "MAIN",
        values = classValues,
        get = function() return opts().browseClass or "MINE" end,
        set = function(v) setOpt("browseClass", v) end,
    })
    cls:SetPoint("LEFT", bar, "LEFT", x, 0)
    self.filters.browseClass = cls

    local listTop = -40
    local listH = h - 44
    -- Column 1: categories
    self.catList = Widgets.CreateScrollList(parent, {
        rowHeight = 32, width = 150, height = listH,
        createRow = function(list)
            local row = CreateFrame("Frame", nil, list)
            local b = Theme.CreateButton(row, "", 134, 28)
            b:SetPoint("LEFT", row, "LEFT", 0, 0)
            b:SetScript("OnClick", function() View:SelectCategory(row.value) end)
            ns.FocusManager:Register(b, { context = "MAIN", scrollList = list, onActivate = function() View:SelectCategory(row.value) end })
            row.button = b
            row.focusWidgets = { b }
            return row
        end,
        updateRow = function(row, value)
            row.value = value
            local text = L["CAT_" .. value]
            if sel.category == value then
                text = Theme.Color(text, "FOCUS")
            end
            row.button:SetLabel(text)
        end,
    })
    self.catList:SetPoint("TOPLEFT", parent, "TOPLEFT", pad, listTop)

    -- Column 2: sources
    self.srcList = Widgets.CreateScrollList(parent, {
        rowHeight = 30, width = 270, height = listH,
        createRow = function(list)
            local row = CreateFrame("Frame", nil, list)
            local b = Theme.CreateButton(row, "", 254, 26)
            b:SetPoint("LEFT", row, "LEFT", 0, 0)
            b.label:ClearAllPoints()
            b.label:SetPoint("LEFT", b, "LEFT", 6, 0)
            b.label:SetPoint("RIGHT", b, "RIGHT", -70, 0)
            b.label:SetJustifyH("LEFT")
            b.label:SetFontObject("GameFontHighlightSmall")
            b.count = Theme.FontString(b, "GameFontDisableSmall")
            b.count:SetPoint("RIGHT", b, "RIGHT", -4, 0)
            b.count:SetJustifyH("RIGHT")
            b:SetScript("OnClick", function() View:SelectSource(row.data) end)
            ns.FocusManager:Register(b, {
                context = "MAIN", scrollList = list,
                onActivate = function() View:SelectSource(row.data) end,
            })
            row.button = b
            row.focusWidgets = { b }
            row.header = Theme.FontString(row, "GameFontNormalSmall")
            row.header:SetPoint("LEFT", row, "LEFT", 4, 0)
            return row
        end,
        updateRow = function(row, data)
            row.data = data
            local b = row.button
            if data.kind == "header" then
                b:Hide()
                row.header:Show()
                row.header:SetText(Theme.Color(data.text, "HEADER"))
                return
            end
            row.header:Hide()
            b:Show()
            local indent = (data.indent or 0) * 12
            b:ClearAllPoints()
            b:SetPoint("LEFT", row, "LEFT", indent, 0)
            b:SetWidth(254 - indent)
            local text = data.text or "?"
            if data.kind == "instance" then
                text = (sel.expanded == data.key and "- " or "+ ") .. text
            end
            if data.extra then
                text = text .. Theme.Color(" (" .. data.extra .. ")", "DIM")
            end
            if View.SameSource(sel.source, data) then
                text = Theme.Color(text, "FOCUS")
            end
            b:SetLabel(text)
            b.count:SetText(View.CounterText(data))
        end,
    })
    self.srcList:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + 158, listTop)
    self.srcList:SetEmptyText(L["BROWSER_NO_SOURCES"])

    -- Column 3: items
    local itemW = w - 2 * pad - 158 - 278
    self.itemList = Widgets.CreateScrollList(parent, {
        rowHeight = 40, width = itemW, height = listH,
        createRow = function(list)
            local row = CreateFrame("Frame", nil, list)
            local b = Widgets.CreateItemButton(row, { size = 32, list = true, width = itemW - 20, context = "MAIN", scrollList = list })
            b:SetPoint("LEFT", row, "LEFT", 0, 0)
            row.button = b
            row.focusWidgets = { b }
            return row
        end,
        updateRow = function(row, data)
            local r = data.rel
            local item = DA():GetItem(data.id)
            local sub = relevanceText(r)
            if data.detail then
                sub = sub ~= "" and (data.detail .. " · " .. sub) or data.detail
            end
            if sub == "" then
                sub = Theme.Color(L["NOT_RELEVANT"], "DIM")
            end
            local effort = ns.Effort and ns.Effort.ForItem and ns.Effort:ForItem(data.id) or nil
            row.button:SetItem(data.id, {
                rank = r.bestRank,
                status = ns.Inventory:IsObtained(data.id) and "OWNED" or nil,
                verified = item and item.verified,
                effort = effort and effort.tier,
                badge = (#r.alts > 0 and #r.mine == 0) and Theme.Color("A", "ALT") or nil,
                subtitle = sub,
                context = "LOOT",
            })
        end,
    })
    self.itemList:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + 158 + 278, listTop)
    self.itemList:SetEmptyText(L["BROWSER_NO_ITEMS"])

    self.catList:SetData(CATEGORIES)
end

function View.SameSource(a, b)
    if not a or not b or a.kind ~= b.kind then
        return false
    end
    if a.kind == "boss" then
        return a.inst == b.inst and a.boss == b.boss
    end
    return a.key == b.key
end

function View.CounterText(row)
    if not row.mine then
        return ""
    end
    local parts = {}
    if row.mine > 0 then
        parts[#parts + 1] = Theme.Color(L["COUNT_YOU"]:format(row.mine), "OWNED")
    end
    if row.alts > 0 then
        parts[#parts + 1] = Theme.Color(L["COUNT_ALTS"]:format(row.alts), "ALT")
    end
    if #parts == 0 and row.total then
        parts[1] = tostring(row.total)
    end
    return table.concat(parts, " · ")
end

function View:SelectCategory(cat, keepSource)
    sel.category = cat
    opts().category = cat
    if not keepSource then
        sel.source, sel.expanded = nil, nil
    end
    self:Refresh()
end

function View:SelectSource(src)
    if not src or src.kind == "header" then
        return
    end
    if src.kind == "instance" then
        sel.expanded = (sel.expanded == src.key and View.SameSource(sel.source, src)) and nil or src.key
    end
    sel.source = src
    self:Refresh()
end

function View:Refresh()
    if not self.catList then
        return
    end
    for _, f in pairs(self.filters) do
        f:Refresh()
    end
    sel.category = sel.category or opts().category or "DUNGEONS"
    self.catList:Refresh()
    local sources = View.SourcesFor(sel.category)
    -- default source: first selectable row
    if not sel.source then
        for _, r in ipairs(sources) do
            if r.kind ~= "header" then
                sel.source = r
                if r.kind == "instance" then
                    sel.expanded = r.key
                    sources = View.SourcesFor(sel.category)
                end
                break
            end
        end
    end
    self.sources = sources
    self.srcList:SetData(sources, true)
    self.itemRows = View.ItemRows(sel.source)
    self.itemList:SetData(self.itemRows, true)
end

--- Select the instance the player is in (InstanceTracker when available, else name/id match).
function View:ShowCurrentInstance()
    local key
    if ns.InstanceTracker and ns.InstanceTracker.GetCurrent then
        local cur = ns.InstanceTracker:GetCurrent()
        key = cur and cur.instanceKey
    end
    if not key then
        local info = Compat.GetInstanceInfo()
        if info then
            local _, k = DA():GetInstanceByInstanceId(info.instanceId)
            if not k then
                _, k = DA():GetInstanceByName(info.name)
            end
            key = k
        end
    end
    if not key then
        return false
    end
    local inst = DA():GetInstance(key)
    sel.category = inst.type == "RAID" and "RAIDS" or "DUNGEONS"
    sel.expanded = key
    sel.source = { kind = "instance", key = key, text = Util.Loc(inst.name) }
    self:Refresh()
    return true
end

--- Jump to the first source of an item.
function View:ShowItem(itemId)
    local s = DA():GetSources(itemId)[1]
    if not s then
        return false
    end
    if s.type == "drop" and s.instanceKey then
        local inst = DA():GetInstance(s.instanceKey)
        sel.category = inst and inst.type == "RAID" and "RAIDS" or "DUNGEONS"
        sel.expanded = s.instanceKey
        sel.source = { kind = "boss", inst = s.instanceKey, boss = s.bossKey }
    elseif s.type == "quest" then
        sel.category, sel.source = "QUESTS", { kind = "quest", key = s.questKey }
    elseif s.type == "craft" then
        sel.category, sel.source = "CRAFTING", { kind = "profession", key = s.profession }
    elseif s.type == "vendor" then
        sel.category, sel.source = "VENDORS", { kind = "npc", key = s.npcKey }
    else
        sel.category, sel.source = "WORLD", { kind = "world" }
    end
    -- make sure the item is visible even when filtered out as irrelevant
    if not View.Passes(itemId) then
        opts().relevantOnly = false
    end
    self:Refresh()
    return true
end

function View:GetDefaultFocus()
    local first = self.itemList and self.itemList.rows[1]
    if first and first:IsShown() and first.button:IsShown() then
        return first.button
    end
    return self.catList and self.catList.rows[1] and self.catList.rows[1].button
end

function View:GetHints(focus)
    if focus and focus.itemId then
        return {
            { button = "PAD1", label = L["HINT_DETAIL"] },
            { button = "PAD3", label = L["HINT_OBTAINED"] },
            { button = "PAD4", label = L["HINT_PIN"] },
        }
    end
    return { { button = "PAD1", label = L["HINT_SELECT"] } }
end

ns.UI:RegisterView("LOOT", View)
ns.LootBrowserView = View
