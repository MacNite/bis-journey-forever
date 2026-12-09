--[[
    BiS Journey – Core/DB.lua
    SavedVariables (account-wide): BisJourneyDB. Everything lives in ONE table so that
    alt-awareness ("also needed by your alts") works without extra SavedVariables.

    Layout (schemaVersion 1) – full description in docs/claude/SPEC_LOGIC.md §3:
      BisJourneyDB = {
        schemaVersion = 1,
        global = { settings… },             -- account-wide options
        customLists = { [buildKey] = … },   -- user overrides (Logic/CustomLists.lua)
        chars = { ["Name-Realm"] = { … } }, -- per-character state & snapshot
      }
    Migrations: add a function to MIGRATIONS[n] that upgrades n-1 -> n. Never delete user data silently.
]]
local _, ns = ...
local Util = ns.Util

local DB = ns:NewModule("DB")

local SCHEMA_VERSION = 1

local GLOBAL_DEFAULTS = {
    debug = false,
    minimap = { hide = false, minimapPos = 210 }, -- LibDBIcon storage format
    ui = { scale = 1.0, point = nil, lastTab = "PAPERDOLL", showModel = true },
    popups = {
        mode = "TOAST", -- TOAST | MODAL | CHAT | OFF
        onInstanceEnter = true,
        beforeBoss = true,
        includeAlts = true,
        sound = true,
        duration = 12, -- seconds; 0 = stay until dismissed
        point = nil,
    },
    tooltip = { enabled = true, showAlts = true, showRank = true },
    loot = { highlight = true, chatAlert = true, minRank = "ALT" }, -- BIS | ALT | EASY
    controller = {
        mode = "AUTO", -- AUTO | NATIVE | CONSOLEPORT | OFF
        glyphs = "AUTO", -- AUTO | XBOX | PLAYSTATION | TEXT
        hints = true,
        vibration = false,
    },
    waypoints = { provider = "AUTO" }, -- AUTO | TOMTOM | BLIZZARD
    planner = { maxPinned = 5, showEasyFirst = false },
}

local CHAR_DEFAULTS = {
    onboarded = false,
    class = nil,
    faction = nil,
    level = nil,
    lastSeen = 0,
    builds = {}, -- [buildKey] = true (selected builds)
    activeBuild = nil,
    phase = "PRERAID",
    talentGroupBuilds = {}, -- [talentGroupIndex] = buildKey (dual spec link)
    owned = {}, -- [itemId] = "EQUIPPED" | "BAGS" | "BANK" (last scan)
    manual = {}, -- [itemId] = true (marked obtained) | false (marked not obtained)
    pinned = {}, -- ordered list of goal ids (see Planner)
    routeDone = {}, -- [routeStepKey] = true (manual TASK steps)
    weekly = { resetAt = 0, done = {} },
    professions = {}, -- [PROFESSION] = skill (snapshot)
    instanceRun = nil, -- current/last run state (InstanceTracker)
}

local MIGRATIONS = {
    -- [2] = function(sv) ... end,
}

local function charKey()
    local name = UnitName("player")
    local realm = (GetNormalizedRealmName and GetNormalizedRealmName()) or GetRealmName() or "?"
    return (name or "?") .. "-" .. realm
end

function DB:OnInitialize()
    local sv = _G.BisJourneyDB
    if type(sv) ~= "table" then
        sv = {}
        _G.BisJourneyDB = sv
    end
    sv.schemaVersion = sv.schemaVersion or SCHEMA_VERSION
    for v = sv.schemaVersion + 1, SCHEMA_VERSION do
        if MIGRATIONS[v] then
            MIGRATIONS[v](sv)
        end
        sv.schemaVersion = v
    end
    sv.global = Util.ApplyDefaults(sv.global or {}, GLOBAL_DEFAULTS)
    sv.customLists = sv.customLists or {}
    sv.chars = sv.chars or {}
    ns.db = sv
end

function DB:OnEnable()
    local key = charKey()
    local char = Util.ApplyDefaults(ns.db.chars[key] or {}, CHAR_DEFAULTS)
    ns.db.chars[key] = char
    local _, classFile = UnitClass("player")
    char.class = classFile
    char.faction = UnitFactionGroup("player")
    char.level = UnitLevel("player")
    char.lastSeen = time()
    ns.charKey = key
    ns.char = char
end

DB.GLOBAL_DEFAULTS = GLOBAL_DEFAULTS
DB.CHAR_DEFAULTS = CHAR_DEFAULTS
