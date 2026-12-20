local H = require("tests.spec.helpers")

describe("Paperdoll view and item detail", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.UI:Show("PAPERDOLL")
        WoWMock.Advance(0.6)
    end)

    local function view() return ns.UI:GetView("PAPERDOLL") end

    it("shows only BiS by default; '+N' opens the Alternatives tab at the slot", function()
        local head = view().rows.HEAD
        assert.equal(900001, head.entries[1].itemId)
        assert.equal("BIS", head.entries[1].info.rank)
        assert.is_nil(head.entries[2].itemId)
        assert.is_true(head.more:IsShown())
        assert.equal("+3", head.more.label:GetText())
        assert.equal(3, head.hiddenAlts)
        head.more:Click()
        assert.equal("ALTS", ns.UI:GetFrame().currentTab)
        local alts = ns.UI:GetView("ALTS")
        assert.is_not_nil(alts.slotY.HEAD)
        assert.equal(0, #WoWMock.errors)
    end)

    it("shows slot rows with entries in rank order and a header line", function()
        ns.SettingsView.Set("ui.showAlternatives", true)
        WoWMock.Advance(0.6)
        local v = view()
        local head = v.rows.HEAD
        assert.equal(900001, head.entries[1].itemId)
        assert.equal("BIS", head.entries[1].info.rank)
        assert.equal(900004, head.entries[2].itemId)
        assert.truthy(v.headerText:GetText():find("BiS 0/9", 1, true))
        assert.equal(0, #WoWMock.errors)
    end)

    it("pending entries appear greyed and can be hidden", function()
        local chest = view().rows.CHEST
        assert.is_true(chest.entries[1].info.pending)
        ns.SettingsView.Set("ui.showPending", false)
        WoWMock.Advance(0.6)
        assert.is_nil(chest.entries[1].itemId)
        assert.is_false(chest.entries[1]:IsShown())
    end)

    it("marks the recommended next entry and updates status after obtaining", function()
        ns.SettingsView.Set("ui.showAlternatives", true)
        WoWMock.Advance(0.6)
        local head = view().rows.HEAD
        -- best value per effort: ALT gold vendor hood (90 / tier 1) beats the BiS dungeon drop (100 / tier 3)
        assert.equal(900004, head.entries[2].itemId)
        assert.is_true(head.entries[2].info.isNext)
        assert.is_false(head.entries[1].info.isNext)
        ns.Inventory:SetManual(900001, true)
        WoWMock.Advance(0.6)
        assert.equal("OWNED", head.entries[1].info.status)
    end)

    it("shows the empty state without a build", function()
        ns.Builds:SetSelection({})
        ns.UI:RequestRefresh()
        WoWMock.Advance(0.6)
        assert.is_true(view().empty:IsShown())
    end)

    it("item detail opens in the DETAIL context, lists sources and closes with B", function()
        ns.UI:ShowItem(900001)
        assert.is_true(ns.UI.detail:IsOpen())
        assert.equal("DETAIL", ns.FocusManager:GetContext())
        assert.is_true(#ns.UI.detail.SortedSources(900001) >= 1)
        ns.FocusManager:HandleButton("PAD2")
        assert.is_false(ns.UI.detail:IsOpen())
        assert.equal("MAIN", ns.FocusManager:GetContext())
        assert.is_true(ns.UI:IsShown())
        assert.equal(0, #WoWMock.errors)
    end)

    it("slot panel lists entries; an item opened from it returns to the slot on B", function()
        ns.UI:OpenSlotPanel("HEAD")
        assert.equal("slot", ns.UI.detail.state.mode)
        ns.UI:OpenDetail(900004)
        assert.equal("item", ns.UI.detail.state.mode)
        ns.FocusManager:HandleButton("PAD2")
        assert.equal("slot", ns.UI.detail.state.mode)
        ns.FocusManager:HandleButton("PAD2")
        assert.is_false(ns.UI.detail:IsOpen())
    end)

    it("renders every fixture item without errors (all source types, unknown ids)", function()
        for id = 900001, 900093 do
            if ns.DataAPI:GetItem(id) then
                ns.UI:OpenDetail(id)
            end
        end
        assert.equal(0, #WoWMock.errors)
    end)

    it("detail toggles obtained via its action button", function()
        ns.UI:OpenDetail(900001)
        local fm = ns.FocusManager
        local found
        for _, w in ipairs(fm:GetCandidates()) do
            if w.label and w.label:GetText() == ns.L["BTN_MARK_OBTAINED"] then found = w end
        end
        assert.is_table(found)
        found:RunScript("OnClick", "LeftButton")
        assert.is_true(ns.Inventory:IsObtained(900001))
    end)
end)

describe("Format", function()
    local ns
    before_each(function() ns = H.Load() end)

    it("formats every fixture source type", function()
        for id = 900001, 900093 do
            for _, src in ipairs(ns.DataAPI:GetSources(id)) do
                local s = ns.Format.SourceLine(src)
                assert.is_string(s)
                assert.is_true(#s > 0)
            end
        end
    end)

    it("formats costs and requirements", function()
        assert.equal("12g", ns.Format.Cost({ { currency = "GOLD", amount = 12 } }))
        local reqs = ns.Format.Requirements({ level = 1, profession = { profession = "TAILORING", skill = 300 } })
        assert.equal(2, #reqs)
        assert.is_true(reqs[1].met)
        assert.is_false(reqs[2].met)
    end)
end)
