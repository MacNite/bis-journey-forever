local H = require("tests.spec.helpers")

-- Fake map tree for Compat.FindMapIdByName: world → continent → zones (+ a micro map with a zone's name).
local function installMapTree(ns)
    local maps = {
        [990500] = { mapID = 990500, name = "Fake World", parentMapID = 0, mapType = 0 },
        [990505] = { mapID = 990505, name = "Fake Continent", parentMapID = 990500, mapType = 2 },
        [990511] = { mapID = 990511, name = "Fake Zone", parentMapID = 990510, mapType = 5 },
        [990510] = { mapID = 990510, name = "Fake Zone", parentMapID = 990505, mapType = 3 },
        [990512] = { mapID = 990512, name = "Other Vale", parentMapID = 990505, mapType = 3 },
    }
    WoWMock.state.mapId = 990512
    _G.Enum.UIMapType = { Zone = 3 }
    _G.C_Map.GetMapInfo = function(id) return maps[id] end
    _G.C_Map.GetMapChildrenInfo = function(id, _, all)
        local out = {}
        if id == 990500 and all then
            for _, key in ipairs({ 990505, 990511, 990510, 990512 }) do out[#out + 1] = maps[key] end
        end
        return out
    end
    ns.Compat.ResetMapNameIndex()
end

describe("Compat.FindMapIdByName", function()
    local ns, C
    before_each(function()
        ns = H.Load()
        C = ns.Compat
    end)

    it("finds a zone by name; zone maps win over micro maps; 'Subzone, Zone' uses the zone", function()
        installMapTree(ns)
        assert.equal(990510, C.FindMapIdByName("fake zone"))
        assert.equal(990512, C.FindMapIdByName("Harbour, Other Vale"))
        assert.is_nil(C.FindMapIdByName("Nowhere"))
        assert.is_nil(C.FindMapIdByName(nil))
    end)

    it("returns nil without the map API and skips secret names", function()
        assert.is_nil(C.FindMapIdByName("Fake Zone")) -- mock has no GetMapChildrenInfo
        installMapTree(ns)
        local secretTree = _G.C_Map.GetMapChildrenInfo
        _G.C_Map.GetMapChildrenInfo = function(...)
            local list = secretTree(...)
            list[#list + 1] = { mapID = 990599, name = WoWMock.Secret(), mapType = 3 }
            return list
        end
        C.ResetMapNameIndex()
        assert.equal(990510, C.FindMapIdByName("Fake Zone"))
    end)
end)

describe("DataAPI quest relations", function()
    local ns
    before_each(function()
        ns = H.Load()
    end)

    it("indexes items needing a quest, follow-up quests and unlocked instances", function()
        assert.same({ 900035 }, ns.DataAPI:GetItemsRequiringQuest("ATTUNE"))
        assert.same({ "GROUP_QUEST" }, ns.DataAPI:GetQuestFollowUps("ATTUNE"))
        assert.same({ "FAKE_RAID" }, ns.DataAPI:GetInstancesUnlockedBy("ATTUNE"))
        assert.same({}, ns.DataAPI:GetItemsRequiringQuest("SOLO_QUEST"))
        assert.same({}, ns.DataAPI:GetQuestFollowUps("NOPE"))
    end)
end)

describe("Routes:Explain", function()
    local ns, R
    before_each(function()
        ns = H.Load()
        R = ns.Routes
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    local function find(key)
        for _, e in ipairs(R:Expand("SHAMAN_RESTORATION")) do
            if e.key == key then return e end
        end
    end

    local function withRoute(steps)
        ns.Data.Builds.SHAMAN_RESTORATION.route = steps
        ns.Builds:Invalidate()
        R:Invalidate()
    end

    it("explains a quest: rewards on the lists, needed-for items, unlocks, follow-ups, prerequisites", function()
        local ex = R:Explain(find("SHARED_ATTUNE/Q1"))
        assert.equal("Attunement chain", ex.route.name.enUS)
        assert.is_true(ex.questIdKnown)
        assert.equal(1, #ex.neededFor)
        assert.equal(900035, ex.neededFor[1].item)
        assert.equal("RANGED", ex.neededFor[1].uses[1].slot)
        assert.equal("ALT", ex.neededFor[1].uses[1].rank)
        assert.same({ "FAKE_RAID" }, ex.unlocks)
        assert.same({ "GROUP_QUEST" }, ex.followUps)

        withRoute({ { key = "SQ", type = "QUEST", quest = "SOLO_QUEST", note = { enUS = "Cap and trinket." } },
                    { key = "GQ", type = "QUEST", quest = "GROUP_QUEST" } })
        ex = R:Explain(find("SQ"))
        assert.equal("Cap and trinket.", ex.note.enUS)
        local ids = {}
        for _, r in ipairs(ex.rewards) do ids[#ids + 1] = r.item end
        assert.same({ 900002, 900035, 900050 }, ids)
        assert.equal(0, ex.otherRewards)
        assert.equal("QUEST_GIVER", ex.giver.key)
        ex = R:Explain(find("GQ"))
        assert.equal(1, #ex.prereqs)
        assert.equal("ATTUNE", ex.prereqs[1].key)
        assert.is_false(ex.prereqs[1].done)
        WoWMock.state.questsDone[990404] = true
        assert.is_true(R:Explain(find("GQ")).prereqs[1].done)
    end)

    it("only counts rewards of the selected builds and marks owned ones", function()
        withRoute({ { key = "SQ", type = "QUEST", quest = "SOLO_QUEST" } })
        ns.Builds:SetSelection({ "SHAMAN_ELEMENTAL" })
        local ex = R:Explain(find("SQ"))
        assert.equal(0, #ex.rewards)
        assert.equal(3, ex.otherRewards)
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Inventory:SetManual(900002, true)
        ex = R:Explain(find("SQ"))
        assert.is_true(ex.rewards[1].owned)
    end)

    it("explains groups, instances, reputation and quests without data", function()
        assert.equal(nil, R:Explain(find("ATT")).description) -- fixture route without description
        assert.is_true(R:Explain(find("RUN")).itemsLeft > 0)
        assert.equal("FAKE_FACTION", R:Explain(find("REP")).faction.key)
        local ex = R:Explain(find("QNOID"))
        assert.is_false(ex.questIdKnown)
        assert.is_nil(ex.giver)
        assert.equal(1, #ex.rewards) -- Raid Quest Totem
    end)
end)

describe("Journey route checklist tooltip and map pin", function()
    local ns, V
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.Data.Builds.SHAMAN_RESTORATION.route = {
            { key = "SQ", type = "QUEST", quest = "SOLO_QUEST", note = { enUS = "Cap and trinket." } },
            { key = "ZQ", type = "QUEST", quest = "ZONE_QUEST" },
            { key = "BQ", type = "QUEST", quest = "BARE_QUEST" },
            { key = "ATT", type = "ROUTE", route = "SHARED_ATTUNE" },
            { key = "DO", type = "TASK", text = { enUS = "Do the thing" } },
        }
        ns.Builds:Invalidate()
        ns.Routes:Invalidate()
        ns.UI:Show("JOURNEY")
        WoWMock.Advance(0.5)
        V = ns.UI:GetView("JOURNEY")
    end)

    local function row(key)
        for _, b in ipairs(V.rb:Widgets()) do
            if b:IsShown() and b.bjRouteEntry and b.bjRouteEntry.key == key then return b end
        end
    end

    local function mapButtonFor(key)
        for _, b in ipairs(V.rb:Widgets()) do
            if b:IsShown() and b.bjMapFor and b.bjMapFor.key == key then return b end
        end
    end

    local function tooltipOf(btn)
        btn:RunScript("OnEnter")
        return table.concat(GameTooltip.lines or {}, "\n")
    end

    it("quest rows explain why the quest matters and where it starts", function()
        local text = tooltipOf(row("SQ"))
        assert.truthy(text:find("Cap and trinket.", 1, true))
        assert.truthy(text:find("Reward: Solo Cap", 1, true))
        assert.truthy(text:find("Quest giver: Quest Giver", 1, true))
        assert.truthy(text:find("10.0, 20.0", 1, true))
        assert.truthy(text:find(ns.L["ROUTE_TIP_DETECTED"], 1, true))
        assert.truthy(text:find(ns.L["ROUTE_TIP_MAP"], 1, true))
        row("SQ"):RunScript("OnLeave")
        assert.is_false(GameTooltip:IsShown())
        assert.equal(0, #WoWMock.errors)
    end)

    it("says what is missing instead of guessing", function()
        local text = tooltipOf(row("BQ"))
        assert.truthy(text:find(ns.L["ROUTE_TIP_NO_GIVER"], 1, true))
        assert.truthy(text:find("Zone: Fake Zone", 1, true))
        assert.truthy(text:find(ns.L["ROUTE_TIP_NO_QUEST_ID"], 1, true))
        assert.truthy(text:find("no further reason", 1, true))
        assert.falsy(text:find(ns.L["ROUTE_TIP_MAP"], 1, true))
        assert.is_nil(mapButtonFor("BQ"))
        text = tooltipOf(row("SHARED_ATTUNE/Q1"))
        assert.truthy(text:find("Unlocks access to Fake Summit", 1, true))
        assert.truthy(text:find("Leads to the quest Group Quest", 1, true))
        assert.truthy(text:find("Needed first for: Leveled Totem", 1, true))
        assert.truthy(text:find("Part of: Attunement chain", 1, true))
    end)

    it("the map button and right-click set a pin at the quest giver", function()
        local btn = mapButtonFor("SQ")
        assert.is_table(btn)
        btn:RunScript("OnClick", "LeftButton")
        assert.equal(990501, WoWMock.lastWaypoint.uiMapId)
        WoWMock.lastWaypoint = nil
        row("SQ"):RunScript("OnClick", "RightButton")
        assert.equal(990501, WoWMock.lastWaypoint.uiMapId)
        assert.equal("OPEN", ns.Routes:GetStatus(row("SQ").bjRouteEntry)) -- right-click did not tick
        row("SQ"):RunScript("OnClick", "LeftButton")
        assert.equal("DONE", ns.Routes:GetStatus(row("SQ").bjRouteEntry))
    end)

    it("a giver with coordinates but no map id is pinned on the zone the client names", function()
        assert.is_nil(mapButtonFor("ZQ")) -- the client cannot name the map yet
        assert.truthy(tooltipOf(row("ZQ")):find("Fake Zone 30.0, 70.0", 1, true))
        installMapTree(ns)
        V:Refresh()
        local btn = mapButtonFor("ZQ")
        assert.is_table(btn)
        btn:RunScript("OnClick", "LeftButton")
        assert.equal(990510, WoWMock.lastWaypoint.uiMapId)
        local text = tooltipOf(row("ZQ"))
        assert.truthy(text:find("Level 60 (from level 55)", 1, true))
        assert.truthy(text:find("Horde only", 1, true))
        assert.truthy(text:find("Elite escort", 1, true))
    end)

    it("controller: focus shows the tooltip, X sets the pin, hints name it", function()
        local r = row("SQ")
        local hints = V:GetHints(r)
        assert.equal("PAD3", hints[2].button)
        assert.equal(ns.L["HINT_MAP_PIN"], hints[2].label)
        ns.FocusManager:SetFocus(r)
        WoWMock.lastWaypoint = nil
        ns.FocusManager:Activate("secondary")
        assert.equal(990501, WoWMock.lastWaypoint.uiMapId)
        assert.equal(ns.L["HINT_TICK"], V:GetHints(row("DO"))[1].label)
        assert.equal(ns.L["HINT_PIN"], V:GetHints(row("DO"))[2].label) -- no map hint without a location
    end)

    it("a pinned quest step shows its reason and a waypoint on the next-step card", function()
        ns.Planner:TogglePin({ type = "STEP", key = "SQ" })
        WoWMock.Advance(0.5)
        local step = ns.Planner:GetNextSteps(1)[1]
        assert.equal("SQ", step.routeStepKey)
        assert.equal(990501, step.waypoint.uiMapId)
        local found = false
        for _, fs in ipairs(V.lb.texts) do
            if fs:IsShown() and fs:GetText() == "Cap and trinket." then found = true end
        end
        assert.is_true(found)
    end)
end)

describe("Journey pooled buttons", function()
    it("a reused map button forgets its route step", function()
        local ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.Data.Builds.SHAMAN_RESTORATION.route = { { key = "SQ", type = "QUEST", quest = "SOLO_QUEST" },
                                                     { key = "DO", type = "TASK", text = { enUS = "Do" } } }
        ns.Builds:Invalidate()
        ns.Routes:Invalidate()
        ns.UI:Show("JOURNEY")
        WoWMock.Advance(0.5)
        local V = ns.UI:GetView("JOURNEY")
        ns.Data.Builds.SHAMAN_RESTORATION.route = { { key = "DO", type = "TASK", text = { enUS = "Do" } },
                                                     { key = "D2", type = "TASK", text = { enUS = "Do 2" } } }
        ns.Builds:Invalidate()
        ns.Routes:Invalidate()
        V:Refresh()
        for _, b in ipairs(V.rb:Widgets()) do
            if b:IsShown() then
                assert.is_nil(b.bjMapFor)
                assert.is_nil(b.bjSecondary)
            end
        end
    end)
end)
