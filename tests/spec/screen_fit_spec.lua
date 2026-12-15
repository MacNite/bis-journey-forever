-- Small / low-resolution screens (Steam Deck 1280×800, large UI scale): windows, popups and rows stay
-- inside the screen and inside their panels.
local H = require("tests.spec.helpers")

describe("Screen fit", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
    end)

    it("FitScale keeps the wanted scale when it fits and shrinks otherwise", function()
        UIParent.width, UIParent.height = 1920, 1080
        assert.equal(1, ns.Theme.FitScale(900, 620, 1))
        assert.equal(1.2, ns.Theme.FitScale(900, 620, 1.2))
        UIParent.width, UIParent.height = 1024, 600
        local s = ns.Theme.FitScale(900, 620, 1)
        assert.is_true(s < 1)
        assert.is_true(620 * s <= 600 - 2 * ns.Theme.SCREEN_MARGIN + 0.001)
        assert.is_true(900 * s <= 1024 - 2 * ns.Theme.SCREEN_MARGIN + 0.001)
        -- unknown screen size: wanted scale
        UIParent.width, UIParent.height = 0, 0
        assert.equal(0.9, ns.Theme.FitScale(900, 620, 0.9))
        UIParent.width, UIParent.height = 1920, 1080
    end)

    it("scales the main window down on a small screen, also with a large scale setting", function()
        UIParent.width, UIParent.height = 1024, 600
        ns.db.global.ui.scale = 1.4
        ns.UI:Show()
        local f = ns.UI:GetFrame()
        local s = f:GetScale()
        assert.is_true(s < 1)
        assert.is_true(f:GetHeight() * s <= 600)
        assert.is_true(f:GetWidth() * s <= 1024)
        -- back on a big screen the setting applies again
        UIParent.width, UIParent.height = 1920, 1080
        ns.UI:Hide()
        ns.UI:Show()
        assert.equal(1.4, f:GetScale())
    end)

    it("fits the onboarding and export dialogs to a small screen", function()
        UIParent.width, UIParent.height = 800, 450
        ns.Onboarding:Show(true)
        local o = _G.BisJourneyOnboarding
        assert.is_true(o:GetHeight() * o:GetScale() <= 450)
        ns.Onboarding:Close()
        ns.ExportUI:ShowExport("PROFILE")
        local e = ns.ExportUI:GetFrame()
        assert.is_true(e:GetHeight() * e:GetScale() <= 450)
        ns.ExportUI:Hide()
        UIParent.width, UIParent.height = 1920, 1080
    end)

    it("opens popup lists upwards near the bottom of the screen and limits the rows", function()
        local values = {}
        for i = 1, 10 do
            values[i] = { value = i, text = "Value " .. i }
        end
        local anchor = CreateFrame("Frame", nil, UIParent)
        anchor:SetSize(200, 32)
        -- near the bottom: not enough room below → opens above with all rows
        anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 40)
        local popup = ns.Widgets.OpenPopupList(anchor, values, 1, function() end)
        local point, rel, relPoint = popup:GetPoint(1)
        assert.equal("BOTTOMLEFT", point)
        assert.equal(anchor, rel)
        assert.equal("TOPLEFT", relPoint)
        assert.equal(10, popup.count)
        ns.Widgets.ClosePopupList()
        -- near the top: opens below as before
        anchor:ClearAllPoints()
        anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 900)
        popup = ns.Widgets.OpenPopupList(anchor, values, 1, function() end)
        assert.equal("TOPLEFT", (popup:GetPoint(1)))
        assert.equal(10, popup.count)
        ns.Widgets.ClosePopupList()
        -- short screen: fewer rows (scrollable) instead of running off the screen
        UIParent.width, UIParent.height = 1024, 260
        anchor:ClearAllPoints()
        anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 150)
        popup = ns.Widgets.OpenPopupList(anchor, values, 1, function() end)
        assert.is_true(popup.count < 10)
        assert.is_true(popup:GetHeight() <= 150)
        ns.Widgets.ClosePopupList()
        UIParent.width, UIParent.height = 1920, 1080
    end)

    it("loot browser filter bar fits inside the window", function()
        ns.UI:Show("LOOT")
        local view = ns.UI:GetView("LOOT")
        local cls = view.filters.browseClass
        local bar = cls:GetParent()
        local _, _, _, x = cls:GetPoint(1)
        assert.is_true(x + cls:GetWidth() <= bar:GetWidth())
        for _, key in ipairs({ "relevantOnly", "includeAlts", "hideOtherFaction", "hideAH" }) do
            local t = view.filters[key]
            local _, _, _, tx = t:GetPoint(1)
            assert.is_true(tx + t:GetWidth() <= x, key)
            assert.is_nil(t.left) -- compact toggle: no arrow buttons
        end
        -- compact toggles still toggle
        local before = ns.db.global.browser.relevantOnly
        view.filters.relevantOnly.value:Click()
        assert.are_not.equal(before, ns.db.global.browser.relevantOnly)
        assert.equal(0, #WoWMock.errors)
    end)

    it("paperdoll rows (with the +N button) stay inside the view and do not overlap", function()
        ns.UI:Show("PAPERDOLL")
        local view = ns.UI:GetView("PAPERDOLL")
        local parentW = view.parent:GetWidth()
        local pad = ns.Theme.sizes.pad
        for slot, row in pairs(view.rows) do
            local more = row.more
            local _, _, _, mx = more:GetPoint(1)
            assert.is_true(mx + more:GetWidth() <= row:GetWidth(), slot .. ": +N button outside its row")
        end
        local left, right = view.rows.HEAD, view.rows.FINGER
        assert.is_true(left:GetWidth() + 150 + right:GetWidth() + 2 * pad <= parentW)
        local main, off, ranged = view.rows.MAIN_HAND, view.rows.OFF_HAND, view.rows.RANGED
        local _, _, _, x1 = main:GetPoint(1)
        local _, _, _, x2 = off:GetPoint(1)
        local _, _, _, x3 = ranged:GetPoint(1)
        assert.is_true(x1 + main:GetWidth() <= x2)
        assert.is_true(x2 + off:GetWidth() <= x3)
        assert.is_true(x3 + ranged:GetWidth() <= parentW - pad + 0.001)
    end)

    it("switching tabs via Show(tab) while open hides the previous view", function()
        ns.UI:Show("PAPERDOLL")
        local paperdoll = ns.UI:GetView("PAPERDOLL")
        assert.is_true(paperdoll.frame:IsShown())
        ns.UI:Show("JOURNEY")
        assert.is_false(paperdoll.frame:IsShown())
        assert.is_true(ns.UI:GetView("JOURNEY").frame:IsShown())
    end)

    it("hint bar hides hints that would run past the window edge", function()
        local bar = ns.Widgets.CreateHintBar(UIParent)
        bar:SetWidth(300)
        local hints = {}
        for i = 1, 6 do
            hints[i] = { button = "PAD1", label = "Hint " .. i }
        end
        bar:SetStatus("v1.0 · data abc")
        bar:SetHints(hints)
        local used, shown = 0, 0
        for i, fs in ipairs(bar.items) do
            if fs:IsShown() then
                shown = shown + 1
                used = used + (i > 1 and 16 or 0) + fs:GetStringWidth()
            end
        end
        assert.is_true(shown >= 1 and shown < 6)
        assert.is_true(used + bar.status:GetStringWidth() + 16 <= 300)
    end)
end)
