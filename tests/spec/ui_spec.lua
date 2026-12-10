local H = require("tests.spec.helpers")

describe("Main window shell", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
    end)

    it("opens via /bis, key binding and addon compartment and closes again", function()
        SlashCmdList.BISJOURNEY("")
        assert.is_true(ns.UI:IsShown())
        BisJourney_Toggle()
        assert.is_false(ns.UI:IsShown())
        BisJourney_OnAddonCompartmentClick()
        assert.is_true(ns.UI:IsShown())
        assert.equal(0, #WoWMock.errors)
    end)

    it("is closable with ESC (UISpecialFrames) and B", function()
        ns.UI:Show()
        local found = false
        for _, n in ipairs(UISpecialFrames) do
            if n == "BisJourneyMainFrame" then found = true end
        end
        assert.is_true(found)
        ns.FocusManager:HandleButton("PAD2")
        assert.is_false(ns.UI:IsShown())
    end)

    it("switches tabs with LB/RB and remembers the last tab", function()
        ns.UI:Show("PAPERDOLL")
        ns.FocusManager:HandleButton("PADRSHOULDER")
        assert.equal("LOOT", ns.db.global.ui.lastTab)
        ns.FocusManager:HandleButton("PADLSHOULDER")
        ns.FocusManager:HandleButton("PADLSHOULDER")
        assert.equal("SETTINGS", ns.db.global.ui.lastTab)
        ns.UI:Hide()
        ns.UI:Show()
        assert.equal("SETTINGS", ns.UI:GetFrame().currentTab)
    end)

    it("settings persist across a reload", function()
        ns.UI:Show("SETTINGS")
        ns.SettingsView.Set("popups.duration", 20)
        ns.SettingsView.Set("ui.scale", 1.2)
        local saved = BisJourneyDB
        local ns2 = H.Load({ db = saved })
        assert.equal(20, ns2.db.global.popups.duration)
        assert.equal(1.2, ns2.db.global.ui.scale)
    end)

    it("minimap fallback button toggles the window and can be hidden", function()
        local b = _G.BisJourneyMinimapButton
        assert.is_table(b)
        b:RunScript("OnClick", "LeftButton")
        assert.is_true(ns.UI:IsShown())
        ns.SettingsView.Set("minimap.hide", true)
        assert.is_false(b:IsShown())
    end)

    it("addon icon is the journey map everywhere (TOC, minimap/broker, macro)", function()
        local icon = ns.Theme.textures.ICON
        assert.equal("Interface\\Icons\\" .. ns.Theme.textures.ICON_NAME, icon)
        local f = assert(io.open("BisJourney/BisJourney.toc", "r"))
        local toc = f:read("*a")
        f:close()
        assert.equal(icon, toc:match("## IconTexture: ([^\r\n]+)"))
        assert.falsy(icon:find("Book", 1, true))
    end)

    it("settings controls build without errors and toggles cycle", function()
        ns.UI:Show("SETTINGS")
        local view = ns.SettingsView
        assert.is_true(#view.controls > 20)
        local toggle
        for _, c in ipairs(view.controls) do
            if c.def.path == "tooltip.enabled" then toggle = c end
        end
        toggle:Cycle(1)
        assert.is_false(ns.db.global.tooltip.enabled)
        assert.equal(0, #WoWMock.errors)
    end)

    it("keyboard navigation setting drives focus with arrow keys", function()
        ns.db.global.controller.keyboardNav = true
        ns.UI:Show("SETTINGS")
        local f = ns.UI:GetFrame()
        f:RunScript("OnKeyDown", "DOWN")
        assert.is_not_nil(ns.FocusManager:GetFocus())
        f:RunScript("OnKeyDown", "TAB")
        assert.equal("PAPERDOLL", ns.db.global.ui.lastTab)
    end)
end)
