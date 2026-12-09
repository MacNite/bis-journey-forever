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
L["STATUS_LINE"] = "Version %s · data %s · %d builds · %d items · %d instances"
L["HELP_HEADER"] = "Commands:"
L["HELP_TOGGLE"] = "/bis – open or close the BiS Journey window"
L["HELP_NEXT"] = "/bis next – show your next recommended step"
L["HELP_DEBUG"] = "/bis debug – toggle debug output"
L["HELP_VERSION"] = "/bis version – show version and data status"
L["DEBUG_ON"] = "Debug output enabled."
L["DEBUG_OFF"] = "Debug output disabled."
L["COMPARTMENT_TOOLTIP"] = "Click to open BiS Journey."

-- General / common (M2)
L["YES"] = "Yes"
L["CANCEL"] = "Cancel"
L["ON"] = "On"
L["OFF"] = "Off"
L["NONE"] = "none"
L["DETAILS"] = "Details"
L["VIEW_COMING_SOON"] = "This view is not available yet."
L["HELP_SETTINGS"] = "/bis settings – open the settings"
L["HELP_INSTANCE"] = "/bis instance – show the loot of the current instance"
L["FOOTER_STATUS"] = "BiS Journey %s · data %s"
L["MINIMAP_HINT"] = "Left-click: open/close · Right-click: next step · Shift-click: settings"
L["UP_NEXT"] = "Up next"
L["NEXT_MARKER"] = "next"
L["NO_BUILD_SELECTED"] = "No build selected"
L["PROGRESS_SHORT"] = "%d %% · BiS %d/%d"
L["TIP_BUILD_SELECTOR"] = "Active build. Only the builds you selected for this character are listed (controller: LT / RT)."
L["TIP_PHASE_SELECTOR"] = "Gear phase: pre-raid level 60 or a raid phase."
L["ID_PENDING"] = "ID pending"
L["ID_PENDING_TOOLTIP"] = "This item has no researched item ID yet – it is shown so the list is useful during research."
L["DATA_NOT_VERIFIED"] = "Data not verified yet"

-- Tabs
L["TAB_PAPERDOLL"] = "Paperdoll"
L["TAB_LOOT"] = "Loot"
L["TAB_JOURNEY"] = "Journey"
L["TAB_TRACKER"] = "Tracker"
L["TAB_SETTINGS"] = "Settings"

-- Ranks / statuses
L["RANK_BIS"] = "BiS"
L["RANK_ALT"] = "Alt"
L["RANK_EASY"] = "Easy"
L["STATUS_SHORT_EQUIPPED"] = "eq"
L["STATUS_SHORT_OWNED"] = "own"

-- Controller hints
L["HINT_TABS"] = "Tabs"
L["HINT_CLOSE"] = "Back"
L["HINT_CHANGE"] = "Change"
L["HINT_SELECT"] = "Select"

