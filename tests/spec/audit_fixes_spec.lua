--[[
    Regression specs for the code audit of 2026-12-09 (docs/code-audit.md). One describe block per finding.
    All IDs are fixture IDs (900001+ / 990001+).
]]
local H = require("tests.spec.helpers")

local function link(id) return ("|cff0070dd|Hitem:%d::::::::60:::::|h[Item]|h|r"):format(id) end

describe("Audit: custom items are tracked by the inventory scan", function()
    local ns, Inv, CL
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        Inv, CL = ns.Inventory, ns.CustomLists
        WoWMock.Advance(3)
    end)

    it("an item that is only on a custom list is detected after adding, and dropped after removing", function()
        WoWMock.state.bags[0] = { [1] = 900099 } -- on no base list
        Inv:Scan()
        assert.is_false(Inv:IsObtained(900099))
        CL:AddEntry("SHAMAN_RESTORATION", "PRERAID", "HEAD", 900099, "BIS")
        WoWMock.Advance(1) -- BJ_CUSTOMLIST_CHANGED → rebuild tracked set + throttled rescan
        assert.is_true(Inv:IsObtained(900099))
        local s = ns.Progress:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "HEAD")
        assert.same({ 100 }, s.bestOwnedValues)
        CL:RemoveEntry("SHAMAN_RESTORATION", "PRERAID", "HEAD", 900099)
        WoWMock.Advance(1)
        assert.is_false(Inv:IsObtained(900099))
    end)

    it("an imported custom list is tracked, too", function()
        WoWMock.state.bags[0] = { [2] = 900098 }
        local str = (function()
            CL:AddEntry("SHAMAN_RESTORATION", "PRERAID", "HEAD", 900098, "ALT")
            local s = ns.ExportImport:Export("CUSTOMLISTS")
            CL:ResetAll()
            return s
        end)()
        WoWMock.Advance(1)
        assert.is_false(Inv:IsObtained(900098))
        ns.ExportImport:Apply(assert(ns.ExportImport:Preview(str)))
        WoWMock.Advance(1)
        assert.is_true(Inv:IsObtained(900098))
    end)
end)

