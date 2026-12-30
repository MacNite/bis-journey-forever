local H = require("tests.spec.helpers")

local function link(id) return ("|cff0070dd|Hitem:%d::::::::60:::::|h[Item]|h|r"):format(id) end

describe("InstanceTracker", function()
    local ns, IT, log
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        IT = ns.InstanceTracker
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        log = H.RecordMessages(ns, "BJ_INSTANCE_ENTERED", "BJ_INSTANCE_LEFT", "BJ_BOSS_KILLED", "BJ_NEXT_BOSS", "BJ_ENCOUNTER_STARTED")
    end)

    local function enter(inst)
        WoWMock.state.instance = inst
        WoWMock.FireEvent("PLAYER_ENTERING_WORLD")
    end

    it("detects the instance by instanceId and starts a run", function()
        enter({ name = "Whatever", instanceId = 990001 })
        assert.equal("FAKE_DUNGEON", IT:GetCurrent().instanceKey)
        assert.equal(1, H.Count(log, "BJ_INSTANCE_ENTERED"))
        assert.equal("FAKE_DUNGEON", ns.char.instanceRun.instanceKey)
    end)

    it("falls back to the localized name when the instanceId is unknown or secret", function()
        enter({ name = "Unknown Crypt", instanceId = WoWMock.Secret() })
        assert.equal("FAKE_UNKNOWN", IT:GetCurrent().instanceKey)
    end)

    it("unknown instance → no tracking, no errors", function()
        enter({ name = "Somewhere Else", instanceId = 123 })
        assert.is_nil(IT:GetCurrent())
        assert.equal(0, #WoWMock.errors)
    end)

    it("kills by encounterId mark the boss and announce the next relevant boss once", function()
        enter({ name = "x", instanceId = 990001 })
        local boss = IT:GetNextBoss()
        assert.equal("BOSS_A", boss.key)
        WoWMock.FireEvent("ENCOUNTER_START", 990101, "Boss Alpha", 1, 5)
        assert.equal(1, H.Count(log, "BJ_ENCOUNTER_STARTED"))
        WoWMock.FireEvent("ENCOUNTER_END", 990101, "Boss Alpha", 1, 5, 1)
        WoWMock.FireEvent("BOSS_KILL", 990101, "Boss Alpha")
        assert.equal(1, H.Count(log, "BJ_BOSS_KILLED"))
        assert.is_true(ns.char.instanceRun.killed.BOSS_A)
        assert.equal("BOSS_B", select(2, IT:GetNextBoss()))
        assert.equal(1, H.Count(log, "BJ_NEXT_BOSS"))
    end)

    it("failed encounters do not count; kills without encounterId match by boss name", function()
        enter({ name = "x", instanceId = 990001 })
        WoWMock.FireEvent("ENCOUNTER_END", 990101, "Boss Alpha", 1, 5, 0)
        assert.is_nil(ns.char.instanceRun.killed.BOSS_A)
        WoWMock.FireEvent("BOSS_KILL", 0, "Boss Charlie")
        assert.is_true(ns.char.instanceRun.killed.BOSS_C)
    end)

    it("secret event arguments are ignored without errors", function()
        WoWMock.state.secretValues = true
        enter({ name = "x", instanceId = 990001 })
        WoWMock.FireEvent("ENCOUNTER_END", WoWMock.Secret(), WoWMock.Secret(), 1, 5, 1)
        WoWMock.FireEvent("BOSS_KILL", WoWMock.Secret(), WoWMock.Secret())
        assert.is_nil(next(ns.char.instanceRun.killed))
        assert.equal(0, #WoWMock.errors)
    end)

    it("subzones set the wing and announce an approaching boss", function()
        enter({ name = "x", instanceId = 990001 })
        WoWMock.state.subzone = "Alpha Chamber"
        WoWMock.FireEvent("ZONE_CHANGED")
        assert.equal(1, H.Count(log, "BJ_NEXT_BOSS"))
        WoWMock.state.subzone = "West Hall"
        WoWMock.FireEvent("ZONE_CHANGED_INDOORS")
        assert.equal("WEST", ns.char.instanceRun.wing)
        assert.equal("BOSS_C", select(2, IT:GetNextBoss()))
    end)

    it("skips bosses without relevant items unless 'show all bosses'", function()
        enter({ name = "x", instanceId = 990001 })
        local keys = {}
        for _, b in ipairs(IT:GetCandidates()) do keys[b.key] = true end
        assert.is_nil(keys.BOSS_EMPTY)
        ns.db.global.popups.showAllBosses = true
        keys = {}
        for _, b in ipairs(IT:GetCandidates()) do keys[b.key] = true end
        assert.is_true(keys.BOSS_EMPTY)
    end)

    it("manual stepper moves without marking kills", function()
        enter({ name = "x", instanceId = 990001 })
        local k1 = IT:Step(1)
        local k2 = IT:Step(1)
        assert.are_not.equal(k1, k2)
        assert.equal(k1, IT:Step(-1))
        assert.is_nil(next(ns.char.instanceRun.killed))
    end)

    it("re-entering within 30 minutes continues the run; later starts a new one", function()
        enter({ name = "x", instanceId = 990001 })
        WoWMock.FireEvent("BOSS_KILL", 990101, "Boss Alpha")
        WoWMock.state.instance = nil
        WoWMock.FireEvent("ZONE_CHANGED_NEW_AREA")
        assert.equal(1, H.Count(log, "BJ_INSTANCE_LEFT"))
        WoWMock.now = WoWMock.now + 600
        enter({ name = "x", instanceId = 990001 })
        assert.is_true(ns.char.instanceRun.killed.BOSS_A)
        WoWMock.state.instance = nil
        WoWMock.FireEvent("ZONE_CHANGED_NEW_AREA")
        WoWMock.now = WoWMock.now + 31 * 60
        enter({ name = "x", instanceId = 990001 })
        assert.is_nil(ns.char.instanceRun.killed.BOSS_A)
    end)

    it("raid runs restore kills from saved-instance info", function()
        WoWMock.state.savedInstances = { { name = "Fake Summit", instanceId = 990002, encounters = {
            { name = "Raid One", killed = true }, { name = "Raid Two", killed = false } } } }
        enter({ name = "Fake Summit", instanceId = 990002, type = "raid" })
        assert.is_true(ns.char.instanceRun.killed.RAID_BOSS_1)
    end)
end)

describe("Toast", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    local function enter(inst)
        WoWMock.state.instance = inst
        WoWMock.FireEvent("PLAYER_ENTERING_WORLD")
    end

    it("shows the instance summary once on entry and the next boss after a kill", function()
        enter({ name = "x", instanceId = 990001 })
        local f = _G.BisJourneyToast
        assert.is_true(f:IsShown())
        assert.truthy(f.title:GetText():find("Fake Keep", 1, true) or f.title:GetText():find("Next", 1, true))
        f:Hide()
        WoWMock.FireEvent("BOSS_KILL", 990101, "Boss Alpha")
        assert.is_true(f:IsShown())
        assert.truthy(f.title:GetText():find("Boss Beta", 1, true))
        assert.equal(900010, f.mine[1].itemId)
    end)

    it("queues in combat and flushes afterwards", function()
        WoWMock.state.inCombat = true
        enter({ name = "x", instanceId = 990001 })
        assert.is_false(ns.Toast:IsShown())
        assert.equal(1, #ns.Toast.queue)
        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        WoWMock.Advance(1.1)
        assert.is_true(_G.BisJourneyToast:IsShown())
    end)

    it("auto-hides after the duration unless pinned", function()
        enter({ name = "x", instanceId = 990001 })
        local f = _G.BisJourneyToast
        ns.Toast:TogglePinned()
        f:RunScript("OnUpdate", 30)
        assert.is_true(f:IsShown())
        ns.Toast:TogglePinned()
        f:RunScript("OnUpdate", 30)
        assert.is_false(f:IsShown())
    end)

    it("right-click reopens the expired instance summary, pinned until unpinned", function()
        enter({ name = "x", instanceId = 990001 })
        local f = _G.BisJourneyToast
        f:RunScript("OnUpdate", 30)
        assert.is_false(f:IsShown())

        _G.BisJourneyMinimapButton:RunScript("OnClick", "RightButton")
        assert.is_true(f:IsShown())
        assert.equal("SUMMARY", ns.Toast.current.kind)
        assert.is_true(f.pinned)
        f:RunScript("OnUpdate", 30)
        assert.is_true(f:IsShown())

        ns.Toast:TogglePinned()
        f:RunScript("OnUpdate", 30)
        assert.is_false(f:IsShown())
        assert.equal(0, #WoWMock.errors)
    end)

    it("right-click can manually show the instance summary when automatic popups are off", function()
        ns.db.global.popups.mode = "OFF"
        enter({ name = "x", instanceId = 990001 })
        assert.is_false(ns.Toast:IsShown())
        _G.BisJourneyMinimapButton:RunScript("OnClick", "RightButton")
        assert.is_true(ns.Toast:IsShown())
        assert.is_true(_G.BisJourneyToast.pinned)
        assert.equal("SUMMARY", ns.Toast.current.kind)
        assert.equal(0, #WoWMock.errors)
    end)

    it("queues a combat right-click and prioritizes it over automatic boss popups", function()
        enter({ name = "x", instanceId = 990001 })
        ns.Toast:Hide()
        WoWMock.state.inCombat = true
        _G.BisJourneyMinimapButton:RunScript("OnClick", "RightButton")
        assert.is_false(ns.Toast:IsShown())
        assert.equal(1, #ns.Toast.queue)
        WoWMock.FireEvent("BOSS_KILL", 990101, "Boss Alpha")
        assert.equal(2, #ns.Toast.queue)

        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        WoWMock.Advance(1.1)
        assert.is_true(ns.Toast:IsShown())
        assert.is_true(_G.BisJourneyToast.pinned)
        assert.equal("SUMMARY", ns.Toast.current.kind)
        assert.equal(0, #WoWMock.errors)
    end)

    it("right-click outside a known instance still opens Next Step", function()
        local called = false
        ns.UI.ShowNextStep = function() called = true end
        _G.BisJourneyMinimapButton:RunScript("OnClick", "RightButton")
        assert.is_true(called)
        assert.is_false(ns.Toast:IsShown())
    end)

    it("chat mode prints links; off mode shows nothing", function()
        ns.db.global.popups.mode = "CHAT"
        enter({ name = "x", instanceId = 990001 })
        assert.truthy(table.concat(WoWMock.printed, "\n"):find("For you", 1, true))
        ns.db.global.popups.mode = "OFF"
        assert.is_false(ns.Toast:ShowBoss("BOSS_B", "kill"))
    end)

    it("'nothing here' once per run for instances without relevant items", function()
        enter({ name = "Fake Lair", instanceId = 990003 })
        ns.Builds:SetSelection({ "PALADIN_HOLY" })
        WoWMock.state.instance = nil
        WoWMock.FireEvent("ZONE_CHANGED_NEW_AREA")
        WoWMock.now = WoWMock.now + 3600
        enter({ name = "Fake Lair", instanceId = 990003 })
        assert.truthy(_G.BisJourneyToast.title:GetText():find("nothing", 1, true))
    end)

    it("binding focuses the toast: shoulder buttons step bosses, B closes", function()
        enter({ name = "x", instanceId = 990001 })
        BisJourney_ShowInstanceLoot()
        assert.equal("TOAST", ns.FocusManager:GetContext())
        local before = _G.BisJourneyToast.title:GetText()
        ns.FocusManager:HandleButton("PADRSHOULDER")
        assert.are_not.equal(before, _G.BisJourneyToast.title:GetText())
        ns.FocusManager:HandleButton("PAD2")
        assert.is_false(_G.BisJourneyToast:IsShown())
        assert.are_not.equal("TOAST", ns.FocusManager:GetContext())
    end)
end)

describe("Tooltip, loot highlight, waypoints", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    it("adds BiS Journey lines to item tooltips (processor) and respects the setting", function()
        GameTooltip:ClearLines()
        WoWMock.ShowItemTooltip(900001)
        local text = table.concat(GameTooltip.lines or {}, "\n")
        assert.truthy(text:find("BiS Journey", 1, true))
        assert.truthy(text:find("Restoration", 1, true))
        assert.truthy(text:find("Elemental", 1, true))
        ns.SettingsView.Set("tooltip.enabled", false)
        GameTooltip:ClearLines()
        WoWMock.ShowItemTooltip(900001)
        assert.falsy(table.concat(GameTooltip.lines or {}, "\n"):find("BiS Journey", 1, true))
    end)

    it("alerts for list items in the loot window once and never rolls", function()
        WoWMock.state.loot = { link(900001), link(900092) }
        WoWMock.FireEvent("LOOT_OPENED")
        WoWMock.FireEvent("LOOT_READY")
        local alerts = 0
        for _, p in ipairs(WoWMock.printed) do if p:find("needed by", 1, true) then alerts = alerts + 1 end end
        assert.equal(1, alerts)
        WoWMock.state.rollLink = link(900001)
        assert.is_true(ns.LootHighlight:OnLootRoll(5))
    end)

    it("minRank BIS ignores ALT entries", function()
        ns.db.global.loot.minRank = "BIS"
        assert.equal(0, #ns.LootHighlight:Needs(900004)) -- HEAD ALT
        assert.equal(1, #ns.LootHighlight:Needs(900001))
    end)

    it("waypoints: Blizzard pin, TomTom when present, none without coordinates", function()
        local loc = ns.Waypoints:LocationForSource(ns.DataAPI:GetSources(900004)[1])
        assert.equal(990501, loc.uiMapId)
        assert.is_nil(ns.Waypoints:LocationForSource(ns.DataAPI:GetSources(900011)[1]))
        assert.equal("BLIZZARD", ns.Waypoints:Set(loc))
        local added
        _G.TomTom = { AddWaypoint = function(_, m, x, y, o) added = { m, x, y, o.title } end }
        assert.equal("TOMTOM", ns.Waypoints:Set(loc))
        assert.equal(990501, added[1])
        _G.TomTom = nil
        assert.is_table(ns.Waypoints:LocationForSource(ns.DataAPI:GetSources(900002)[1])) -- quest giver
    end)
end)
