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
SlashCmdList.BISJOURNEY("settings")
SlashCmdList.BISJOURNEY("next")
SlashCmdList.BISJOURNEY("instance")
WoWMock.Advance(1)
ns.UI:Hide()
check(#WoWMock.errors == 0, "errors in UI: " .. table.concat(WoWMock.errors, " | "))

print(("OK: %d files loaded, %d modules"):format(#loaded, #ns.moduleOrder))
io.write(WoWMock.printed[#WoWMock.printed], "\n")
