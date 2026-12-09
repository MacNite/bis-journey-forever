-- luacheck configuration (https://luacheck.readthedocs.io). WoW runs Lua 5.1.
std = "lua51"
max_line_length = false
codes = true
self = false

exclude_files = {
    "BisJourney/Libs/**",
    "BisJourney/Data/Generated/**",
    ".luarocks/**",
    ".release/**",
}

ignore = {
    "212/self", -- unused argument self (module methods)
    "212/_.*",  -- unused arguments prefixed with _
}

-- Globals the addon defines
globals = {
    "BisJourney",
    "BisJourneyDB",
    "SlashCmdList",
    "SLASH_BISJOURNEY1",
    "SLASH_BISJOURNEY2",
    "BINDING_HEADER_BISJOURNEY",
    "BINDING_NAME_BISJOURNEY_TOGGLE",
    "BINDING_NAME_BISJOURNEY_NEXTSTEP",
    "BINDING_NAME_BISJOURNEY_INSTANCE",
    "BisJourney_Toggle",
    "BisJourney_ShowNextStep",
    "BisJourney_ShowInstanceLoot",
    "BisJourney_OnAddonCompartmentClick",
    "BisJourney_OnAddonCompartmentEnter",
    "BisJourney_OnAddonCompartmentLeave",
    "UISpecialFrames",
}

-- WoW API / FrameXML globals the addon reads. Extend when you use new APIs
-- (prefer adding the wrapper to Core/Compat.lua instead of calling APIs everywhere).
read_globals = {
    -- Lua extensions in WoW
    "strsplit", "strjoin", "strtrim", "strmatch", "tinsert", "tremove", "wipe", "format", "date", "time",
    "bit", "debugstack", "geterrorhandler", "securecallfunction", "issecretvalue", "hooksecurefunc",
    -- Frames / UI
    "CreateFrame", "UIParent", "GameTooltip", "ItemRefTooltip", "WorldFrame", "Minimap", "Settings",
    "DressUpItemLink", "DressUpFrame", "ChatEdit_InsertLink", "ChatFrame_OpenChat", "HandleModifiedItemClick",
    "IsModifiedClick", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown", "PlaySound", "SOUNDKIT",
    "GetCursorPosition", "GetScreenWidth", "GetScreenHeight", "CreateColor", "Mixin", "CreateFromMixins",
    "TooltipDataProcessor", "Enum", "Item", "Spell", "ScrollUtil", "CreateDataProvider", "CreateScrollBoxListLinearView",
    "StaticPopupDialogs", "StaticPopup_Show", "StaticPopup_Hide", "UIErrorsFrame", "RAID_CLASS_COLORS",
    "ITEM_QUALITY_COLORS", "BackdropTemplateMixin", "SetPortraitToTexture",
    -- Client info
    "GetBuildInfo", "GetLocale", "GetRealmName", "GetNormalizedRealmName", "GetTime", "GetServerTime",
    "WOW_PROJECT_ID", "WOW_PROJECT_CAMELOT", "WOW_PROJECT_FOREVER", "WOW_PROJECT_MAINLINE",
    "InCombatLockdown", "GetCVar", "SetCVar", "GetBindingKey", "SetOverrideBindingClick", "ClearOverrideBindings",
    -- Units / character
    "UnitName", "UnitClass", "UnitLevel", "UnitFactionGroup", "UnitRace", "UnitGUID", "UnitExists", "UnitIsDead",
    "GetInventoryItemID", "GetInventoryItemLink", "GetInventorySlotInfo", "GetMoney", "GetSpecialization",
    "GetSpecializationInfo", "GetActiveTalentGroup", "GetTalentTabInfo", "GetNumTalentTabs",
    "GetProfessions", "GetProfessionInfo", "GetNumSkillLines", "GetSkillLineInfo",
    -- Items / containers
    "C_Item", "C_Container", "GetItemInfo", "GetItemInfoInstant", "GetItemIcon", "GetItemCount",
    "GetContainerNumSlots", "GetContainerItemID", "NUM_BAG_SLOTS", "BANK_CONTAINER", "NUM_BANKBAGSLOTS",
    "GetLootSlotLink", "GetNumLootItems", "GetLootRollItemLink", "GetLootRollItemInfo",
    -- Quests / reputation / currency
    "C_QuestLog", "C_Reputation", "GetFactionInfoByID", "GetNumFactions", "GetFactionInfo",
    "C_CurrencyInfo", "GetCurrencyInfo", "C_DateAndTime",
    -- Instances / encounters / map
    "GetInstanceInfo", "GetSubZoneText", "GetZoneText", "GetRealZoneText", "GetMinimapZoneText", "IsInInstance",
    "GetNumSavedInstances", "GetSavedInstanceInfo", "GetSavedInstanceEncounterInfo", "RequestRaidInfo",
    "C_Map", "C_SuperTrack", "UiMapPoint", "TomTom",
    -- Gamepad
    "C_GamePad", "ConsolePort",
    -- Addons
    "C_AddOns", "GetAddOnMetadata", "IsAddOnLoaded", "LibStub",
}

files["tests/**"] = {
    std = "max+busted",
    allow_defined_top = true,
    globals = { "WoWMock", "LoadAddon" },
    ignore = { "111", "112", "113", "121", "122", "131", "143" },
}
