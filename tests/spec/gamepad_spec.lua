local H = require("tests.spec.helpers")

describe("Gamepad", function()
    local ns, G
    local function press(button) G:OnButtonDown(button); G:OnButtonUp(button) end
    before_each(function()
        ns = H.Load({ state = { gamepadEnabled = true, gamepadDevice = 0, talents = { 0, 0, 51 } } })
        G = ns.Gamepad
    end)

    it("modes: AUTO follows the last input device, NATIVE always, OFF never", function()
        G.active = false
        assert.is_false(G:IsVisualActive())
        WoWMock.FireEvent("GAME_PAD_ACTIVE_CHANGED", true)
        assert.is_true(G:IsVisualActive())
        ns.SettingsView.Set("controller.mode", "OFF")
        assert.is_false(G:IsVisualActive())
        assert.is_false(G:OwnsInput())
        ns.SettingsView.Set("controller.mode", "NATIVE")
        WoWMock.FireEvent("GAME_PAD_ACTIVE_CHANGED", false)
        assert.is_true(G:IsVisualActive())
        ns.SettingsView.Set("controller.mode", "CONSOLEPORT") -- not loaded → behaves like NATIVE
        assert.equal("NATIVE", G:GetMode())
    end)

    it("attaches the main window for gamepad buttons and detaches on close", function()
        ns.char.onboarded = true
        ns.UI:Show()
        local f = ns.UI:GetFrame()
        assert.is_true(f.gamepadButton)
        assert.is_true(G:IsAttached(f))
        f:RunScript("OnGamePadButtonDown", "PADRSHOULDER")
        assert.equal("ALTS", f.currentTab)
        ns.UI:Hide()
        assert.is_false(f.gamepadButton)
    end)

    it("defers input changes in combat until combat ends", function()
        ns.char.onboarded = true
        WoWMock.state.inCombat = true
        ns.UI:Show()
        local f = ns.UI:GetFrame()
        assert.is_nil(f.gamepadButton)
        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        assert.is_true(f.gamepadButton)
    end)

    it("D-pad repeats after 0.35 s every 0.08 s while held", function()
        ns.char.onboarded = true
        ns.UI:Show("SETTINGS")
        WoWMock.FireEvent("GAME_PAD_ACTIVE_CHANGED", true)
        local count = 0
        local orig = ns.FocusManager.HandleButton
        ns.FocusManager.HandleButton = function(fm, b) if b == "PADDDOWN" then count = count + 1 end return orig(fm, b) end
        G:OnButtonDown("PADDDOWN")
        G.repeater:RunScript("OnUpdate", 0.3)
        assert.equal(1, count)
        G.repeater:RunScript("OnUpdate", 0.05 + 0.08 * 2)
        assert.equal(4, count)
        G:OnButtonUp("PADDDOWN")
        G.repeater:RunScript("OnUpdate", 1)
        assert.equal(4, count)
        ns.FocusManager.HandleButton = orig
    end)

    it("glyphs: text fallback per style; PlayStation names", function()
        assert.equal("[A]", G:GetGlyph("PAD1"))
        ns.db.global.controller.glyphs = "PLAYSTATION"
        assert.equal("[Cross]", G:GetGlyph("PAD1"))
        assert.equal("[Up]", G:GetGlyph("PADDUP"))
        ns.db.global.controller.glyphs = "TEXT"
        assert.equal("[B]", G:GetGlyph("PAD2"))
    end)

    it("vibration only when enabled in the settings", function()
        assert.is_false(G:Rumble())
        ns.db.global.controller.vibration = true
        assert.is_true(G:Rumble())
        assert.same({ "Low", 0.4 }, WoWMock.lastVibration)
    end)

    it("mouse use hides the focus visuals in AUTO", function()
        WoWMock.FireEvent("GAME_PAD_ACTIVE_CHANGED", true)
        G:OnMouseUsed()
        assert.is_false(G:IsVisualActive())
    end)

    it("acceptance: controller-only walkthrough", function()
        -- open via key binding → onboarding first (fresh character)
        BisJourney_Toggle()
        WoWMock.FireEvent("GAME_PAD_ACTIVE_CHANGED", true)
        assert.is_true(ns.Onboarding:IsShown())
        press("PAD1") -- "Next" has the default focus
        for _ = 1, 10 do
            if ns.Onboarding:IsShown() then press("PADFORWARD") end
        end
        assert.is_true(ns.char.onboarded)
        assert.is_false(ns.Onboarding:IsShown())
        -- main window: browse every tab
        BisJourney_Toggle()
        if not ns.UI:IsShown() then BisJourney_Toggle() end
        assert.is_true(ns.UI:IsShown())
        local f = ns.UI:GetFrame()
        f:RunScript("OnGamePadButtonDown", "PADLSHOULDER")
        local seen = {}
        for _ = 1, #ns.UI.TABS do
            press("PADRSHOULDER")
            WoWMock.Advance(0.2)
            seen[f.currentTab] = true
        end
        for _, key in ipairs(ns.UI.TABS) do assert.is_true(seen[key]) end
        -- paperdoll: focus an item, open detail (A), toggle obtained (X), pin (Y), back (B)
        ns.UI:Show("PAPERDOLL")
        WoWMock.Advance(0.2)
        local fm = ns.FocusManager
        local item = ns.UI:GetView("PAPERDOLL").rows.HEAD.entries[1]
        fm:SetFocus(item)
        press("PAD3")
        assert.is_true(ns.Inventory:IsObtained(item.itemId))
        press("PAD4")
        assert.is_true(ns.Planner:IsPinned({ type = "ITEM", id = item.itemId }))
        press("PAD1")
        assert.is_true(ns.UI.detail:IsOpen())
        press("PAD2")
        assert.is_false(ns.UI.detail:IsOpen())
        -- change build (RT) and phase (selector focus + right)
        local before = ns.Builds:GetActive()
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        press("PADRTRIGGER")
        assert.are_not.equal(before, ns.Builds:GetActive())
        fm:SetFocus(f.header.phase.value)
        local phaseBefore = ns.Builds:GetPhase()
        press("PADDRIGHT")
        assert.are_not.equal(phaseBefore, ns.Builds:GetPhase())
        -- close with B
        fm:SetFocus(item)
        press("PAD2")
        assert.is_false(ns.UI:IsShown())
        assert.equal(0, #WoWMock.errors)
    end)
end)

describe("Gamepad on the reworked views", function()
    local ns, G
    local function press(button) G:OnButtonDown(button); G:OnButtonUp(button) end
    before_each(function()
        ns = H.Load({ state = { gamepadEnabled = true, gamepadDevice = 0 }, char = { onboarded = true } })
        G = ns.Gamepad
        ns.SettingsView.Set("controller.mode", "NATIVE")
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    it("A expands a folded section, hints name what A does, X on a row without a map does nothing", function()
        ns.UI:Show("JOURNEY")
        WoWMock.Advance(0.5)
        local V = ns.UI:GetView("JOURNEY")
        local sec = V.lb:FindKey("section:OTHER")
        ns.FocusManager:SetFocus(sec)
        assert.equal(ns.L["HINT_EXPAND"], V:GetHints(sec)[1].label)
        press("PAD1")
        assert.is_true(V.state.open.OTHER)
        assert.equal("section:OTHER", ns.FocusManager:GetFocus().bjKey) -- focus kept by key after refresh
        local row = V.rb:FindKey("route:DO")
        ns.FocusManager:SetFocus(row)
        press("PAD3")
        assert.is_nil(ns.char.routeDone and ns.char.routeDone.DO)
        V.state.open = {}
    end)

    it("the opacity slider steps with the d-pad", function()
        ns.UI:Show("SETTINGS")
        local c
        for _, ctl in ipairs(ns.UI:GetView("SETTINGS").controls) do
            if ctl.def and ctl.def.type == "slider" then c = ctl end
        end
        ns.FocusManager:SetFocus(c.slider)
        press("PADDLEFT")
        assert.equal(95, ns.db.global.ui.backgroundOpacity)
        press("PADDRIGHT")
        assert.equal(100, ns.db.global.ui.backgroundOpacity)
        assert.equal(0, #WoWMock.errors)
    end)
end)

describe("ConsolePort bridge", function()
    it("registers frames and disables native focus handling when ConsolePort is present", function()
        local ns = H.Load({ state = { gamepadEnabled = true, gamepadDevice = 0 }, char = { onboarded = true } })
        local added = {}
        _G.ConsolePort = { AddInterfaceCursorFrame = function(_, f) added[#added + 1] = f end }
        ns.UI:Show()
        assert.equal(ns.UI:GetFrame(), added[1])
        assert.is_true(ns.ConsolePort:IsActive())
        assert.is_false(ns.Gamepad:IsVisualActive())
        assert.is_false(ns.Gamepad:OwnsInput())
        ns.SettingsView.Set("controller.mode", "NATIVE")
        assert.is_true(ns.Gamepad:OwnsInput())
        _G.ConsolePort = nil
    end)
end)
