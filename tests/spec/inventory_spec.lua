local H = require("tests.spec.helpers")

describe("Inventory", function()
    local ns, Inv
    before_each(function()
        ns = H.Load()
        Inv = ns.Inventory
        WoWMock.Advance(3) -- initial login scan
    end)

    it("detects equipped, bag and bank items", function()
        WoWMock.state.equipped[1] = 900001
        WoWMock.state.bags[0] = { [3] = 900002 }
        local log = H.RecordMessages(ns, "BJ_INVENTORY_CHANGED")
        Inv:Scan()
        assert.equal("EQUIPPED", ns.char.owned[900001])
        assert.equal("BAGS", ns.char.owned[900002])
        assert.equal(1, #log)
        assert.same({ 900001, 900002 }, log[1].args[1])
        WoWMock.state.bags[-1] = { [1] = 900003 }
        WoWMock.FireEvent("BANKFRAME_OPENED")
        WoWMock.Advance(1)
        assert.equal("BANK", ns.char.owned[900003])
        WoWMock.FireEvent("BANKFRAME_CLOSED")
        WoWMock.state.bags[-1] = nil
        Inv:Scan()
        assert.equal("BANK", ns.char.owned[900003]) -- persists until next bank visit
    end)

    it("ignores untracked items and fires only on change", function()
        WoWMock.state.bags[0] = { [1] = 12345 }
        local log = H.RecordMessages(ns, "BJ_INVENTORY_CHANGED")
        Inv:Scan()
        Inv:Scan()
        assert.is_nil(ns.char.owned[12345])
        assert.equal(0, #log)
    end)

    it("manual override wins over scans and toggle cleans up", function()
        WoWMock.state.bags[0] = { [1] = 900002 }
        Inv:Scan()
        assert.is_true(Inv:IsObtained(900002))
        Inv:ToggleManual(900002)
        assert.is_false(Inv:IsObtained(900002))
        assert.is_false(ns.char.manual[900002])
        Inv:ToggleManual(900002)
        assert.is_nil(ns.char.manual[900002])
        assert.is_true(Inv:IsObtained(900002))
        Inv:ToggleManual(900003)
        assert.is_true(Inv:IsObtained(900003))
        assert.equal("OWNED", Inv:GetStatus(900003))
    end)

    it("throttles scan requests and queues them in combat", function()
        local n = 0
        local orig = Inv.Scan
        Inv.Scan = function(...) n = n + 1; return orig(...) end
        WoWMock.FireEvent("BAG_UPDATE_DELAYED")
        WoWMock.FireEvent("BAG_UPDATE_DELAYED")
        WoWMock.FireEvent("PLAYER_EQUIPMENT_CHANGED")
        WoWMock.Advance(0.6)
        assert.equal(1, n)
        WoWMock.state.inCombat = true
        WoWMock.FireEvent("BAG_UPDATE_DELAYED")
        WoWMock.Advance(0.6)
        assert.equal(1, n)
        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        WoWMock.Advance(0.6)
        assert.equal(2, n)
    end)

    it("equipped per slot and alt snapshots", function()
        WoWMock.state.equipped[11] = 900010
        WoWMock.state.equipped[12] = 900011
        Inv:Scan()
        assert.same({ 900010, 900011 }, Inv:GetEquippedInSlot("FINGER"))
        ns.db.chars["Alt-MockRealm"] = { class = "PALADIN", builds = {}, owned = { [900001] = "BAGS" }, manual = {}, equipped = { [1] = 900001 } }
        assert.same({ 900001 }, Inv:GetEquippedInSlot("HEAD", "Alt-MockRealm"))
        assert.is_true(Inv:IsObtained(900001, "Alt-MockRealm"))
        local where = Inv:WhereElse(900001)
        assert.equal("Alt-MockRealm", where[1].charKey)
    end)

    it("counts reagents including bank", function()
        WoWMock.state.itemCounts[900092] = { bags = 2, bank = 5 }
        assert.equal(7, Inv:GetCount(900092))
    end)
end)

describe("Professions / Reputation / Currency", function()
    local ns
    before_each(function()
        ns = H.Load({ state = { professions = { { name = "Leatherworking", rank = 300, skillLine = 165 } } } })
    end)

    it("snapshots profession skills", function()
        assert.equal(300, ns.Professions:Get("LEATHERWORKING"))
        assert.is_true(ns.Professions:Has("LEATHERWORKING", 300))
        assert.is_false(ns.Professions:Has("LEATHERWORKING", 301))
        assert.is_nil(ns.Professions:Get("TAILORING"))
        WoWMock.state.professions[2] = { name = "Tailoring", rank = 150, skillLine = 197 }
        local log = H.RecordMessages(ns, "BJ_PROFESSIONS_CHANGED")
        WoWMock.FireEvent("SKILL_LINES_CHANGED")
        WoWMock.Advance(1)
        assert.equal(150, ns.Professions:Get("TAILORING"))
        assert.equal(1, #log)
    end)

    it("reads reputation standings; unknown faction ids give nil", function()
        WoWMock.state.factions[990701] = { reaction = 6, current = 100 }
        assert.equal(6, ns.Reputation:Get("FAKE_FACTION").standing)
        assert.is_true(ns.Reputation:Meets("FAKE_FACTION", "HONORED"))
        assert.is_false(ns.Reputation:Meets("FAKE_FACTION", "REVERED"))
        assert.is_nil(ns.Reputation:Get("UNKNOWN_FACTION"))
        assert.is_nil(ns.Reputation:Meets("UNKNOWN_FACTION", "HONORED"))
        ns.Reputation:Snapshot()
        assert.equal(6, ns.char.reputations.FAKE_FACTION.standing)
    end)

    it("currency amounts and needed totals", function()
        WoWMock.state.currencies[990801] = 12
        assert.equal(12, ns.Currency:Get("FAKE_TOKEN"))
        assert.is_nil(ns.Currency:Get("FAKE_REALS"))
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        local total, items = ns.Currency:GetNeeded("FAKE_TOKEN")
        assert.equal(30, total)
        assert.same({ 900011 }, items)
        ns.Inventory:SetManual(900011, true)
        assert.equal(0, (ns.Currency:GetNeeded("FAKE_TOKEN")))
        local keys = ns.Currency:GetRelevantKeys()
        assert.same({ "FAKE_COIN", "FAKE_REALS", "FAKE_TOKEN", "GOLD" }, keys)
    end)
end)
