--[[
    BiS Journey – Locales/enUS.lua
    Base locale: every UI string key must be defined here. Other locales override.
    Data texts (item/boss/quest names) come from data/*.json (localizedString), not from here.
]]
local _, ns = ...
local L = ns.L

-- Client profession names (classic GetSkillLineInfo fallback) → profession key. Both languages on every client.
ns.PROFESSION_LOOKUP = {
    alchemy = "ALCHEMY", alchimie = "ALCHEMY",
    blacksmithing = "BLACKSMITHING", schmiedekunst = "BLACKSMITHING",
    enchanting = "ENCHANTING", verzauberkunst = "ENCHANTING",
    engineering = "ENGINEERING", ingenieurskunst = "ENGINEERING",
    herbalism = "HERBALISM", ["kräuterkunde"] = "HERBALISM",
    leatherworking = "LEATHERWORKING", lederverarbeitung = "LEATHERWORKING",
    mining = "MINING", bergbau = "MINING",
    skinning = "SKINNING", ["kürschnerei"] = "SKINNING",
    tailoring = "TAILORING", schneiderei = "TAILORING",
    jewelcrafting = "JEWELCRAFTING", juwelierskunst = "JEWELCRAFTING",
    inscription = "INSCRIPTION", inschriftenkunde = "INSCRIPTION",
    ["first aid"] = "FIRST_AID", ["erste hilfe"] = "FIRST_AID",
    cooking = "COOKING", kochkunst = "COOKING",
    fishing = "FISHING", angeln = "FISHING",
}

L["ADDON_TITLE"] = "BiS Journey"
L["SKELETON_NOTICE"] = "Skeleton build – the user interface is not implemented yet."
L["STATUS_LINE"] = "Version %s · data %s · %d builds · %d items · %d instances"
L["HELP_HEADER"] = "Commands:"
L["HELP_TOGGLE"] = "/bis – open or close the BiS Journey window"
L["HELP_NEXT"] = "/bis next – show your next recommended step"
L["HELP_DEBUG"] = "/bis debug – toggle debug output"
L["HELP_VERSION"] = "/bis version – show version and data status"
L["DEBUG_ON"] = "Debug output enabled."
L["DEBUG_OFF"] = "Debug output disabled."
L["COMPARTMENT_TOOLTIP"] = "Click to open BiS Journey."

-- Key bindings (Options > Keybindings > AddOns)
_G.BINDING_HEADER_BISJOURNEY = "BiS Journey"
_G.BINDING_NAME_BISJOURNEY_TOGGLE = "Open / close BiS Journey"
_G.BINDING_NAME_BISJOURNEY_NEXTSTEP = "Show next step"
_G.BINDING_NAME_BISJOURNEY_INSTANCE = "Show loot of current instance"
