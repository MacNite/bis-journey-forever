local H = require("tests.spec.helpers")

describe("Compat", function()
    local ns, C
    before_each(function()
        ns = H.Load()
        C = ns.Compat
    end)

    describe("secrets", function()
        it("detects secret values and Safe() drops them", function()
            local s = WoWMock.Secret()
            assert.is_true(C.IsSecret(s))
            assert.is_false(C.IsSecret(5))
            assert.is_nil(C.Safe(s))
            assert.equal(5, C.Safe(5))
        end)
        it("works without issecretvalue", function()
            _G.issecretvalue = nil
            assert.is_false(C.IsSecret(WoWMock.Secret()))
        end)
        it("Try() turns secret returns into nil and errors into nil", function()
            local a, b = C.Try(function() return WoWMock.Secret(), 3 end)
            assert.is_nil(a)
            assert.equal(3, b)
            assert.is_nil(C.Try(function() error("boom") end))
            assert.is_nil(C.Try(nil))
        end)
    end)

    describe("client", function()
        it("IsForever via project constant", function()
            assert.is_true(C.IsForever())
        end)
        it("IsForever via interface when constants are missing", function()
            _G.WOW_PROJECT_ID, _G.WOW_PROJECT_CAMELOT = nil, nil
            assert.is_true(C.IsForever())
            _G.GetBuildInfo = function() return "11.0", "1", "x", 110000 end
            assert.is_false(C.IsForever())
        end)
        it("GetBuildInfo survives a missing API", function()
            _G.GetBuildInfo = nil
            assert.same({}, C.GetBuildInfo())
        end)
    end)

    describe("items", function()
        before_each(function()
            WoWMock.state.itemInfo[900001] = { name = "Helm", equipLoc = "INVTYPE_HEAD", icon = 123, loaded = true }
            WoWMock.state.itemCounts[900001] = { bags = 1, bank = 2 }
        end)
        it("uses C_Item when present", function()
            assert.equal("INVTYPE_HEAD", select(4, C.GetItemInfoInstant(900001)))
            assert.equal("Helm", (C.GetItemInfo(900001)))
            assert.equal(123, C.GetItemIcon(900001))
            assert.equal(1, C.GetItemCount(900001))
            assert.equal(3, C.GetItemCount(900001, true))
        end)
        it("falls back to legacy globals", function()
            local new = C_Item
            _G.C_Item = nil
            _G.GetItemInfoInstant = new.GetItemInfoInstant
            _G.GetItemInfo = new.GetItemInfo
            _G.GetItemIcon = new.GetItemIconByID
            _G.GetItemCount = new.GetItemCount
            assert.equal("INVTYPE_HEAD", select(4, C.GetItemInfoInstant(900001)))
            assert.equal("Helm", (C.GetItemInfo(900001)))
            assert.equal(123, C.GetItemIcon(900001))
            assert.equal(3, C.GetItemCount(900001, true))
        end)
        it("returns neutral values when neither exists", function()
            _G.C_Item = nil
            assert.is_nil(C.GetItemInfoInstant(900001))
            assert.is_nil(C.GetItemInfo(900001))
            assert.is_nil(C.GetItemIcon(900001))
            assert.equal(0, C.GetItemCount(900001))
            assert.equal(1, (C.GetItemQualityColor(4)))
        end)
        it("parses item ids from links and ignores secrets", function()
            assert.equal(900001, C.ItemIdFromLink("|cff|Hitem:900001::::|h[x]|h|r"))
            assert.is_nil(C.ItemIdFromLink(WoWMock.Secret()))
            assert.is_nil(C.ItemIdFromLink(nil))
        end)
    end)

    describe("equipment and containers", function()
        it("maps build slots to inventory ids, paired slots have two", function()
            assert.same({ 11, 12 }, C.GetSlotIds("FINGER"))
            assert.same({ 13, 14 }, C.GetSlotIds("TRINKET"))
            assert.same({ 18 }, C.GetSlotIds("RANGED"))
            assert.same({}, C.GetSlotIds("NOPE"))
        end)
        it("prefers INVSLOT_* constants", function()
            _G.INVSLOT_HEAD = 99
            assert.same({ 99 }, C.GetSlotIds("HEAD"))
        end)
        it("maps equipLocs to slots", function()
            assert.equal("CHEST", C.SlotForEquipLoc("INVTYPE_ROBE"))
            assert.equal("MAIN_HAND", C.SlotForEquipLoc("INVTYPE_2HWEAPON"))
            assert.is_nil(C.SlotForEquipLoc("INVTYPE_BAG"))
        end)
        it("bag ids with and without Enum.BagIndex", function()
            assert.same({ 0, 1, 2, 3, 4 }, C.GetBagIds())
            _G.Enum = nil
            assert.same({ 0, 1, 2, 3, 4 }, C.GetBagIds())
            assert.same({ -1, 5, 6, 7, 8, 9, 10, 11 }, C.GetBankBagIds())
        end)
        it("container API: new, legacy, none", function()
            WoWMock.state.bags[0] = { [1] = 900002 }
            assert.equal(900002, C.GetContainerItemID(0, 1))
            local new = C_Container
            _G.C_Container = nil
            _G.GetContainerItemID = new.GetContainerItemID
            _G.GetContainerNumSlots = new.GetContainerNumSlots
            assert.equal(900002, C.GetContainerItemID(0, 1))
            assert.equal(16, C.GetContainerNumSlots(0))
            _G.GetContainerItemID, _G.GetContainerNumSlots = nil, nil
            assert.is_nil(C.GetContainerItemID(0, 1))
            assert.equal(0, C.GetContainerNumSlots(0))
        end)
    end)

    describe("talents", function()
        it("classic GetTalentTabInfo shape", function()
            WoWMock.state.talents = { 5, 0, 46 }
            assert.same({ 5, 0, 46 }, C.GetTalentTabPoints())
        end)
        it("retail-like shape (id, name, desc, icon, pointsSpent)", function()
            _G.GetTalentTabInfo = function(tab) return 260 + tab, "Tab", "desc", 1234, ({ 0, 31, 20 })[tab] end
            assert.same({ 0, 31, 20 }, C.GetTalentTabPoints())
        end)
        it("missing API or erroring API", function()
            _G.GetTalentTabInfo = nil
            assert.is_nil(C.GetTalentTabPoints())
            _G.GetTalentTabInfo = function() error("nope") end
            assert.is_nil(C.GetTalentTabPoints())
        end)
        it("spec id only when the client has specializations", function()
            assert.is_nil(C.GetSpecializationId())
            _G.GetSpecialization = function() return 2 end
            _G.GetSpecializationInfo = function() return 990262 end
            assert.equal(990262, C.GetSpecializationId())
        end)
        it("active talent group defaults to 1", function()
            _G.GetActiveTalentGroup = nil
            assert.equal(1, C.GetActiveTalentGroup())
        end)
    end)

    describe("professions", function()
        it("retail GetProfessions with skill lines", function()
            WoWMock.state.professions = { { name = "Leatherworking", rank = 300, skillLine = 165 }, { name = "Skinning", rank = 280, skillLine = 393 } }
            assert.same({ LEATHERWORKING = 300, SKINNING = 280 }, C.GetProfessionSkills())
        end)
        it("classic skill lines by localized name", function()
            _G.GetProfessions = nil
            local lines = { { "Professions", true }, { "Tailoring", false, nil, 250 }, { "Lederverarbeitung", false, nil, 120 } }
            _G.GetNumSkillLines = function() return #lines end
            _G.GetSkillLineInfo = function(i) return unpack(lines[i]) end
            assert.same({ TAILORING = 250, LEATHERWORKING = 120 }, C.GetProfessionSkills())
        end)
        it("no API → empty table", function()
            _G.GetProfessions = nil
            assert.same({}, C.GetProfessionSkills())
        end)
    end)

    describe("reputation", function()
        it("C_Reputation table shape", function()
            WoWMock.state.factions[990701] = { reaction = 6, current = 500, min = 0, max = 12000 }
            local s = C.GetFactionStanding(990701)
            assert.equal(6, s.standing)
            assert.equal(500, s.value)
        end)
        it("legacy multiple returns", function()
            _G.C_Reputation = nil
            _G.GetFactionInfoByID = function() return "Fake", "", 5, 0, 6000, 1200 end
            local s = C.GetFactionStanding(990701)
            assert.equal(5, s.standing)
            assert.equal(1200, s.value)
        end)
        it("neither / nil id", function()
            _G.C_Reputation = nil
            assert.is_nil(C.GetFactionStanding(990701))
            assert.is_nil(C.GetFactionStanding(nil))
        end)
    end)

    describe("currency", function()
        it("handles every currency kind", function()
            WoWMock.state.currencies[990801] = 42
            WoWMock.state.itemCounts[900091] = { bags = 2, bank = 3 }
            assert.equal(123.4567, C.GetCurrencyAmount({ kind = "GOLD" }))
            assert.equal(42, C.GetCurrencyAmount({ kind = "CURRENCY", currencyId = 990801 }))
            assert.equal(5, C.GetCurrencyAmount({ kind = "ITEM", itemId = 900091 }))
            assert.is_nil(C.GetCurrencyAmount({ kind = "UNKNOWN" }))
            assert.is_nil(C.GetCurrencyAmount({ kind = "CURRENCY" }))
        end)
        it("legacy GetCurrencyInfo and none", function()
            _G.C_CurrencyInfo = nil
            _G.GetCurrencyInfo = function() return "Token", 7 end
            assert.equal(7, C.GetCurrencyAmount({ kind = "CURRENCY", currencyId = 990801 }))
            _G.GetCurrencyInfo = nil
            assert.is_nil(C.GetCurrencyAmount({ kind = "CURRENCY", currencyId = 990801 }))
        end)
    end)

    describe("quests", function()
        it("C_QuestLog, legacy and none", function()
            WoWMock.state.questsDone[990401] = true
            assert.is_true(C.IsQuestCompleted(990401))
            assert.is_false(C.IsQuestCompleted(990402))
            assert.is_nil(C.IsQuestCompleted(nil))
            _G.C_QuestLog = nil
            _G.IsQuestFlaggedCompleted = function(id) return id == 990401 end
            assert.is_true(C.IsQuestCompleted(990401))
            _G.IsQuestFlaggedCompleted = nil
            assert.is_nil(C.IsQuestCompleted(990401))
            assert.is_nil(C.IsOnQuest(990401))
        end)
    end)

    describe("instances", function()
        it("GetInstanceInfo never returns secret values", function()
            WoWMock.state.instance = { name = "Fake Keep", instanceId = 990001 }
            assert.equal(990001, C.GetInstanceInfo().instanceId)
            _G.GetInstanceInfo = function() return WoWMock.Secret(), "party", 1, "", 5, 0, false, WoWMock.Secret() end
            local info = C.GetInstanceInfo()
            assert.is_nil(info.name)
            assert.is_nil(info.instanceId)
            assert.equal("party", info.instanceType)
        end)
        it("GetInstanceInfo missing → empty info", function()
            _G.GetInstanceInfo = nil
            assert.is_nil(C.GetInstanceInfo().instanceId)
        end)
        it("saved instances are normalized", function()
            WoWMock.state.savedInstances = { { name = "Fake Summit", instanceId = 990002, encounters = { { name = "Raid One", killed = true }, { name = "Raid Two", killed = false } } } }
            local list = C.GetSavedInstances()
            assert.equal(1, #list)
            assert.equal(990002, list[1].instanceId)
            assert.is_true(list[1].encounters[1].killed)
            _G.GetNumSavedInstances = nil
            assert.same({}, C.GetSavedInstances())
        end)
        it("subzone empty → nil", function()
            assert.is_nil(C.GetSubZone())
            WoWMock.state.subzone = "Alpha Chamber"
            assert.equal("Alpha Chamber", C.GetSubZone())
        end)
    end)

    describe("map / time / settings / gamepad / addons", function()
        it("user waypoint", function()
            assert.is_true(C.SetUserWaypoint(990501, 0.5, 0.5))
            assert.equal(990501, WoWMock.lastWaypoint.uiMapId)
            _G.C_Map = nil
            assert.is_false(C.SetUserWaypoint(990501, 0.5, 0.5))
        end)
        it("weekly reset seconds", function()
            assert.equal(3 * 86400, C.GetSecondsUntilWeeklyReset())
            _G.C_DateAndTime = nil
            assert.is_nil(C.GetSecondsUntilWeeklyReset())
        end)
        it("settings category: new, legacy, none", function()
            assert.is_table(C.RegisterSettingsCategory(CreateFrame("Frame"), "X"))
            _G.Settings = nil
            _G.InterfaceOptions_AddCategory = function() end
            assert.is_true(C.RegisterSettingsCategory(CreateFrame("Frame"), "X"))
            _G.InterfaceOptions_AddCategory = nil
            assert.is_nil(C.RegisterSettingsCategory(CreateFrame("Frame"), "X"))
        end)
        it("tooltip post call: processor, script fallback, none", function()
            assert.equal("processor", C.AddItemTooltipPostCall(function() end))
            _G.TooltipDataProcessor = nil
            assert.equal("script", C.AddItemTooltipPostCall(function() end))
            _G.GameTooltip, _G.ItemRefTooltip = nil, nil
            assert.is_nil(C.AddItemTooltipPostCall(function() end))
        end)
        it("gamepad wrappers are guarded", function()
            assert.is_false(C.IsGamePadEnabled())
            WoWMock.state.gamepadEnabled = true
            WoWMock.state.gamepadDevice = 0
            assert.is_true(C.IsGamePadEnabled())
            assert.is_true(C.IsGamePadActive())
            assert.is_true(C.SetVibration("Low", 0.3))
            _G.C_GamePad = nil
            assert.is_false(C.IsGamePadEnabled())
            assert.is_false(C.IsGamePadActive())
            assert.is_false(C.SetVibration())
        end)
        it("IsAddOnLoaded new / legacy / none", function()
            WoWMock.loadedAddons = { TomTom = true }
            assert.is_true(C.IsAddOnLoaded("TomTom"))
            _G.C_AddOns = nil
            _G.IsAddOnLoaded = function() return 1 end
            assert.is_true(C.IsAddOnLoaded("X"))
            _G.IsAddOnLoaded = nil
            assert.is_false(C.IsAddOnLoaded("X"))
        end)
    end)
end)
