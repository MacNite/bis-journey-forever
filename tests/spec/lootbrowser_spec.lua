local H = require("tests.spec.helpers")

describe("Loot browser", function()
    local ns, V
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.UI:Show("LOOT")
        WoWMock.Advance(0.5)
        V = ns.UI:GetView("LOOT")
    end)

    it("relevance: own build entries and best rank", function()
        local r = V.Relevance(900001)
        assert.equal(1, #r.mine)
        assert.equal("BIS", r.bestRank)
        assert.is_true((V.Passes(900001)))
    end)

    it("every category builds its source list without errors, relevant and unfiltered", function()
        for _, relevant in ipairs({ true, false }) do
            ns.db.global.browser.relevantOnly = relevant
            for _, cat in ipairs(V.CATEGORIES) do
                V:SelectCategory(cat)
                for _, src in ipairs(V.sources) do
                    if src.kind ~= "header" then
                        V:SelectSource(src)
                    end
                end
            end
        end
        assert.equal(0, #WoWMock.errors)
    end)

    it("instance rows expand to bosses (in kill order) with counters", function()
        ns.db.global.browser.relevantOnly = false
        V:SelectCategory("DUNGEONS")
        local found
        for _, s in ipairs(V.sources) do
            if s.kind == "instance" and s.key == "FAKE_DUNGEON" then found = s end
        end
        assert.is_table(found)
        assert.is_true(found.total > 0)
        local bosses = 0
        for _, s in ipairs(V.sources) do
            if s.kind == "boss" and s.inst == "FAKE_DUNGEON" then bosses = bosses + 1 end
        end
        assert.is_true(bosses > 0)
        assert.truthy(V.CounterText(found):find("for you", 1, true))
    end)

    it("relevant-only hides items of no selected build; browse class shows another class", function()
        ns.Builds:SetSelection({ "PALADIN_HOLY" })
        ns.db.global.browser.includeAlts = false
        ns.db.global.browser.relevantOnly = true
        assert.is_false((V.Passes(900004)))
        assert.is_true((V.Passes(900041)))
        ns.db.global.browser.browseClass = "SHAMAN"
        assert.is_true((V.Passes(900004)))
        ns.db.global.browser.relevantOnly = false
        assert.is_true((V.Passes(900093)))
    end)

    it("ShowItem jumps to the item's first source", function()
        assert.is_true(V:ShowItem(900001))
        local found = false
        for _, r in ipairs(V.itemRows) do
            if r.id == 900001 then found = true end
        end
        assert.is_true(found)
    end)

    it("is controller navigable across the three columns", function()
        local fm = ns.FocusManager
        fm.forceActive = true
        fm:FocusDefault()
        assert.is_table(fm:GetFocus())
        fm:Move("left")
        fm:Move("left")
        fm:Move("down")
        assert.is_table(fm:GetFocus())
        fm:Activate("PAD1")
        assert.equal(0, #WoWMock.errors)
    end)
end)
