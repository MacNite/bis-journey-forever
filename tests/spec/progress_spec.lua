local H = require("tests.spec.helpers")

describe("Progress", function()
    local ns, P, Inv
    local function own(id) ns.Inventory:SetManual(id, true) end
    before_each(function()
        ns = H.Load()
        P, Inv = ns.Progress, ns.Inventory
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
    end)

    it("slot state with statuses and best owned values", function()
        WoWMock.state.equipped[1] = 900004
        Inv:Scan()
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "HEAD")
        assert.equal(1, s.targets)
        assert.equal("EQUIPPED", s.entries[2].status)
        assert.equal("MISSING", s.entries[1].status)
        assert.same({ 90 }, s.bestOwnedValues)
        assert.is_false(s.done)
        assert.equal(900001, s.nextUpgrade.item)
    end)

    it("paired slots need two items; done only with two BIS", function()
        own(900010)
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "FINGER")
        assert.equal(2, s.targets)
        assert.same({ 100, 0 }, s.bestOwnedValues)
        assert.is_false(s.done)
        own(900011)
        s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "FINGER")
        assert.is_true(s.done)
    end)

    it("value-weighted percent: example from the spec", function()
        -- 8 slots with entries: HEAD, FINGER(2), HANDS, MAIN_HAND, OFF_HAND, RANGED, BACK, TRINKET(2) → 10 targets
        local p = P:GetBuildProgress("SHAMAN_RESTORATION", "PRERAID")
        assert.equal(0, p.percent)
        assert.equal(8, p.slotsTotal)
        assert.equal(9, p.bisTotal)
        assert.equal(1, p.pending)
        own(900001) -- HEAD BIS 100
        own(900013) -- FINGER EASY 75
        own(900022) -- HANDS EASY 75
        p = P:GetBuildProgress("SHAMAN_RESTORATION", "PRERAID")
        assert.near((100 + 75 + 75) / 1000, p.percent, 1e-9)
        assert.equal(1, p.bisOwned)
        assert.equal(1, p.slotsDone)
    end)

    it("covered: equipped item from a later phase counts 100", function()
        WoWMock.state.equipped[1] = 900003 -- RAID_P1 BIS head, an ALT (85) in PRERAID
        Inv:Scan()
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "HEAD")
        assert.is_true(s.covered) -- on the RAID_P1 list of the same build → slot complete
        assert.is_true(P:GetBuildProgress("SHAMAN_RESTORATION", "PRERAID").slotsDone >= 1)
    end)

    it("covered only for items on a later phase list (not on this phase)", function()
        WoWMock.state.equipped[16] = 900030 -- two-hander, RAID_P1 MAIN_HAND BIS
        Inv:Scan()
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "MAIN_HAND")
        assert.is_true(s.covered)
        local p = P:GetBuildProgress("SHAMAN_RESTORATION", "PRERAID")
        assert.is_true(p.percent > 0)
    end)

    it("two-hander in MAIN_HAND fills OFF_HAND", function()
        ns.Data.Builds.SHAMAN_RESTORATION.phases.PRERAID.slots.MAIN_HAND = { { item = 900031, rank = "BIS" }, { item = 900030, rank = "ALT" } }
        ns.Builds:Invalidate()
        own(900030)
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "OFF_HAND")
        assert.equal(900030, s.twoHand.item)
        assert.same({ 90 }, s.bestOwnedValues)
        assert.is_false(s.covered) -- ALT two-hander: not complete
    end)

    it("invalidates on inventory change and fires BJ_PROGRESS_CHANGED", function()
        local p1 = P:GetBuildProgress("SHAMAN_RESTORATION", "PRERAID")
        local log = H.RecordMessages(ns, "BJ_PROGRESS_CHANGED")
        own(900001)
        assert.equal(1, #log)
        assert.is_true(P:GetBuildProgress("SHAMAN_RESTORATION", "PRERAID").percent > p1.percent)
    end)

    it("WhoNeeds lists the current character first, then alts; not if obtained or no upgrade", function()
        ns.db.chars["Holy-MockRealm"] = { class = "PALADIN", builds = { PALADIN_HOLY = true }, phase = "PRERAID",
            owned = {}, manual = {}, equipped = {} }
        local who = P:WhoNeeds(900001)
        assert.equal(2, #who)
        assert.is_true(who[1].isCurrentChar)
        assert.equal("Holy-MockRealm", who[2].charKey)
        own(900001)
        who = P:WhoNeeds(900001)
        assert.equal(1, #who)
        -- an ALT that is worse than what is owned is not an upgrade
        assert.equal(0, #P:WhoNeeds(900004))
        assert.equal(0, #P:WhoNeeds(12345))
    end)

    it("unknown build or phase gives zero progress", function()
        local p = P:GetBuildProgress(nil, "PRERAID")
        assert.equal(0, p.percent)
        p = P:GetBuildProgress("SHAMAN_RESTORATION", "RAID_P9")
        assert.equal(0, p.slotsTotal)
    end)
end)
