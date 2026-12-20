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
    ui = {
        scale = 1.0,
        backgroundOpacity = 100, -- main window background only, 40–100 % in steps of 5
        point = nil,
        lastTab = "PAPERDOLL",
        showModel = true,
        showPending = true,
        showAlternatives = false, -- ALT / EASY entries on the character page (else: Alternatives tab only)
        showUnverified = true,
        symbolStyle = "ICONS", -- ICONS | TEXT
        skin = "CLASSIC", -- CLASSIC (fantasy frame) | MODERN (flat dark)
        hideOtherFaction = true,
    },
    popups = {
        mode = "TOAST", -- TOAST | MODAL | CHAT | OFF
        onInstanceEnter = true,
        beforeBoss = true,
        includeAlts = true,
        sound = true,
        duration = 12, -- seconds; 0 = stay until dismissed
        point = nil,
        showAllBosses = false,
        nothingHere = true,
    },
    tooltip = { enabled = true, showAlts = true, showRank = true },
    loot = { highlight = true, chatAlert = true, minRank = "ALT" }, -- BIS | ALT | EASY
    controller = {
        mode = "AUTO", -- AUTO | NATIVE | CONSOLEPORT | OFF
        glyphs = "AUTO", -- AUTO | XBOX | PLAYSTATION | TEXT
        hints = true,
        vibration = false,
        keyboardNav = false, -- arrow keys / Enter navigate the window (testing without a pad)
    },
    waypoints = { provider = "AUTO" }, -- AUTO | TOMTOM | BLIZZARD
    planner = { maxPinned = 5, showEasyFirst = false, otherWeight = 0.6 },
    browser = { relevantOnly = true, includeAlts = true, browseClass = "MINE", hideAH = false, category = "DUNGEONS" },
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
    equipped = {}, -- [inventorySlotId] = itemId (last scan, for alt views)
    -- bank / counts are created by Inventory:Scan (no default, so older saves are migrated there)
    manual = {}, -- [itemId] = true (marked obtained) | false (marked not obtained)
    pinned = {}, -- ordered list of goal ids (see Planner)
    routeDone = {}, -- [routeStepKey] = true (manual TASK steps)
    weekly = { resetAt = 0, done = {} },
    professions = {}, -- [PROFESSION] = skill (snapshot)
    reputations = {}, -- [factionKey] = { standing, value } (snapshot for alt views)
    instanceRun = nil, -- current/last run state (InstanceTracker)
}

local MIGRATIONS = {
    -- [2] = function(sv) ... end,
}

local STALE_SECONDS = 180 * 86400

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
    char.stale = nil
    ns.charKey = key
    ns.char = char
    self:MarkStale()
    -- keep the level snapshot current (weekly unlocks at 60, "Reach level 60" step, level-locked items)
    ns:RegisterEvent("PLAYER_LEVEL_UP", self, function(_, _, newLevel)
        DB:UpdateLevel(newLevel)
    end)
end

--- Store the character's level (event argument first: UnitLevel can still report the old level while
--- PLAYER_LEVEL_UP is dispatched) and notify listeners if it changed.
function DB:UpdateLevel(newLevel)
    local c = ns.char
    if not c then
        return
    end
    local level = ns.Compat.Safe(newLevel)
    if type(level) ~= "number" then
        level = ns.Compat.GetPlayerLevel()
    end
    if type(level) ~= "number" or level == c.level then
        return
    end
    c.level = level
    ns:Fire("BJ_LEVEL_CHANGED", level)
    ns:Fire("BJ_WEEKLY_CHANGED", "LEVEL")
end

--- Characters not seen for > 180 days are only marked (never deleted silently).
function DB:MarkStale()
    local now = time()
    for key, c in pairs(ns.db.chars) do
        if key ~= ns.charKey and type(c) == "table" and (c.lastSeen or 0) > 0 and now - c.lastSeen > STALE_SECONDS then
            c.stale = true
        end
    end
end

function DB:CountStale()
    local n = 0
    for _, c in pairs(ns.db.chars) do
        if type(c) == "table" and c.stale then
            n = n + 1
        end
    end
    return n
end

--- Remove characters marked stale (Settings → Data, after confirmation). Returns the count.
function DB:RemoveStale()
    local n = 0
    for key, c in pairs(ns.db.chars) do
        if key ~= ns.charKey and type(c) == "table" and c.stale then
            ns.db.chars[key] = nil
            n = n + 1
        end
    end
    return n
end

--- Reset the current character to defaults (keeps class/faction/level).
function DB:ResetCurrentChar()
    local key = ns.charKey
    local char = Util.ApplyDefaults({}, CHAR_DEFAULTS)
    local old = ns.db.chars[key] or {}
    char.class, char.faction, char.level, char.lastSeen = old.class, old.faction, old.level, time()
    ns.db.chars[key] = char
    ns.char = char
    ns:Fire("BJ_CHAR_RESET")
    ns:Fire("BJ_BUILDS_CHANGED")
    ns:Fire("BJ_INVENTORY_CHANGED", {})
end

--- Characters (key, table) for alt views: every known char except stale ones.
function DB:GetChars(includeStale)
    local list = {}
    for key, c in pairs(ns.db.chars) do
        if type(c) == "table" and (includeStale or not c.stale) then
            list[#list + 1] = key
        end
    end
    table.sort(list)
    return list
end

DB.GLOBAL_DEFAULTS = GLOBAL_DEFAULTS
DB.CHAR_DEFAULTS = CHAR_DEFAULTS
