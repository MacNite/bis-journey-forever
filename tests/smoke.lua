--[[
    Headless smoke test: loads the whole addon with the WoW API mock, runs the login
    lifecycle and the slash commands. Run from the repository root:  lua tests/smoke.lua
]]
dofile("tests/mocks/wow_api.lua")
dofile("tests/harness/load_addon.lua")

local ns, loaded = LoadAddon("BisJourney", "BisJourney")
WoWMock.FireEvent("ADDON_LOADED", "BisJourney")
WoWMock.FireEvent("PLAYER_LOGIN")

local function check(cond, msg)
    if not cond then
        io.stderr:write("FAIL: ", msg, "\n")
        os.exit(1)
    end
end

check(#WoWMock.errors == 0, "errors during load/login: " .. table.concat(WoWMock.errors, " | "))
check(ns.ready, "BJ_READY not reached")
check(ns.version == "dev", "unexpected version " .. tostring(ns.version))
check(type(BisJourneyDB) == "table" and BisJourneyDB.schemaVersion == 1, "SavedVariables not initialised")
check(ns.char and ns.char.class == "SHAMAN", "character state not initialised")
check(ns.Data.Builds and ns.Data.Builds.SHAMAN_RESTORATION, "generated build data missing")
check(ns.Data.Items[252561] ~= nil, "generated item data missing")

SlashCmdList.BISJOURNEY("")
SlashCmdList.BISJOURNEY("version")
SlashCmdList.BISJOURNEY("debug")
SlashCmdList.BISJOURNEY("help")
check(BisJourneyDB.global.debug == true, "/bis debug did not toggle")
BisJourney_OnAddonCompartmentClick()
WoWMock.RunTimers()
check(#WoWMock.errors == 0, "errors in commands: " .. table.concat(WoWMock.errors, " | "))

-- UI walk-through with the real data library: every tab, controller buttons, settings.
ns.char.onboarded = true
ns.UI:Show()
for _ = 1, #ns.UI.TABS do
    ns.FocusManager:HandleButton("PADRSHOULDER")
    WoWMock.Advance(0.2)
end
-- Every build of the real library on the paperdoll, every item in the detail panel
for key in pairs(ns.DataAPI:GetAllBuilds()) do
    ns.Builds:SetSelected(key, true)
    ns.Builds:SetActive(key)
    ns.UI:Show("PAPERDOLL")
    WoWMock.Advance(0.2)
end
local detailCount = 0
for id in pairs(ns.DataAPI:GetAllItems()) do
    ns.UI:OpenDetail(id)
    detailCount = detailCount + 1
end
for _, slot in ipairs(ns.Compat.SLOT_ORDER) do
    ns.UI:OpenSlotPanel(slot)
end
ns.UI:CloseDetail(true)
check(detailCount > 800, "item detail rendered for all items")
-- Planner, routes and journey for every build of the real library (timing: typical < 5 ms per plan)
local worst = 0
ns.UI:Show("JOURNEY")
for key in pairs(ns.DataAPI:GetAllBuilds()) do
    ns.Builds:SetActive(key)
    ns.Planner:Invalidate()
    local t0 = os.clock()
    ns.Planner:GetNextSteps(6)
    worst = math.max(worst, os.clock() - t0)
    ns.Routes:GetProgress(key)
    ns.Planner:GetBrokerText()
    WoWMock.Advance(0.2)
end
io.write(("planner worst case: %.1f ms (all builds selected)\n"):format(worst * 1000))
SlashCmdList.BISJOURNEY("next")

-- Loot browser: every category and source with the real library, relevant and unfiltered
local loot = ns.UI:GetView("LOOT")
ns.UI:Show("LOOT")
for _, relevant in ipairs({ true, false }) do
    ns.db.global.browser.relevantOnly = relevant
    for _, cat in ipairs(loot.CATEGORIES) do
        loot:SelectCategory(cat)
        for _, src in ipairs(loot.sources) do
            if src.kind ~= "header" then
                loot:SelectSource(src)
            end
        end
    end
end
ns.db.global.browser.relevantOnly = true
-- Instances of the real library: enter (by id or name), kill every boss, step, leave; tooltips for all items
for key, inst in pairs(ns.DataAPI:GetAllInstances()) do
    WoWMock.state.instance = { name = inst.name and inst.name.enUS or key, instanceId = inst.instanceId, type = inst.type == "RAID" and "raid" or "party" }
    WoWMock.FireEvent("PLAYER_ENTERING_WORLD")
    ns.InstanceTracker:Step(1)
    for _, boss in ipairs(inst.bosses or {}) do
        WoWMock.FireEvent("BOSS_KILL", boss.encounterId or 0, boss.name and boss.name.enUS)
    end
    BisJourney_ShowInstanceLoot()
    ns.FocusManager:HandleButton("PAD2")
    WoWMock.state.instance = nil
    WoWMock.FireEvent("ZONE_CHANGED_NEW_AREA")
end
for id in pairs(ns.DataAPI:GetAllItems()) do
    WoWMock.ShowItemTooltip(id)
end
-- custom lists + export/import with the real library: customise every build, round-trip the profile
for key in pairs(ns.DataAPI:GetAllBuilds()) do
    local phase = ns.DataAPI:GetPhases()[1]
    local list = ns.Builds:GetSlotEntries(key, phase, "HEAD")
    if list[1] then
        ns.CustomLists:SetRank(key, phase, "HEAD", list[1].item, "EASY")
    end
end
local t0 = os.clock()
local exported = ns.ExportImport:Export("PROFILE")
local preview = ns.ExportImport:Preview(exported)
check(preview and #preview.skipped == 0, "export/import round trip with the real library")
ns.ExportImport:Apply(preview)
io.write(("export/import round trip: %.1f ms, %d chars\n"):format((os.clock() - t0) * 1000, #exported))
SlashCmdList.BISJOURNEY("export")
SlashCmdList.BISJOURNEY("import")
ns.ExportUI:Hide()
ns.CustomLists:ResetAll()
SlashCmdList.BISJOURNEY("settings")
SlashCmdList.BISJOURNEY("next")
SlashCmdList.BISJOURNEY("instance")
WoWMock.Advance(1)
ns.UI:Hide()
check(#WoWMock.errors == 0, "errors in UI: " .. table.concat(WoWMock.errors, " | "))

print(("OK: %d files loaded, %d modules"):format(#loaded, #ns.moduleOrder))
io.write(WoWMock.printed[#WoWMock.printed], "\n")
