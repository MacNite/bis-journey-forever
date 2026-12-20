local H = require("tests.spec.helpers")

describe("Sets", function()
    local ns, S
    before_each(function()
        ns = H.Load()
        S = ns.Sets
        WoWMock.Advance(3) -- initial login scan
    end)

    it("finds the class sets and tracks their pieces for the inventory scan", function()
        local t0, t05 = S:GetClassSets("SHAMAN")
        assert.equal("T0_SHAMAN", t0.key)
        assert.equal("T05_SHAMAN", t05.key)
        assert.is_nil((S:GetClassSets("DRUID")))
        assert.is_true(ns.DataAPI:GetTrackedIds()[900103])
        WoWMock.state.bags[0] = { [1] = 900103 }
        ns.Inventory:Scan()
        local p = S:GetPieceState(t05, "HEAD")
        assert.equal(900103, p.owned)
        assert.equal("OWNED", p.status)
        assert.equal("HEALER", p.items[2].role)
        local owned, total = S:GetSetProgress(t05)
        assert.equal(1, owned)
        assert.equal(2, total)
    end)

    it("quest done via questId or any altQuestId; nil without IDs", function()
        assert.is_false(S:IsQuestDone("SET_EP_A"))
        WoWMock.state.questsDone[990411] = true
        assert.is_true(S:IsQuestDone("SET_EP_A"))
        assert.is_nil(S:IsQuestDone("SET_HC_H"))
    end)

    it("builds the questline for the player's side and points at the next step", function()
        local chain = S:GetChain("SHAMAN", "ALLIANCE")
        assert.equal(2, #chain.stages)
        local hc = chain.stages[2]
        assert.same({ "SET_SHARED_A" }, hc.steps[1].quests)
        assert.same({ "SET_PICK_1", "SET_PICK_2" }, hc.steps[2].quests)
        assert.equal("SET_HC_A", hc.turnIn)
        assert.equal(900100, hc.base[1].item)
        assert.same({ stage = 1, step = 1 }, chain.next)
        assert.is_false(hc.steps[1].done) -- detectable and open (not "unknown")

        local horde = S:GetChain("SHAMAN", "HORDE")
        assert.same({ "SET_SHARED_H" }, horde.stages[2].steps[1].quests)
        assert.equal("SET_HC_H", horde.stages[2].turnIn)
        assert.is_nil(horde.stages[2].steps[3].done) -- turn-in without questId cannot be detected
    end)

    it("a later completed step marks earlier steps and stages done", function()
        WoWMock.state.questsDone[990417] = true -- summon two (anyOf alternative)
        local chain = S:GetChain("SHAMAN", "ALLIANCE")
        assert.is_true(chain.stages[1].done)
        assert.is_true(chain.stages[2].steps[1].done)
        assert.is_true(chain.stages[2].steps[2].done)
        assert.is_falsy(chain.stages[2].done)
        assert.same({ stage = 2, step = 3 }, chain.next)
    end)

    it("prefers the version matching the role of the active build of the class", function()
        local _, t05 = S:GetClassSets("SHAMAN")
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        assert.equal(2, S:GetPreferredVariant(t05)) -- HEALER
        ns.Builds:SetSelection({ "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_ELEMENTAL")
        assert.equal(1, S:GetPreferredVariant(t05)) -- CASTER
        assert.equal(1, S:GetChain("SHAMAN", "ALLIANCE").preferred)
        ns.Builds:SetSelection({ "PALADIN_HOLY" })
        ns.Builds:SetActive("PALADIN_HOLY")
        assert.is_nil(S:GetPreferredVariant(t05)) -- no shaman build selected
    end)

    it("owning every reward piece of a stage completes it", function()
        ns.Inventory:SetManual(900104, true)
        local chain = S:GetChain("SHAMAN", "ALLIANCE")
        assert.is_true(chain.stages[1].done)
        assert.same({ stage = 2, step = 1 }, chain.next)
        WoWMock.state.questsDone[990414] = true
        chain = S:GetChain("SHAMAN", "ALLIANCE")
        assert.is_nil(chain.next)
    end)
end)
