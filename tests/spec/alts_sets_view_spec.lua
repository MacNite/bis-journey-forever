local H = require("tests.spec.helpers")

local function shownTexts(builder)
    local out = {}
    for i = 1, builder.nt or 0 do
        local fs = builder.texts[i]
        if fs:IsShown() then
            out[#out + 1] = fs:GetText() or ""
        end
    end
    return table.concat(out, "\n")
end

local function shownItems(builder)
    local ids = {}
    for _, it in ipairs(builder.items) do
        if it:IsShown() and it.itemId then
            ids[#ids + 1] = it.itemId
        end
    end
    return ids
end

describe("Alternatives view", function()
    local ns, v
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.UI:Show("ALTS")
        WoWMock.Advance(0.6)
        v = ns.UI:GetView("ALTS")
    end)

    it("lists ALT and EASY entries with sources, never the BiS itself", function()
        local ids = shownItems(v.b)
        assert.truthy(#ids > 0)
        local seen = {}
        for _, id in ipairs(ids) do seen[id] = true end
        assert.is_true(seen[900004]) -- ALT vendor hood
        assert.is_true(seen[900002]) -- EASY solo cap
        assert.is_nil(seen[900001]) -- BiS helm is only in the slot header
        local text = shownTexts(v.b)
        assert.truthy(text:find("Gold Vendor", 1, true)) -- where to get it
        assert.truthy(text:find("Solo Quest", 1, true))
        assert.equal(0, #WoWMock.errors)
    end)

    it("filters by rank and hides owned entries", function()
        v:CycleFilter() -- ALT only
        local seen = {}
        for _, id in ipairs(shownItems(v.b)) do seen[id] = true end
        assert.is_true(seen[900004])
        assert.is_nil(seen[900002])
        v:CycleFilter() -- EASY only
        seen = {}
        for _, id in ipairs(shownItems(v.b)) do seen[id] = true end
        assert.is_true(seen[900002])
        assert.is_nil(seen[900004])
        v:CycleFilter() -- back to all
        ns.Inventory:SetManual(900004, true)
        ns.AlternativesView.hideOwned = true
        v:Refresh()
        seen = {}
        for _, id in ipairs(shownItems(v.b)) do seen[id] = true end
        assert.is_nil(seen[900004])
        ns.AlternativesView.hideOwned = false
    end)

    it("ScrollToSlot resets the filter and focuses the slot's first entry with a controller", function()
        ns.AlternativesView.filter = "EASY"
        ns.FocusManager.forceActive = true
        v:ScrollToSlot("HEAD")
        assert.equal("ALL", ns.AlternativesView.filter)
        local focus = ns.FocusManager:GetFocus()
        assert.equal("HEAD", focus and focus.bjSlot)
        ns.FocusManager.forceActive = nil
    end)
end)

describe("Dungeon sets view", function()
    local ns, v
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.UI:Show("SETS")
        WoWMock.Advance(0.6)
        v = ns.UI:GetView("SETS")
    end)

    it("shows the character's class sets, variants and the questline for its faction", function()
        assert.equal("SHAMAN", v:CurrentClass())
        assert.equal("ALLIANCE", v:CurrentSide())
        local left = shownTexts(v.lb)
        assert.truthy(left:find("Base Set", 1, true))
        assert.truthy(left:find("Upgraded Set", 1, true))
        assert.truthy(left:find("Caster", 1, true))
        local ids = shownItems(v.lb)
        assert.equal(6, #ids) -- 2 Tier 0 pieces + 2 slots × 2 variants
        local right = shownTexts(v.rb)
        assert.truthy(right:find("Stage 1/2", 1, true))
        local rows = {}
        for _, btn in ipairs(v.rb.buttons) do
            if btn:IsShown() and btn.bjSetStep then rows[#rows + 1] = btn.label:GetText() end
        end
        local all = table.concat(rows, "\n")
        assert.truthy(all:find("Set Bracers A", 1, true))
        assert.truthy(all:find("Shared Step A", 1, true))
        assert.is_nil(all:find("Shared Step H", 1, true))
        assert.truthy(v.summary:GetText():find("Next:", 1, true))
        assert.equal(0, #WoWMock.errors)
    end)

    it("faction toggle switches the quests; ownership updates the progress", function()
        v:ToggleSide()
        assert.equal("HORDE", v:CurrentSide())
        local rows = {}
        for _, btn in ipairs(v.rb.buttons) do
            if btn:IsShown() and btn.bjSetStep then rows[#rows + 1] = btn.label:GetText() end
        end
        assert.truthy(table.concat(rows, "\n"):find("Shared Step H", 1, true))
        ns.SetsView.side = nil
        ns.Inventory:SetManual(900104, true)
        WoWMock.Advance(0.6)
        assert.truthy(v.summary:GetText():find("Tier 0.5: 1/2", 1, true))
    end)

    it("class selector lists only classes with sets and shows an empty state otherwise", function()
        ns.SetsView.classKey = "DRUID"
        v:Refresh()
        assert.truthy(shownTexts(v.lb):find("No dungeon set data", 1, true))
        ns.SetsView.classKey = nil
    end)
end)
