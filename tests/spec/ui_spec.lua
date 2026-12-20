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
        assert.equal("ALTS", ns.db.global.ui.lastTab)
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

describe("Background opacity", function()
    local function near(a, b) return math.abs(a - b) < 1e-6 end
    local function windowAlpha(ns)
        local c = ns.UI:GetFrame().backdropColor
        return c and c[4]
    end
    local function slider(ns)
        for _, c in ipairs(ns.UI:GetView("SETTINGS").controls) do
            if c.def and c.def.type == "slider" then return c end
        end
    end

    it("defaults to 100 % and keeps the skins' own alpha", function()
        local ns = H.Load({ char = { onboarded = true } })
        ns.UI:Show("SETTINGS")
        assert.equal(100, ns.db.global.ui.backgroundOpacity)
        assert.is_true(near(0.95, windowAlpha(ns))) -- Classic
        ns.Theme.SetSkin("MODERN")
        assert.is_true(near(0.92, windowAlpha(ns)))
        assert.equal(0, #WoWMock.errors)
    end)

    it("clamps and snaps; invalid values use 100 %", function()
        local ns = H.Load({ char = { onboarded = true } })
        local T = ns.Theme
        assert.equal(40, T.ClampOpacity(10))
        assert.equal(100, T.ClampOpacity(250))
        assert.equal(60, T.ClampOpacity(62))
        assert.equal(65, T.ClampOpacity(63))
        assert.equal(100, T.ClampOpacity("x"))
        assert.equal(100, T.ClampOpacity(0 / 0))
        ns.db.global.ui.backgroundOpacity = "junk"
        assert.equal(100, T.BackgroundOpacity())
    end)

    it("previews live while dragging and commits on release; reset returns to 100 %", function()
        local ns = H.Load({ char = { onboarded = true } })
        ns.UI:Show("SETTINGS")
        local c = slider(ns)
        assert.is_table(c)
        c.slider:RunScript("OnValueChanged", 61, true)
        assert.is_true(near(0.57, windowAlpha(ns))) -- 0.95 × 60 %
        assert.equal(100, ns.db.global.ui.backgroundOpacity) -- not written yet
        assert.equal("60 %", c.valueText:GetText())
        c.slider:RunScript("OnMouseUp")
        assert.equal(60, ns.db.global.ui.backgroundOpacity)
        assert.is_true(near(0.57, windowAlpha(ns)))
        ns.Theme.SetSkin("MODERN")
        assert.is_true(near(0.552, windowAlpha(ns))) -- 0.92 × 60 %, no cumulative fading
        ns.Theme.SetSkin("CLASSIC")
        assert.is_true(near(0.57, windowAlpha(ns)))
        assert.is_true(near(0.95, ns.Theme.RoleSpec("WINDOW").bgColor[4])) -- shared colour untouched
        c.reset:RunScript("OnClick", "LeftButton")
        assert.equal(100, ns.db.global.ui.backgroundOpacity)
        assert.is_true(near(0.95, windowAlpha(ns)))
    end)

    it("keyboard / controller steps by 5 within the bounds and refresh never writes", function()
        local ns = H.Load({ char = { onboarded = true } })
        ns.UI:Show("SETTINGS")
        local c = slider(ns)
        local log = H.RecordMessages(ns, "BJ_SETTINGS_CHANGED")
        ns.FocusManager:SetFocus(c.slider)
        ns.FocusManager:LeftRight("left")
        assert.equal(95, ns.db.global.ui.backgroundOpacity)
        ns.FocusManager:LeftRight("right")
        ns.FocusManager:LeftRight("right")
        assert.equal(100, ns.db.global.ui.backgroundOpacity) -- clamped at the top
        for _ = 1, 20 do ns.FocusManager:LeftRight("left") end
        assert.equal(40, ns.db.global.ui.backgroundOpacity)
        local writes = H.Count(log, "BJ_SETTINGS_CHANGED")
        ns.UI:GetView("SETTINGS"):Refresh()
        c:Refresh()
        assert.equal(writes, H.Count(log, "BJ_SETTINGS_CHANGED"))
        assert.equal("40 %", c.valueText:GetText())
    end)

    it("applies the saved value when the window is created (reload)", function()
        local ns = H.Load({ char = { onboarded = true }, db = { global = { ui = { backgroundOpacity = 60 } } } })
        ns.UI:Show("PAPERDOLL")
        assert.is_true(near(0.57, windowAlpha(ns)))
    end)
end)

describe("Alternatives source summary", function()
    it("shows the easiest source with a count of the others, and says when none is usable", function()
        local ns = H.Load({ char = { onboarded = true } })
        ns.UI:Show("ALTS")
        local V = ns.AlternativesView
        local text = V.SourceSummary(900001)
        assert.truthy(text:find("Fake Dungeon", 1, true) or text:find("Boss", 1, true))
        assert.equal(ns.L["DETAIL_NO_SOURCES"], V.SourceSummary(999999))
        assert.equal(ns.L["ALTS_OTHER_FACTION_ONLY"], V.SourceSummary(900100, "HORDE")) -- Alliance quest only
        assert.is_true(#V.Sources(900100, false) > 0)
    end)
end)