-- Settings
L["SETTINGS_GENERAL"] = "General"
L["SETTINGS_POPUPS"] = "Dungeon popups"
L["SETTINGS_TOOLTIP"] = "Tooltip & loot"
L["SETTINGS_CONTROLLER"] = "Controller"
L["SETTINGS_PLANNER"] = "Planner & waypoints"
L["SETTINGS_DATA"] = "Data"
L["OPT_MINIMAP"] = "Minimap button"
L["OPT_SCALE"] = "Window scale"
L["OPT_MODEL"] = "3D model in the paperdoll"
L["OPT_SHOW_PENDING"] = "Show entries with pending item ID"
L["OPT_SHOW_UNVERIFIED"] = "Mark unverified data with \"?\""
L["OPT_SYMBOLS"] = "Status symbols"
L["SYMBOLS_ICONS"] = "Icons"
L["SYMBOLS_TEXT"] = "Text"
L["OPT_HIDE_OTHER_FACTION"] = "Hide sources of the other faction"
L["OPT_POPUP_MODE"] = "Popup mode"
L["POPUP_MODE_TOAST"] = "Toast"
L["POPUP_MODE_MODAL"] = "Window"
L["POPUP_MODE_CHAT"] = "Chat only"
L["POPUP_MODE_OFF"] = "Off"
L["OPT_POPUP_ENTER"] = "Summary when entering an instance"
L["OPT_POPUP_BOSS"] = "Show the next boss and its loot"
L["OPT_POPUP_ALTS"] = "Include items for your alts"
L["OPT_POPUP_DURATION"] = "Popup duration"
L["DURATION_STAY"] = "until closed"
L["OPT_POPUP_SOUND"] = "Popup sound"
L["OPT_POPUP_ALL_BOSSES"] = "Show all bosses (also without relevant loot)"
L["OPT_POPUP_NOTHING"] = "Tell me when nothing here is on my lists"
L["OPT_TOOLTIP"] = "BiS Journey lines in item tooltips"
L["OPT_TOOLTIP_ALTS"] = "Show alts in tooltips"
L["OPT_TOOLTIP_RANK"] = "Show rank and build in tooltips"
L["OPT_LOOT_HIGHLIGHT"] = "Highlight list items in loot and roll windows"
L["OPT_LOOT_RANK"] = "Loot alerts from rank"
L["OPT_LOOT_CHAT"] = "Loot alerts in chat"
L["OPT_CONTROLLER_MODE"] = "Controller mode"
L["CONTROLLER_MODE_AUTO"] = "Automatic"
L["CONTROLLER_MODE_NATIVE"] = "Always on"
L["CONTROLLER_MODE_CONSOLEPORT"] = "ConsolePort"
L["CONTROLLER_MODE_OFF"] = "Off"
L["OPT_GLYPHS"] = "Button symbols"
L["GLYPHS_AUTO"] = "Automatic"
L["GLYPHS_XBOX"] = "Xbox"
L["GLYPHS_PLAYSTATION"] = "PlayStation"
L["GLYPHS_TEXT"] = "Text"
L["OPT_HINTS"] = "Button hint bar"
L["OPT_VIBRATION"] = "Vibrate on a BiS drop"
L["OPT_KEYBOARD_NAV"] = "Keyboard navigation (arrow keys, Enter)"
L["TIP_KEYBOARD_NAV"] = "Navigate the open window with the arrow keys, Enter (select), Space (toggle obtained) and Tab (switch tabs) – like with a controller. Keys are only taken while the window is open and you are out of combat."
L["OPT_MAX_PINNED"] = "Maximum pinned goals"
L["OPT_OTHER_WEIGHT"] = "Weight of your other selected builds"
L["TIP_OTHER_WEIGHT"] = "How much upgrades for your non-active builds count in the next-step ranking (active build = 100 %)."
L["OPT_WAYPOINTS"] = "Waypoints"
L["WAYPOINTS_AUTO"] = "Automatic"
L["WAYPOINTS_TOMTOM"] = "TomTom"
L["WAYPOINTS_BLIZZARD"] = "Blizzard map pin"
L["BTN_RUN_SETUP"] = "Run setup again"
L["BTN_RESET_CHAR"] = "Reset this character"
L["BTN_REMOVE_STALE"] = "Remove characters not seen for 180 days"
L["BTN_EXPORT"] = "Export…"
L["BTN_IMPORT"] = "Import…"
L["BTN_OPEN_SETTINGS"] = "Open BiS Journey settings"
L["CONFIRM_RESET_CHAR"] = "Reset builds, progress, pinned goals and route ticks of this character?"
L["CONFIRM_REMOVE_STALE"] = "Remove %d character(s) not seen for more than 180 days?"
L["NO_STALE_CHARS"] = "No stale characters."
L["REMOVED_STALE"] = "%d character(s) removed."
L["DATA_VERSION_LINE"] = "Addon %s · data version %s"
L["DATA_COUNTS_LINE"] = "%d builds (%s) · %d items (%d unverified) · %d pending entries · %d instances"
L["DATA_CHARS_LINE"] = "%d characters known (%d stale)"
L["DATA_INVALID_LINE"] = "Invalid item IDs found in this client: %d (%s)"

-- Key bindings (Options > Keybindings > AddOns)
_G.BINDING_HEADER_BISJOURNEY = "BiS Journey"
_G.BINDING_NAME_BISJOURNEY_TOGGLE = "Open / close BiS Journey"
_G.BINDING_NAME_BISJOURNEY_NEXTSTEP = "Show next step"
_G.BINDING_NAME_BISJOURNEY_INSTANCE = "Show loot of current instance"
