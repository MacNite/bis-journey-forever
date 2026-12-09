local H = require("tests.spec.helpers")

describe("Effort", function()
    local ns, E
    local function tier(id) E:Invalidate(); return E:ForItem(id).tier end
    before_each(function()
        ns = H.Load()
        E = ns.Effort
    end)

    it("solo quest 1, group quest 2, raid quest 4", function()
        assert.equal(1, tier(900002))
        assert.equal(2, tier(900013))
        assert.equal(4, tier(900034))
    end)

    it("vendor: gold 1, missing currency 2, enough currency 1", function()
        assert.equal(1, tier(900004))
        assert.equal(2, tier(900011))
        WoWMock.state.currencies[990801] = 30
        assert.equal(1, tier(900011))
    end)

    it("world / AH 2, other 3", function()
        assert.equal(2, tier(900022))
        assert.equal(3, tier(900041))
    end)

    it("craft: own profession 2 (recipe from gold vendor stays 2); BoE without profession 2; BoP 4", function()
        assert.equal(4, tier(900020)) -- BoP, no leatherworking
        assert.equal(2, tier(900021)) -- BoE, no tailoring → buy
        local ns2 = H.Load({ state = { professions = { { name = "Leatherworking", rank = 300, skillLine = 165 } } } })
        ns2.Effort:Invalidate()
        assert.equal(2, ns2.Effort:ForItem(900020).tier)
    end)

    it("drops: 5-man 3, 20-man 5 (−1 for ≥25 %), 10-man 4; drop chance modifiers", function()
        assert.equal(3, tier(900001)) -- 10 % → no modifier
        assert.equal(3, tier(900010)) -- unknown chance → no modifier
        assert.equal(5, tier(900023)) -- 0.5 % → +2
        assert.equal(4, tier(900030)) -- 40-man (5) with 30 % → 4
        assert.equal(4, tier(900032)) -- 10-man raid
        assert.equal(5, tier(900003)) -- 20-man, 20 %
    end)

    it("rare boss +1 (and ≥25 % −1); expected runs from drop chance", function()
        local r = (function() E:Invalidate(); return E:ForItem(900033) end)()
        assert.equal(3, r.tier) -- 3 +1 rare −1 (50 %)
        assert.equal(2, r.expectedRuns)
        assert.equal(10, E:ForItem(900001).expectedRuns)
    end)

    it("reputation not met adds by standing; unknown faction adds nothing", function()
        assert.equal(1, tier(900012)) -- unknown standing → no penalty
        WoWMock.state.factions[990701] = { reaction = 5, current = 0 }
        assert.equal(3, tier(900012)) -- revered missing → +2
        WoWMock.state.factions[990701] = { reaction = 7, current = 0 }
        assert.equal(1, tier(900012))
    end)

    it("level lock and missing prerequisite quest", function()
        local r = (function() E:Invalidate(); return E:ForItem(900035) end)()
        assert.equal(3, r.tier) -- 1 + quest + level
        assert.is_true(r.levelLocked)
        WoWMock.state.questsDone[990404] = true
        WoWMock.state.level = 62
        assert.equal(1, tier(900035))
    end)

    it("curated override wins; item effort is the easiest source", function()
        local r = E:ForItem(900040)
        assert.equal(1, r.tier)
        assert.equal(ns.L["REASON_CURATED"], r.reasons[1])
        assert.equal(1, tier(900050)) -- solo quest beats raid drop
        assert.equal(1, E:ForItem(900050).sourceIndex)
    end)

    it("invalidates on profession changes", function()
        local log = H.RecordMessages(ns, "BJ_EFFORT_CHANGED")
        ns:Fire("BJ_PROFESSIONS_CHANGED")
        assert.equal(1, H.Count(log, "BJ_EFFORT_CHANGED"))
    end)
end)
