local H = require("tests.spec.helpers")

describe("Onboarding", function()
    local ns, O
    before_each(function()
        ns = H.Load({ state = { talents = { 0, 0, 51 } } })
        O = ns.Onboarding
    end)

    it("appears automatically ~5 s after the first login", function()
        assert.is_false(O:IsShown())
        WoWMock.Advance(5)
        assert.is_true(O:IsShown())
        assert.equal(0, #WoWMock.errors)
    end)

    it("is postponed in combat or inside an instance with a chat hint", function()
        WoWMock.state.instance = { name = "Fake Keep", instanceId = 990001 }
        WoWMock.Advance(5)
        assert.is_false(O:IsShown())
        assert.matches("setup will open", WoWMock.printed[#WoWMock.printed], 1, true)
    end)

    it("pre-checks the detected build, class fixed; finishing applies selection", function()
        O:Show()
        local st = O:GetState()
        assert.is_true(st.builds.SHAMAN_RESTORATION)
        O:Next() -- builds
        st.builds.SHAMAN_ELEMENTAL = true
        assert.same({ "WELCOME", "BUILDS", "DUALSPEC", "PHASE", "PREFS" }, O.Steps())
        O:Next() -- dual spec
        st.groups[2] = "SHAMAN_ELEMENTAL"
        O:Next() -- phase
        st.phase = "RAID_P1"
        O:Next() -- prefs
        st.minimap = false
        O:Next() -- finish
        assert.is_false(O:IsShown())
        assert.is_true(ns.char.onboarded)
        assert.same({ "SHAMAN_ELEMENTAL", "SHAMAN_RESTORATION" }, ns.Builds:GetSelected())
        assert.equal("SHAMAN_RESTORATION", ns.Builds:GetActive())
        assert.equal("RAID_P1", ns.Builds:GetPhase())
        assert.equal("SHAMAN_ELEMENTAL", ns.char.talentGroupBuilds[2])
        assert.is_true(ns.db.global.minimap.hide)
        assert.is_true(ns.UI:IsShown())
    end)

    it("skip applies defaults", function()
        O:Show()
        O:Skip()
        assert.is_true(ns.char.onboarded)
        assert.same({ "SHAMAN_RESTORATION" }, ns.Builds:GetSelected())
    end)

    it("zero builds are allowed", function()
        O:Show()
        O:GetState().builds = {}
        for _ = 1, 6 do if O:IsShown() then O:Next() end end
        assert.is_true(ns.char.onboarded)
        assert.same({}, ns.Builds:GetSelected())
    end)

    it("opening the window before onboarding shows the wizard instead", function()
        SlashCmdList.BISJOURNEY("")
        assert.is_true(O:IsShown())
        assert.is_false(ns.UI:IsShown())
        O:Close()
        SlashCmdList.BISJOURNEY("")
        assert.is_true(ns.UI:IsShown()) -- dismissed for this session
    end)

    it("controller step and macro creation when a gamepad is enabled", function()
        WoWMock.state.gamepadEnabled = true
        O:Show()
        local steps = O.Steps()
        assert.equal("CONTROLLER", steps[#steps])
        local ok = O:CreateMacro()
        assert.is_true(ok)
        WoWMock.state.inCombat = true
        local ok2, reason = O:CreateMacro()
        assert.is_false(ok2)
        assert.equal("COMBAT", reason)
    end)

    it("controller B on the first step closes; back navigates", function()
        ns.FocusManager.forceActive = true
        O:Show()
        O:Next()
        ns.FocusManager:HandleButton("PAD2")
        assert.equal(1, O:GetState().step)
        ns.FocusManager:HandleButton("PAD2")
        assert.is_false(O:IsShown())
    end)
end)