describe("Audit: bank snapshot and stack counts", function()
    local ns, Inv
    before_each(function()
        ns = H.Load()
        Inv = ns.Inventory
        WoWMock.Advance(3)
    end)

    it("a bank copy survives when the bag copy of the same item is removed", function()
        WoWMock.state.bags[0] = { [1] = 900001 }
        WoWMock.state.bags[-1] = { [1] = 900001 }
        WoWMock.FireEvent("BANKFRAME_OPENED")
        WoWMock.Advance(1)
        assert.equal("BAGS", ns.char.owned[900001])
        WoWMock.FireEvent("BANKFRAME_CLOSED")
        WoWMock.state.bags[-1] = nil
        WoWMock.state.bags[0] = nil -- bag copy sold / destroyed
        Inv:Scan()
        assert.equal("BANK", ns.char.owned[900001])
        assert.is_true(Inv:IsObtained(900001))
    end)

    it("old saved variables (no bank snapshot) keep their bank items", function()
        ns.char.owned = { [900003] = "BANK" }
        ns.char.bank = nil
        Inv:Scan()
        assert.equal("BANK", ns.char.owned[900003])
    end)

    it("a growing reagent stack fires BJ_INVENTORY_CHANGED", function()
        WoWMock.state.bags[0] = { [1] = 900092 } -- reagent of a crafted item
        Inv:Scan()
        local log = H.RecordMessages(ns, "BJ_INVENTORY_CHANGED")
        WoWMock.state.stacks[0] = { [1] = 5 }
        Inv:Scan()
        assert.equal(1, #log)
        assert.same({ 900092 }, log[1].args[1])
        Inv:Scan()
        assert.equal(1, #log) -- unchanged count → no message
    end)

    it("Forever character bank tabs are scanned (C_Bank), the keyring (-1) is not the bank", function()
        _G.Enum.BagIndex = { Keyring = -1, Backpack = 0, ReagentBag = 5, CharacterBankTab_1 = 6, CharacterBankTab_2 = 7,
                          CharacterBankTab_3 = 8 }
        _G.Enum.BankType = { Character = 0, Account = 2 }
        _G.C_Bank = { FetchPurchasedBankTabIDs = function(t) return t == 0 and { 6, 8 } or {} end }
        assert.same({ 6, 8 }, ns.Compat.GetBankBagIds())
        local bags = ns.Compat.GetBagIds()
        assert.equal(5, bags[#bags]) -- reagent bag
        WoWMock.state.bags[8] = { [3] = 900004 } -- highest purchased tab
        WoWMock.state.bags[-1] = { [1] = 900003 } -- keyring
        WoWMock.FireEvent("BANKFRAME_OPENED")
        WoWMock.Advance(1)
        assert.equal("BANK", ns.char.owned[900004])
        assert.is_nil(ns.char.owned[900003])
        -- without C_Bank the CharacterBankTab_* constants are used
        _G.C_Bank = nil
        assert.same({ 6, 7, 8 }, ns.Compat.GetBankBagIds())
    end)

    it("legacy clients keep the bank container plus bank bags", function()
        assert.same({ -1, 5, 6, 7, 8, 9, 10, 11 }, ns.Compat.GetBankBagIds())
    end)
end)

describe("Audit: faction-aware sources", function()
    local ns
    local function setup()
        ns.Data.Npcs.VENDOR_ALLY = { key = "VENDOR_ALLY", kind = "VENDOR", side = "ALLIANCE", name = { enUS = "Ally Vendor" } }
        ns.Data.Npcs.VENDOR_HORDE = { key = "VENDOR_HORDE", kind = "VENDOR", side = "HORDE", name = { enUS = "Horde Vendor" } }
        ns.Data.Items[900037] = { id = 900037, name = { enUS = "Two-Faction Totem" }, equipLoc = "INVTYPE_RELIC", quality = "RARE",
            sources = { { type = "vendor", npc = "VENDOR_ALLY" }, { type = "vendor", npc = "VENDOR_HORDE" } } }
        ns.Effort:Invalidate()
    end

    it("a Horde character gets the Horde vendor even if the Alliance one is listed first", function()
        ns = H.Load({ state = { faction = "Horde" } })
        setup()
        local eff = ns.Effort:ForItem(900037)
        assert.equal("VENDOR_HORDE", eff.source.npcKey)
        assert.is_nil(eff.otherFaction)
    end)

    it("an Alliance character gets the Alliance vendor", function()
        ns = H.Load()
        setup()
        assert.equal("VENDOR_ALLY", ns.Effort:ForItem(900037).source.npcKey)
    end)

    it("only other-faction sources: kept for browsing but marked and ranked hardest", function()
        ns = H.Load() -- Alliance; 900036 comes from a Horde quest
        local eff = ns.Effort:ForItem(900036)
        assert.is_true(eff.otherFaction)
        assert.equal(5, eff.tier)
        assert.equal(ns.L["REASON_OTHER_FACTION"], eff.reasons[1])
    end)
end)

describe("Audit: one physical item fills one target", function()
    local ns, P
    before_each(function()
        ns = H.Load()
        P = ns.Progress
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        -- 900012 (ALT, 80 in PRERAID) is also on the RAID_P1 ring list
        ns.Data.Builds.SHAMAN_RESTORATION.phases.RAID_P1.slots.FINGER = { { item = 900012, rank = "BIS" } }
        ns.Builds:Invalidate()
    end)

    it("a ring listed in this and a later phase counts once", function()
        WoWMock.state.equipped[11] = 900012
        ns.Inventory:Scan()
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "FINGER")
        assert.same({ 100, 0 }, s.bestOwnedValues)
        assert.is_false(s.covered)
        -- the empty second ring slot still asks for an upgrade
        assert.is_not_nil(s.nextUpgrade)
    end)

    it("two distinct rings fill both targets", function()
        WoWMock.state.equipped[11] = 900012
        WoWMock.state.equipped[12] = 900010
        ns.Inventory:Scan()
        assert.same({ 100, 100 }, P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "FINGER").bestOwnedValues)
    end)

    it("two equipped copies of the same ring count twice", function()
        WoWMock.state.equipped[11] = 900012
        WoWMock.state.equipped[12] = 900012
        ns.Inventory:Scan()
        local s = P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "FINGER")
        assert.same({ 100, 100 }, s.bestOwnedValues)
        assert.is_true(s.covered)
    end)

    it("a manually marked ring counts once", function()
        ns.Inventory:SetManual(900013, true)
        assert.same({ 75, 0 }, P:GetSlotState("SHAMAN_RESTORATION", "PRERAID", "FINGER").bestOwnedValues)
    end)
end)

describe("Audit: level-up refreshes the character snapshot", function()
    local ns
    before_each(function()
        ns = H.Load({ state = { level = 59 }, char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    it("Journey starts with 'Reach level 60' below 60, and weekly entries unlock at the level-up", function()
        local step = ns.Planner:GetNextSteps(3)[1]
        assert.equal("LEVEL", step.kind)
        assert.equal("Reach level 60", step.title)
        assert.is_false(ns.Planner:IsPinned({ type = "ACTIVITY", key = step.key }))
        local before = #ns.Weekly:GetEntries()
        local log = H.RecordMessages(ns, "BJ_WEEKLY_CHANGED", "BJ_PLAN_CHANGED")
        WoWMock.state.level = 60
        WoWMock.FireEvent("PLAYER_LEVEL_UP", 60)
        assert.equal(60, ns.char.level)
        assert.equal(1, H.Count(log, "BJ_WEEKLY_CHANGED"))
        assert.is_true(H.Count(log, "BJ_PLAN_CHANGED") >= 1)
        assert.is_true(#ns.Weekly:GetEntries() >= before)
        local first = ns.Planner:GetNextSteps(3)[1]
        assert.is_true(first == nil or first.kind ~= "LEVEL")
    end)

    it("the Journey view renders the level step without pin / loot actions", function()
        ns.UI:Show("JOURNEY")
        assert.has_no.errors(function() ns.UI:GetView("JOURNEY"):RenderLeft() end)
    end)
end)

describe("Audit: popup settings cover every delivery path", function()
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

    it("'Show the next boss' off: no popup after a kill; manual stepping still shows it", function()
        ns.db.global.popups.beforeBoss = false
        enter({ name = "x", instanceId = 990001 })
        local f = _G.BisJourneyToast
        f:Hide()
        WoWMock.FireEvent("BOSS_KILL", 990101, "Boss Alpha")
        assert.is_false(f:IsShown())
        ns.InstanceTracker:Step(1)
        assert.is_true(f:IsShown())
    end)

    it("a request queued in combat is dropped if popups were turned off meanwhile", function()
        WoWMock.state.inCombat = true
        enter({ name = "x", instanceId = 990001 })
        assert.equal(1, #ns.Toast.queue)
        ns.db.global.popups.mode = "OFF"
        WoWMock.state.inCombat = false
        WoWMock.FireEvent("PLAYER_REGEN_ENABLED")
        WoWMock.Advance(1.1)
        assert.is_false(ns.Toast:IsShown())
        assert.equal(0, #ns.Toast.queue)
    end)
end)

describe("Audit: import validation", function()
    local ns, EI
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        EI = ns.ExportImport
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    it("each pin type needs its own field", function()
        local clean = EI:Sanitize({ v = 1, kind = "PROFILE", pinned = {
            { type = "ITEM", key = "x" }, { type = "ACTIVITY", id = 900001 }, { type = "STEP", id = 1 },
            { type = "ITEM", id = 900001, key = "extra" }, { type = "ACTIVITY", key = "INSTANCE:FAKE_DUNGEON" },
        } })
        assert.same({ { type = "ITEM", id = 900001 }, { type = "ACTIVITY", key = "INSTANCE:FAKE_DUNGEON" } }, clean.pinned)
    end)

    it("a selection import cannot change custom lists or pins", function()
        local payload = { v = 1, kind = "SELECTION", builds = { "SHAMAN_ELEMENTAL" },
            customLists = { SHAMAN_RESTORATION = { PRERAID = { HEAD = { add = { { item = 900099, rank = "BIS" } } } } } },
            pinned = { { type = "ITEM", id = 900001 } } }
        local p = assert(EI:Preview(ns.Serializer.Encode(payload)))
        assert.is_nil(p.clean.customLists)
        assert.is_nil(p.clean.pinned)
        EI:Apply(p)
        assert.is_false(ns.CustomLists:IsCustomized("SHAMAN_RESTORATION"))
        assert.same({}, ns.Planner:GetPinned())
        assert.is_true(ns.Builds:IsSelected("SHAMAN_ELEMENTAL"))
    end)

    it("broken pins already in SavedVariables are skipped instead of erroring", function()
        ns.char.pinned = { { type = "ITEM", key = "x" }, { type = "ACTIVITY" }, "junk", { type = "ITEM", id = 900001 } }
        assert.has_no.errors(function() ns.Planner:GetNextSteps(5) end)
        assert.same({ { type = "ITEM", id = 900001 } }, ns.Planner:GetPinned())
    end)
end)

describe("Audit: client safety", function()
    it("IsSecret runs the predicate first and treats a failing predicate as secret", function()
        local ns = H.Load()
        local orig = _G.issecretvalue
        local seen
        _G.issecretvalue = function(v) seen = true; return orig(v) end
        assert.is_false(ns.Compat.IsSecret(nil))
        assert.is_true(seen)
        _G.issecretvalue = function() error("restricted") end
        assert.is_true(ns.Compat.IsSecret(1))
        assert.is_nil(ns.Compat.Safe(1))
        _G.issecretvalue = orig
        assert.is_true(ns.Compat.IsSecret(WoWMock.Secret()))
    end)

    it("an event the client does not know is skipped instead of raising at login", function()
        local ns = H.Load()
        assert.same({}, WoWMock.errors)
        assert.is_false(ns:RegisterEvent("LEARNED_SPELL_IN_TAB", {}, function() end))
        assert.is_true(ns:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE", {}, function() end))
    end)

    it("talent tabs and spec id via the namespaced C_SpecializationInfo API only", function()
        local ns = H.Load({ state = { class = "SHAMAN" } })
        local saveInfo, saveTabs = _G.GetTalentTabInfo, _G.GetNumTalentTabs
        _G.GetTalentTabInfo, _G.GetNumTalentTabs = nil, nil
        _G.C_SpecializationInfo = {
            GetSpecialization = function() return 3 end,
            GetSpecializationInfo = function(i)
                return 0, "Tab" .. i, "desc", 1234, "HEALER", 1, ({ 5, 0, 46 })[i], "bg", 0, true
            end,
            GetNumSpecializationsForClassID = function() return 3 end,
        }
        assert.same({ 5, 0, 46 }, ns.Compat.GetTalentTabPoints())
        assert.is_nil(ns.Compat.GetSpecializationId()) -- specId 0 = none
        assert.equal("SHAMAN_RESTORATION", ns.Builds:DetectDefault()[1])
        _G.C_SpecializationInfo = nil
        _G.GetTalentTabInfo, _G.GetNumTalentTabs = saveInfo, saveTabs
    end)

    it("tooltip processor ignores tooltip data it may not access", function()
        local ns = H.Load()
        local calls = 0
        _G.canaccesstable = function() return false end
        local mode = ns.Compat.AddItemTooltipPostCall(function() calls = calls + 1 end)
        assert.has_no.errors(function() WoWMock.ShowItemTooltip(900001) end)
        _G.canaccesstable = nil
        assert.truthy(mode)
    end)
end)

describe("Audit: EASY loot highlight is silent", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
    end)

    it("EASY items are highlighted without a chat alert under the default ALT cutoff", function()
        WoWMock.state.loot = { link(900013) } -- FINGER EASY
        assert.equal(1, ns.LootHighlight:OnLootOpened())
        for _, p in ipairs(WoWMock.printed) do
            assert.falsy(p:find("needed by", 1, true))
        end
        assert.equal(0, #ns.LootHighlight:Needs(900013))
        assert.equal("EASY", ns.LootHighlight.BestRank(ns.Progress:WhoNeeds(900013)))
    end)
end)

describe("Audit: controller focus targets", function()
    it("selector arrows, value button and popup rows are at least 32 px tall", function()
        local ns = H.Load({ char = { onboarded = true } })
        local parent = CreateFrame("Frame")
        local sel = ns.Widgets.CreateSelector(parent, { width = 200, values = { { value = 1, text = "a" }, { value = 2, text = "b" } } })
        for _, b in ipairs({ sel.left, sel.right, sel.value }) do
            assert.is_true(b:GetHeight() >= 32)
            assert.is_true(b:GetWidth() >= 32)
        end
        sel:OpenList()
        local popup = _G.BisJourneyPopupList
        assert.is_true(popup.rows[1]:GetHeight() >= 32)
    end)
end)
