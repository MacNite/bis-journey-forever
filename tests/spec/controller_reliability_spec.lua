local H = require("tests.spec.helpers")

describe("Controller reliability", function()
    local ns, fm, gp
    before_each(function()
        ns = H.Load({ state = { gamepadEnabled = true, gamepadDevice = 0 }, char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        fm, gp = ns.FocusManager, ns.Gamepad
    end)

    it("restores a registered focus when entering Sets from Alternatives", function()
        ns.UI:Show("PAPERDOLL")
        for _, tab in ipairs({ "ALTS", "SETS" }) do
            ns.UI:Show(tab)
            WoWMock.Advance(0.3)
            assert.is_true(fm:IsFocusable(fm:GetFocus()))
        end
        assert.equal(ns.UI:GetView("SETS").classSel.value, fm:GetFocus())
    end)

    it("recovers hidden focus and never runs the opposite direction handler", function()
        fm:_Reset()
        fm.forceActive = true
        local first = CreateFrame("Button", nil, UIParent)
        local second = CreateFrame("Button", nil, UIParent)
        local right = 0
        fm:Register(first, { context = "TEST", onRight = function() right = right + 1 end })
        fm:Register(second, { context = "TEST" })
        fm:PushContext("TEST", { defaultFocus = first })
        fm:HandleButton("PADDLEFT")
        assert.equal(0, right)
        first:Hide()
        fm:HandleButton("PADDRIGHT")
        assert.equal(0, right)
        assert.equal(second, fm:GetFocus())
    end)

    it("keeps top dialog focus when a background context disappears", function()
        fm:_Reset()
        fm.forceActive = true
        local first, second = CreateFrame("Button", nil, UIParent), CreateFrame("Button", nil, UIParent)
        fm:Register(first, { context = "ROOT" })
        fm:Register(second, { context = "TOP" })
        fm:PushContext("ROOT", { defaultFocus = first })
        fm:PushContext("TOP", { defaultFocus = second })
        fm:PopContext("ROOT")
        assert.equal(second, fm:GetFocus())
        assert.equal("TOP", fm:GetContext())
    end)

    it("does not claim capture after rejected APIs", function()
        local f = CreateFrame("Frame", nil, UIParent)
        f.EnableGamePadButton = function() error("unsupported") end
        f.SetScript = function() error("unsupported") end
        gp:AttachWindow(f)
        assert.is_false(gp:IsAttached(f))
        assert.is_nil(f.gamepadButton)
    end)

    it("cancels repeats when mode is disabled", function()
        ns.UI:Show("SETTINGS")
        gp:OnButtonDown("PADDDOWN")
        assert.is_true(gp.repeater:IsShown())
        ns.SettingsView.Set("controller.mode", "OFF")
        assert.is_false(gp.repeater:IsShown())
        gp.repeater:RunScript("OnUpdate", 1)
        assert.is_false(gp.repeater:IsShown())
        assert.is_false(gp:OnButtonDown("PADDDOWN"))
    end)

    it("ignores purely horizontal right-stick motion", function()
        fm:_Reset()
        fm.forceActive = true
        local f, scroll = CreateFrame("Button", nil, UIParent), 0
        fm:Register(f, { context = "TEST", scrollList = { offset = 0,
            ScrollBy = function(_, delta) scroll = scroll + delta end } })
        fm:PushContext("TEST", { defaultFocus = f })
        gp:OnStick("Right", 1, 0, 1)
        assert.equal(0, scroll)
        gp:OnStick("Right", 0, -1, 1)
        assert.equal(1, scroll)
    end)

    it("falls back to native capture when ConsolePort registration fails", function()
        _G.ConsolePort = { AddInterfaceCursorFrame = function() error("rejected") end }
        ns.UI:Show("PAPERDOLL")
        assert.is_false(ns.ConsolePort:IsActive())
        assert.is_true(gp:IsAttached(ns.UI:GetFrame()))
        _G.ConsolePort = nil
    end)

    it("queues the instance binding in combat, then focuses the complete pinned summary", function()
        WoWMock.state.inCombat = true
        WoWMock.state.instance = { name = "x", instanceId = 990001 }
        WoWMock.FireEvent("PLAYER_ENTERING_WORLD")
        BisJourney_ShowInstanceLoot()
        assert.is_false(ns.Toast:IsShown())
        assert.equal(1, #ns.Toast.queue)
        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        WoWMock.Advance(1.1)
        assert.is_true(ns.Toast:IsShown())
        assert.equal("SUMMARY", ns.Toast.current.kind)
        assert.is_true(_G.BisJourneyToast.pinned)
        assert.equal("TOAST", fm:GetContext())
    end)

    it("preserves the manual pin across boss steps and refuses steps during encounters", function()
        WoWMock.state.instance = { name = "x", instanceId = 990001 }
        WoWMock.FireEvent("PLAYER_ENTERING_WORLD")
        ns.Toast:ReopenSummary()
        ns.Toast:Step(1)
        assert.is_true(_G.BisJourneyToast.pinned)
        local boss = ns.Toast.current.bossKey
        WoWMock.FireEvent("ENCOUNTER_START", 990101, "Boss Alpha", 1, 5)
        assert.is_nil(ns.Toast:Step(1))
        assert.equal(boss, ns.Toast.current.bossKey)
    end)
end)

describe("Forever native controller arbitration", function()
    local ns, gp, active, beta
    before_each(function()
        ns = H.Load({ state = { gamepadEnabled = true, gamepadDevice = 0 }, char = { onboarded = true } })
        gp, active, beta = ns.Gamepad, nil, true
        _G.InputUtil = { IsGamepadUIEnabled = function() return beta end }
        _G.GamepadMode = { FrameControlsManager = { GetActiveFrame = function() return active end } }
    end)

    it("distinguishes the native Beta UI from raw hardware and yields to Blizzard focus", function()
        ns.UI:Show("SETTINGS")
        local f = ns.UI:GetFrame()
        assert.is_true(gp:GetStatus().hardware)
        assert.is_true(gp:GetStatus().nativeUI)
        assert.is_true(gp:IsAttached(f))
        active = CreateFrame("Frame", nil, UIParent)
        WoWMock.Advance(0.25)
        assert.is_false(gp:IsAttached(f))
        assert.is_false(gp:OnButtonDown("PAD1"))
        active:Hide()
        WoWMock.Advance(0.25)
        assert.is_true(gp:IsAttached(f))
        beta = false
        WoWMock.Advance(0.25)
        assert.is_false(gp:GetStatus().nativeUI)
        assert.is_true(gp:IsAttached(f))
    end)

    it("uses only one root and restores the previous root on dialog closure", function()
        ns.UI:Show("SETTINGS")
        local f = ns.UI:GetFrame()
        local modal = ns.Widgets.Confirm("test", function() end)
        assert.is_false(gp:IsAttached(f))
        assert.is_true(gp:IsAttached(modal))
        f:RunScript("OnGamePadButtonDown", "PAD2")
        assert.is_true(modal:IsShown())
        modal:RunScript("OnGamePadButtonDown", "PAD2")
        assert.is_false(modal:IsShown())
        assert.is_true(gp:IsAttached(f))
    end)

    it("hides captured windows on entering combat and does not reopen them", function()
        ns.UI:Show("SETTINGS")
        local f = ns.UI:GetFrame()
        local modal = ns.Widgets.Confirm("test", function() end)
        WoWMock.state.inCombat = true
        WoWMock.FireEvent("PLAYER_REGEN_DISABLED")
        assert.is_false(modal:IsShown())
        assert.is_false(f:IsShown())
        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        assert.is_false(f:IsShown())
        assert.is_false(gp:IsAttached(modal))
    end)

    it("prefers native Beta over ConsolePort in AUTO but respects explicit ConsolePort", function()
        _G.ConsolePort = { AddInterfaceCursorFrame = function() return true end }
        ns.UI:Show("SETTINGS")
        assert.is_true(gp:IsAttached(ns.UI:GetFrame()))
        ns.SettingsView.Set("controller.mode", "CONSOLEPORT")
        assert.is_false(gp:IsAttached(ns.UI:GetFrame()))
        assert.is_true(ns.ConsolePort:IsActive())
        _G.ConsolePort = nil
    end)

    it("tolerates missing or restricted native-focus APIs", function()
        _G.InputUtil = { IsGamepadUIEnabled = function() error("restricted") end }
        assert.is_nil(ns.Compat.IsNativeGamepadUIEnabled())
        _G.GamepadMode.FrameControlsManager.GetActiveFrame = function() return WoWMock.Secret() end
        assert.is_nil(ns.Compat.GetNativeGamepadFocus())
        ns.UI:Show("SETTINGS")
        assert.is_true(gp:IsAttached(ns.UI:GetFrame()))
    end)
end)

describe("Controller-only dungeon and dialog workflow", function()
    local ns, gp, fm
    before_each(function()
        ns = H.Load({ state = { gamepadEnabled = true, gamepadDevice = 0 }, char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        gp, fm = ns.Gamepad, ns.FocusManager
        ns.SettingsView.Set("controller.mode", "NATIVE")
    end)

    it("reopens the pinned boss summary, navigates items, steps bosses and returns to summary", function()
        WoWMock.state.instance = { name = "x", instanceId = 990001 }
        WoWMock.FireEvent("PLAYER_ENTERING_WORLD")
        BisJourney_ShowInstanceLoot()
        local f = _G.BisJourneyToast
        assert.is_true(f.summaryPanel:IsShown())
        assert.is_true(f.hint:IsShown())
        assert.is_true(f.pinned)
        assert.truthy(fm:GetFocus().itemId)
        f:RunScript("OnGamePadButtonDown", "PADDRIGHT")
        assert.equal("SUMMARY", ns.Toast.current.kind)
        f:RunScript("OnGamePadButtonDown", "PADRSHOULDER")
        assert.equal("BOSS", ns.Toast.current.kind)
        assert.is_false(f.summaryPanel:IsShown())
        f:RunScript("OnGamePadButtonDown", "PAD3")
        assert.is_false(f.pinned)
        f:RunScript("OnGamePadButtonDown", "PAD4")
        assert.equal("SUMMARY", ns.Toast.current.kind)
        assert.is_true(f.summaryPanel:IsShown())
        assert.is_true(f.pinned)
        fm:SetFocus(f.mine[1])
        f:RunScript("OnGamePadButtonDown", "PAD1")
        assert.is_false(f:IsShown())
        assert.is_true(ns.UI.detail:IsOpen())
        gp:OnButtonDown("PAD2")
        assert.is_false(ns.UI.detail:IsOpen())
    end)

    it("scrolls continuously with the right stick and stops at neutral or close", function()
        ns.UI:Show("SETTINGS")
        fm:_Reset()
        fm.forceActive = true
        local f, scroll = CreateFrame("Button", nil, UIParent), 0
        fm:Register(f, { context = "TEST", scrollList = { offset = 0,
            ScrollBy = function(_, delta) scroll = scroll + delta end } })
        fm:PushContext("TEST", { defaultFocus = f })
        gp:OnStick("Right", 0, -1, 1)
        assert.equal(1, scroll)
        gp.scrollRepeater:RunScript("OnUpdate", 0.1)
        assert.equal(2, scroll)
        gp:OnStick("Right", 0, 0, 0)
        gp.scrollRepeater:RunScript("OnUpdate", 0.1)
        assert.equal(2, scroll)
        gp:OnStick("Right", 0, -1, 1)
        ns.UI:Hide()
        assert.is_false(gp.scrollRepeater:IsShown())
    end)

    it("shows dialog hints and defaults confirmation to cancel", function()
        ns.UI:Show("SETTINGS")
        local modal = ns.Widgets.Confirm("test", function() error("must not confirm") end)
        assert.is_true(modal.hint:IsShown())
        assert.equal(modal.no, fm:GetFocus())
        gp:OnButtonDown("PAD2")
        assert.is_false(modal:IsShown())
        assert.equal("MAIN", fm:GetContext())
    end)

    it("requires confirmation before disabling navigation from Settings", function()
        ns.UI:Show("SETTINGS")
        local selector
        for _, control in ipairs(ns.UI:GetView("SETTINGS").controls) do
            if control.def and control.def.path == "controller.mode" then selector = control end
        end
        assert.truthy(selector)
        selector:Select("OFF")
        assert.equal("NATIVE", ns.db.global.controller.mode)
        assert.equal("CONFIRM", fm:GetContext())
        gp:OnButtonDown("PAD2")
        assert.equal("NATIVE", ns.db.global.controller.mode)
        selector:Select("OFF")
        local modal = _G.BisJourneyConfirm
        fm:SetFocus(modal.yes)
        gp:OnButtonDown("PAD1")
        assert.equal("OFF", ns.db.global.controller.mode)
        assert.is_false(gp:IsAttached(ns.UI:GetFrame()))
    end)

end)
