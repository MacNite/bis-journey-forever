local H = require("tests.spec.helpers")

describe("Planner", function()
    local ns, P
    before_each(function()
        ns = H.Load()
        P = ns.Planner
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        P:Invalidate()
    end)

    it("candidates: gain over the empty-slot floor of 50, merged per item", function()
        local byItem = {}
        for _, c in ipairs(P:GetCandidates()) do byItem[c.item] = c end
        assert.equal(50, byItem[900001].gain) -- BIS 100 − 50
        assert.equal(25, byItem[900002].gain) -- EASY 75 − 50
        assert.is_table(byItem[900004])
        assert.equal(1, #byItem[900001].uses)
    end)

    it("other selected builds weigh planner.otherWeight; same item merges gains", function()
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        P:Invalidate()
        local c
        for _, x in ipairs(P:GetCandidates()) do if x.item == 900001 then c = x end end
        -- resto BIS 100 → 50; elemental ALT 90 → (90 − 50) × 0.6 = 24
        assert.near(74, c.gain, 1e-9)
        assert.equal(2, #c.uses)
    end)

    it("owned items raise the floor and drop out", function()
        ns.Inventory:SetManual(900004, true) -- HEAD ALT 90
        P:Invalidate()
        local byItem = {}
        for _, c in ipairs(P:GetCandidates()) do byItem[c.item] = c end
        assert.equal(10, byItem[900001].gain)
        assert.is_nil(byItem[900004])
        assert.is_nil(byItem[900002]) -- 75 < 90
    end)

    it("activities group by instance wing, quest, vendor, craft and score by drop chance / effort", function()
        local acts = {}
        for _, a in ipairs(P:GetActivities()) do acts[a.key] = a end
        assert.is_table(acts["INSTANCE:FAKE_DUNGEON:EAST"])
        assert.is_table(acts["VENDOR:VENDOR_GOLD"])
        local a = acts["INSTANCE:FAKE_DUNGEON:EAST"]
        assert.is_true(a.score > 0)
        assert.is_string(a.title)
        assert.truthy(a.subtitle:find("items", 1, true))
    end)

    it("missing reputation turns a vendor item into a REP activity", function()
        WoWMock.state.factions[990701] = { reaction = 5, current = 0 }
        ns.Effort:Invalidate()
        P:Invalidate()
        assert.equal("REP", select(2, P.ActivityFor(ns.DataAPI:GetSources(900012)[1])))
    end)

    it("probability: known chance, unknown drop 0.15, deterministic 1", function()
        assert.near(0.1, P.Probability(ns.DataAPI:GetSources(900001)[1]), 1e-9)
        assert.near(0.15, P.Probability(ns.DataAPI:GetSources(900010)[1]), 1e-9)
        assert.equal(1, P.Probability(ns.DataAPI:GetSources(900002)[1]))
        assert.equal(3, P.Median({ 5, 1, 3 }))
        assert.equal(3, P.Median({}))
    end)

    it("pinned goals come first, can be reordered and are limited", function()
        local steps = P:GetNextSteps(5)
        local last = steps[#steps]
        assert.is_true(P:TogglePin({ type = "ITEM", id = 900033 }))
        steps = P:GetNextSteps(5)
        assert.equal("ITEM:900033", steps[1].key)
        assert.is_true(steps[1].pinned)
        P:TogglePin({ type = "ACTIVITY", key = last.key })
        assert.is_true(P:MovePin(2, -1))
        assert.equal("ACTIVITY", P:GetPinned()[1].type)
        ns.db.global.planner.maxPinned = 2
        assert.is_nil(P:TogglePin({ type = "ITEM", id = 900001 }))
        assert.is_false(P:TogglePin({ type = "ITEM", id = 900033 }))
    end)

    it("next step changes when an item is obtained", function()
        local before = P:GetNextSteps(1)[1]
        for _, id in ipairs(before.items) do ns.Inventory:SetManual(id, true) end
        local after = P:GetNextSteps(1)[1]
        assert.are_not.equal(before.key, after and after.key)
    end)

    it("easy wins only contain effort ≤ 2", function()
        local wins = P:GetEasyWins(10)
        assert.is_true(#wins > 0)
        for _, c in ipairs(wins) do assert.is_true(c.effort <= 2) end
    end)

    it("broker text", function()
        assert.truthy(P:GetBrokerText():find("BiS 0%", 1, true))
        assert.truthy(P:GetBrokerText():find("Next:", 1, true))
        ns.Builds:SetSelection({})
        assert.equal(ns.L["BROKER_NO_BUILD"], P:GetBrokerText())
    end)

    it("runs fast on the fixture library", function()
        local t = os.clock()
        for _ = 1, 20 do
            P:Invalidate()
            P:GetNextSteps(5)
        end
        assert.is_true((os.clock() - t) / 20 < 0.05)
    end)
end)

describe("Routes", function()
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

    it("expands shared routes with prefixed keys", function()
        assert.is_table(find("ATT"))
        assert.is_true(find("ATT").group)
        assert.is_table(find("SHARED_ATTUNE/Q1"))
        assert.equal(1, find("SHARED_ATTUNE/Q1").depth)
    end)

    it("is cycle-protected", function()
        local list = {}
        assert.has_no.errors(function()
            ns.Data.Builds.SHAMAN_RESTORATION.route = { { key = "LOOP", type = "ROUTE", route = "LOOP_A" } }
            ns.Builds:Invalidate()
            R:Invalidate()
            list = R:Expand("SHAMAN_RESTORATION")
        end)
        assert.is_true(#list <= 3)
    end)

    it("detects level, quest, instance, reputation, profession, currency, item; manual otherwise", function()
        assert.equal("DONE", R:GetStatus(find("L60")))
        assert.equal("OPEN", R:GetStatus(find("SHARED_ATTUNE/Q1")))
        WoWMock.state.questsDone[990404] = true
        assert.equal("DONE", R:GetStatus(find("SHARED_ATTUNE/Q1")))
        local st, info = R:GetStatus(find("RUN"))
        assert.equal("OPEN", st)
        assert.is_true(info.itemsLeft > 0)
        assert.equal("MANUAL", R:GetStatus(find("REP"))) -- standing unknown
        WoWMock.state.factions[990701] = { reaction = 6, current = 0 }
        assert.equal("DONE", R:GetStatus(find("REP")))
        assert.equal("OPEN", R:GetStatus(find("LW")))
        assert.equal("MANUAL", R:GetStatus(find("TOK"))) -- amount unknown
        WoWMock.state.currencies[990801] = 5
        assert.equal("OPEN", R:GetStatus(find("TOK")))
        WoWMock.state.currencies[990801] = 30
        assert.equal("DONE", R:GetStatus(find("TOK")))
        assert.equal("OPEN", R:GetStatus(find("GET")))
        assert.equal("MANUAL", R:GetStatus(find("DO")))
        assert.equal("MANUAL", R:GetStatus(find("QNOID")))
    end)

    it("manual ticks override detection both ways", function()
        R:Toggle(find("DO"))
        assert.equal("DONE", R:GetStatus(find("DO")))
        R:Toggle(find("L60"))
        assert.equal("OPEN", R:GetStatus(find("L60")))
        R:SetManual("L60", nil)
        assert.equal("DONE", R:GetStatus(find("L60")))
    end)

    it("progress counts non-optional, non-group steps", function()
        -- top level: L60 RUN REP TOK GET DO QNOID (LW optional, ATT group) + shared Q1 T1 = 9
        local done, total = R:GetProgress("SHAMAN_RESTORATION")
        assert.equal(9, total)
        assert.equal(1, done) -- L60
    end)

    it("routes provide planner tie-breaker keys", function()
        assert.equal("INSTANCE:FAKE_DUNGEON", R.ActivityKey(find("RUN")))
        assert.is_nil(R.ActivityKey(find("DO")))
    end)
end)
