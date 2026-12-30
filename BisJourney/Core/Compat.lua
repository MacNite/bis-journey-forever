--[[
    BiS Journey – Core/Compat.lua
    The ONLY place that touches version-dependent WoW APIs. Everything else calls ns.Compat.*.

    WoW Forever (interface 16001, codename "Camelot") runs the modern retail client/API family
    with Midnight-era addon restrictions ("secret values"). Classic content, retail UI.
    Every wrapper:
      * prefers the namespaced API (C_Item, C_Container, C_Reputation, C_CurrencyInfo, C_AddOns …),
      * falls back to the legacy global if present,
      * never errors if neither exists (returns nil / a neutral value),
      * never passes a secret value on (Compat.IsSecret → treated as nil) – see docs/FOREVER_CLIENT_NOTES.md.
    Globals are looked up at call time (not cached at load) so the unit tests can swap API shapes.

    Spec: docs/claude/SPEC_LOGIC.md §2
]]
local _, ns = ...

local Compat = {}
ns.Compat = Compat

local G = _G

-- ---------------------------------------------------------------------------
-- Secrets
-- ---------------------------------------------------------------------------

--- true if `value` is a Midnight/Forever secret value that must not be compared, stored or concatenated.
--- The predicate runs before any other operation on `value` (no comparison, not even with nil); a
--- failing predicate counts as secret (unknown is never treated as safe).
function Compat.IsSecret(value)
    local issecretvalue = G.issecretvalue
    if type(issecretvalue) ~= "function" then
        return false
    end
    local ok, result = pcall(issecretvalue, value)
    if not ok then
        return true
    end
    return result == true
end

--- true if the table's fields may be read (Forever `canaccesstable`); missing predicate → true.
function Compat.CanAccessTable(t)
    if type(t) ~= "table" then
        return false
    end
    local canaccesstable = G.canaccesstable
    if type(canaccesstable) ~= "function" then
        return true
    end
    local ok, result = pcall(canaccesstable, t)
    return ok and result == true
end

--- `value`, or nil if it is secret.
function Compat.Safe(value)
    if Compat.IsSecret(value) then
        return nil
    end
    return value
end

local Safe = Compat.Safe

--- pcall a function and return its results (secret results become nil). Returns nil on error/missing fn.
local function try(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local results = { pcall(fn, ...) }
    if not results[1] then
        return nil
    end
    local n = table.maxn(results)
    for i = 2, n do
        results[i] = Safe(results[i])
    end
    return unpack(results, 2, n)
end
Compat.Try = try

--- Resolve "C_Item.GetItemInfo" style paths at call time.
local function api(namespace, name, legacy)
    local ns_ = namespace and G[namespace]
    if type(ns_) == "table" and type(ns_[name]) == "function" then
        return ns_[name]
    end
    if legacy and type(G[legacy]) == "function" then
        return G[legacy]
    end
    return nil
end
Compat.API = api

-- ---------------------------------------------------------------------------
-- Client
-- ---------------------------------------------------------------------------

--- Interface/build info.
function Compat.GetBuildInfo()
    local version, build, date, interface = try(G.GetBuildInfo)
    return { version = version, build = build, date = date, interface = interface }
end

--- true on the WoW Forever client (project ID constant may still be named CAMELOT). Named constants only.
function Compat.IsForever()
    local projectId = G.WOW_PROJECT_ID
    if projectId ~= nil and (projectId == G.WOW_PROJECT_CAMELOT or projectId == G.WOW_PROJECT_FOREVER) then
        return true
    end
    local interface = Compat.GetBuildInfo().interface
    return type(interface) == "number" and interface >= 16000 and interface < 20000
end

function Compat.GetLocale()
    return try(G.GetLocale) or "enUS"
end

function Compat.GetTime()
    return try(G.GetTime) or 0
end

function Compat.InCombat()
    return try(G.InCombatLockdown) == true
end

-- ---------------------------------------------------------------------------
-- Items
-- ---------------------------------------------------------------------------

--- Instant item info (no server round-trip): itemID, itemType, itemSubType, equipLoc, icon, classID, subclassID.
function Compat.GetItemInfoInstant(item)
    if item == nil then
        return nil
    end
    return try(api("C_Item", "GetItemInfoInstant", "GetItemInfoInstant"), item)
end

--- Full item info (name, link, quality, itemLevel, reqLevel, type, subType, stack, equipLoc, icon, …);
--- nil if not cached yet (use ns.ItemCache for async loading).
function Compat.GetItemInfo(item)
    if item == nil then
        return nil
    end
    return try(api("C_Item", "GetItemInfo", "GetItemInfo"), item)
end

function Compat.GetItemIcon(itemId)
    if itemId == nil then
        return nil
    end
    local icon = try(api("C_Item", "GetItemIconByID", "GetItemIcon"), itemId)
    if icon == nil then
        icon = select(5, Compat.GetItemInfoInstant(itemId))
    end
    return icon
end

--- Count of an item in bags (and bank if includeBank and the bank data is cached).
function Compat.GetItemCount(itemId, includeBank)
    if itemId == nil then
        return 0
    end
    local n = try(api("C_Item", "GetItemCount", "GetItemCount"), itemId, includeBank)
    return type(n) == "number" and n or 0
end

--- r, g, b, hex for an item quality.
function Compat.GetItemQualityColor(quality)
    if quality == nil then
        return 1, 1, 1, "ffffffff"
    end
    local r, g, b, hex = try(api("C_Item", "GetItemQualityColor", "GetItemQualityColor"), quality)
    if r then
        return r, g, b, hex
    end
    local colors = G.ITEM_QUALITY_COLORS
    local c = type(colors) == "table" and colors[quality]
    if c then
        return c.r, c.g, c.b, c.hex
    end
    return 1, 1, 1, "ffffffff"
end

function Compat.RequestLoadItemData(itemId)
    return try(api("C_Item", "RequestLoadItemDataByID", nil), itemId)
end

function Compat.DoesItemExist(itemId)
    local fn = api("C_Item", "DoesItemExistByID", nil)
    if fn then
        return try(fn, itemId)
    end
    return nil -- unknown
end

--- Extract the numeric item id from an item link / string. Safe for secret values (→ nil).
function Compat.ItemIdFromLink(link)
    link = Safe(link)
    if type(link) ~= "string" then
        return nil
    end
    local id = link:match("item:(%d+)")
    return id and tonumber(id) or nil
end

-- ---------------------------------------------------------------------------
-- Equipment
-- ---------------------------------------------------------------------------

-- Build slot → inventory slot ids. INVSLOT_* constants are preferred when present (checked lazily).
local SLOT_DEFAULTS = {
    HEAD = { "INVSLOT_HEAD", 1 },
    NECK = { "INVSLOT_NECK", 2 },
    SHOULDER = { "INVSLOT_SHOULDER", 3 },
    CHEST = { "INVSLOT_CHEST", 5 },
    WAIST = { "INVSLOT_WAIST", 6 },
    LEGS = { "INVSLOT_LEGS", 7 },
    FEET = { "INVSLOT_FEET", 8 },
    WRIST = { "INVSLOT_WRIST", 9 },
    HANDS = { "INVSLOT_HAND", 10 },
    FINGER = { "INVSLOT_FINGER1", 11, "INVSLOT_FINGER2", 12 },
    TRINKET = { "INVSLOT_TRINKET1", 13, "INVSLOT_TRINKET2", 14 },
    BACK = { "INVSLOT_BACK", 15 },
    MAIN_HAND = { "INVSLOT_MAINHAND", 16 },
    OFF_HAND = { "INVSLOT_OFFHAND", 17 },
    RANGED = { "INVSLOT_RANGED", 18 },
}

Compat.SLOT_ORDER = {
    "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
    "FINGER", "TRINKET", "MAIN_HAND", "OFF_HAND", "RANGED",
}

Compat.PAIRED_SLOTS = { FINGER = true, TRINKET = true }

-- Same table as SLOT_EQUIPLOCS in tools/build_data.py.
Compat.SLOT_EQUIPLOCS = {
    HEAD = { INVTYPE_HEAD = true },
    NECK = { INVTYPE_NECK = true },
    SHOULDER = { INVTYPE_SHOULDER = true },
    BACK = { INVTYPE_CLOAK = true },
    CHEST = { INVTYPE_CHEST = true, INVTYPE_ROBE = true },
    WRIST = { INVTYPE_WRIST = true },
    HANDS = { INVTYPE_HAND = true },
    WAIST = { INVTYPE_WAIST = true },
    LEGS = { INVTYPE_LEGS = true },
    FEET = { INVTYPE_FEET = true },
    FINGER = { INVTYPE_FINGER = true },
    TRINKET = { INVTYPE_TRINKET = true },
    MAIN_HAND = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_2HWEAPON = true },
    OFF_HAND = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true },
    RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true },
}

--- equipLoc → build slot (first match), e.g. INVTYPE_ROBE → CHEST.
function Compat.SlotForEquipLoc(equipLoc)
    if not equipLoc then
        return nil
    end
    for _, slot in ipairs(Compat.SLOT_ORDER) do
        if Compat.SLOT_EQUIPLOCS[slot][equipLoc] then
            return slot
        end
    end
    return nil
end

--- Inventory slot ids for a build slot (FINGER → {11, 12}).
function Compat.GetSlotIds(slot)
    local def = SLOT_DEFAULTS[slot]
    if not def then
        return {}
    end
    local ids = {}
    for i = 1, #def, 2 do
        local const = G[def[i]]
        ids[#ids + 1] = type(const) == "number" and const or def[i + 1]
    end
    return ids
end

function Compat.GetEquippedItemId(slotId)
    return try(G.GetInventoryItemID, "player", slotId)
end

function Compat.GetEquippedItemLink(slotId)
    return try(G.GetInventoryItemLink, "player", slotId)
end

-- ---------------------------------------------------------------------------
-- Containers
-- ---------------------------------------------------------------------------

function Compat.GetContainerNumSlots(bag)
    local n = try(api("C_Container", "GetContainerNumSlots", "GetContainerNumSlots"), bag)
    return type(n) == "number" and n or 0
end

function Compat.GetContainerItemID(bag, slot)
    return try(api("C_Container", "GetContainerItemID", "GetContainerItemID"), bag, slot)
end

--- Stack size of a container slot (1 if the client does not report one).
function Compat.GetContainerItemCount(bag, slot)
    local fn = api("C_Container", "GetContainerItemInfo")
    if fn then
        local info = try(fn, bag, slot)
        if type(info) == "table" and Compat.CanAccessTable(info) then
            local n = Safe(info.stackCount)
            return type(n) == "number" and n or 1
        end
        return 1
    end
    local _, n = try(G.GetContainerItemInfo, bag, slot)
    return type(n) == "number" and n or 1
end

--- Backpack + equipped bags.
function Compat.GetBagIds()
    local ids = {}
    local numBags = G.NUM_BAG_SLOTS or 4
    local first = 0
    local BagIndex = G.Enum and G.Enum.BagIndex
    if type(BagIndex) == "table" and type(BagIndex.Backpack) == "number" then
        first = BagIndex.Backpack
    end
    for bag = first, first + numBags do
        ids[#ids + 1] = bag
    end
    -- reagent bag (Forever: Enum.BagIndex.ReagentBag = 5) holds tracked reagents
    if type(BagIndex) == "table" and type(BagIndex.ReagentBag) == "number" and BagIndex.ReagentBag > first + numBags then
        ids[#ids + 1] = BagIndex.ReagentBag
    end
    return ids
end

--- Purchased character bank tabs (Forever / tab-based bank), or nil on clients without tabs.
--- C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character) first, else every
--- Enum.BagIndex.CharacterBankTab_<n> constant (unpurchased tabs simply report 0 slots).
function Compat.GetCharacterBankTabIds()
    local Enum_ = G.Enum
    local BagIndex = Enum_ and Enum_.BagIndex
    local fetch = api("C_Bank", "FetchPurchasedBankTabIDs")
    local bankType = Enum_ and Enum_.BankType and Enum_.BankType.Character
    if fetch and bankType ~= nil then
        local list = try(fetch, bankType)
        if type(list) == "table" and Compat.CanAccessTable(list) then
            local ids = {}
            for _, id in ipairs(list) do
                id = Safe(id)
                if type(id) == "number" then
                    ids[#ids + 1] = id
                end
            end
            if #ids > 0 then
                return ids
            end
        end
    end
    if type(BagIndex) == "table" and type(BagIndex.CharacterBankTab_1) == "number" then
        local ids = {}
        local i = 1
        while type(BagIndex["CharacterBankTab_" .. i]) == "number" do
            ids[#ids + 1] = BagIndex["CharacterBankTab_" .. i]
            i = i + 1
        end
        return ids
    end
    return nil
end

--- Bank container + bank bags / character bank tabs (only meaningful while the bank is open).
--- Account (warband) bank tabs are deliberately not included: ownership is per character.
function Compat.GetBankBagIds()
    local ids = {}
    local BagIndex = G.Enum and G.Enum.BagIndex
    local tabs = Compat.GetCharacterBankTabIds()
    if tabs then
        -- Forever 1.60: the bank consists of tabs only; -1 is the keyring there, not the bank.
        if type(BagIndex) == "table" and type(BagIndex.Bank) == "number" then
            ids[1] = BagIndex.Bank
        end
        for _, id in ipairs(tabs) do
            if id ~= ids[1] then
                ids[#ids + 1] = id
            end
        end
        return ids
    end
    local bank = (type(BagIndex) == "table" and BagIndex.Bank) or G.BANK_CONTAINER or -1
    ids[1] = bank
    local numBags = G.NUM_BAG_SLOTS or 4
    local numBank = G.NUM_BANKBAGSLOTS or 7
    for bag = numBags + 1, numBags + numBank do
        ids[#ids + 1] = bag
    end
    return ids
end

-- ---------------------------------------------------------------------------
-- Character
-- ---------------------------------------------------------------------------

function Compat.GetPlayerClass()
    local _, classFile = try(G.UnitClass, "player")
    return classFile
end

function Compat.GetPlayerFaction()
    local faction = try(G.UnitFactionGroup, "player")
    return faction
end

--- "ALLIANCE" | "HORDE" | nil
function Compat.GetPlayerSide()
    local faction = Compat.GetPlayerFaction()
    if faction == "Alliance" then
        return "ALLIANCE"
    elseif faction == "Horde" then
        return "HORDE"
    end
    return nil
end

function Compat.GetPlayerLevel()
    local level = try(G.UnitLevel, "player")
    return type(level) == "number" and level or nil
end

function Compat.GetPlayerName()
    local name = try(G.UnitName, "player")
    return name
end

function Compat.GetMoneyGold()
    local copper = try(G.GetMoney)
    return type(copper) == "number" and copper / 10000 or nil
end

-- ---------------------------------------------------------------------------
-- Talents
-- ---------------------------------------------------------------------------

--- { [tab] = pointsSpent }. GetTalentTabInfo's return shape differs between clients
--- (classic: name, icon, pointsSpent, background; retail-like: id, name, desc, icon, pointsSpent, …):
--- prefer the classic position, else the first small non-negative integer after the name/icon.
--- Forever 1.60 (namespaced only): C_SpecializationInfo.GetSpecializationInfo(tab) returns
--- specId, name, description, icon, role, primaryStat, pointsSpent, … per talent tab.
local function namespacedTabPoints()
    local fn = api("C_SpecializationInfo", "GetSpecializationInfo")
    if not fn then
        return nil
    end
    local numTabs = try(G.GetNumTalentTabs)
    if type(numTabs) ~= "number" or numTabs < 1 then
        local _, _, classId = try(G.UnitClass, "player")
        numTabs = type(classId) == "number" and try(api("C_SpecializationInfo", "GetNumSpecializationsForClassID"), classId) or nil
    end
    if type(numTabs) ~= "number" or numTabs < 1 then
        numTabs = 3
    end
    local points, any = {}, false
    for tab = 1, numTabs do
        local spent = select(7, try(fn, tab))
        if type(spent) == "number" and spent >= 0 then
            points[tab] = spent
            any = true
        else
            points[tab] = 0
        end
    end
    return any and points or nil
end

function Compat.GetTalentTabPoints()
    local GetTalentTabInfo = G.GetTalentTabInfo
    if type(GetTalentTabInfo) ~= "function" then
        return namespacedTabPoints()
    end
    local numTabs = try(G.GetNumTalentTabs) or 3
    if type(numTabs) ~= "number" or numTabs < 1 then
        return nil
    end
    local points = {}
    local any = false
    for tab = 1, numTabs do
        local r = { try(GetTalentTabInfo, tab) }
        local spent
        if type(r[1]) == "string" and type(r[3]) == "number" then
            spent = r[3] -- classic shape
        else
            for i = 3, #r do
                if type(r[i]) == "number" and r[i] >= 0 and r[i] <= 61 and r[i] == math.floor(r[i]) then
                    spent = r[i]
                    break
                end
            end
        end
        points[tab] = spent or 0
        any = any or spent ~= nil
    end
    return any and points or nil
end

function Compat.GetActiveTalentGroup()
    local fn = api("C_SpecializationInfo", "GetActiveSpecGroup", "GetActiveTalentGroup")
    local group = try(fn)
    return type(group) == "number" and group or 1
end

--- Specialization id if the client exposes one (retail GetSpecialization/GetSpecializationInfo), else nil.
function Compat.GetSpecializationId()
    local index = try(api("C_SpecializationInfo", "GetSpecialization", "GetSpecialization"))
    if type(index) ~= "number" then
        return nil
    end
    local id = try(api("C_SpecializationInfo", "GetSpecializationInfo", "GetSpecializationInfo"), index)
    return (type(id) == "number" and id > 0) and id or nil
end

-- ---------------------------------------------------------------------------
-- Professions
-- ---------------------------------------------------------------------------

-- Skill line ids (stable Blizzard constants) → profession key.
Compat.SKILL_LINES = {
    [171] = "ALCHEMY", [164] = "BLACKSMITHING", [333] = "ENCHANTING", [202] = "ENGINEERING",
    [182] = "HERBALISM", [165] = "LEATHERWORKING", [186] = "MINING", [393] = "SKINNING",
    [197] = "TAILORING", [755] = "JEWELCRAFTING", [773] = "INSCRIPTION", [129] = "FIRST_AID",
    [185] = "COOKING", [356] = "FISHING",
}

--- { LEATHERWORKING = 300, ... }. Retail GetProfessions/GetProfessionInfo (skill line ids) first,
--- else classic GetSkillLineInfo with localized names (ns.PROFESSION_LOOKUP, Locales/enUS.lua).
function Compat.GetProfessionSkills()
    local result = {}
    local found = false
    if type(G.GetProfessions) == "function" and type(G.GetProfessionInfo) == "function" then
        local list = { try(G.GetProfessions) }
        for i = 1, 6 do
            local index = list[i]
            if type(index) == "number" then
                local _, _, rank, _, _, _, skillLine = try(G.GetProfessionInfo, index)
                local key = skillLine and Compat.SKILL_LINES[skillLine]
                if key and type(rank) == "number" then
                    result[key] = rank
                    found = true
                end
            end
        end
        if found then
            return result
        end
    end
    if type(G.GetNumSkillLines) == "function" and type(G.GetSkillLineInfo) == "function" then
        local names = ns.PROFESSION_LOOKUP or {}
        local n = try(G.GetNumSkillLines) or 0
        for i = 1, n do
            local name, isHeader, _, rank = try(G.GetSkillLineInfo, i)
            if not isHeader and type(name) == "string" then
                local key = names[name:lower()]
                if key and type(rank) == "number" then
                    result[key] = rank
                end
            end
        end
    end
    return result
end

-- ---------------------------------------------------------------------------
-- Reputation
-- ---------------------------------------------------------------------------

Compat.STANDINGS = { "HATED", "HOSTILE", "UNFRIENDLY", "NEUTRAL", "FRIENDLY", "HONORED", "REVERED", "EXALTED" }
Compat.STANDING_INDEX = {}
for i, s in ipairs(Compat.STANDINGS) do
    Compat.STANDING_INDEX[s] = i
end

--- { standing = 1..8, value, min, max, name } or nil.
function Compat.GetFactionStanding(factionId)
    if type(factionId) ~= "number" then
        return nil
    end
    local fn = api("C_Reputation", "GetFactionDataByID", nil)
    if fn then
        local data = try(fn, factionId)
        if type(data) == "table" and type(data.reaction) == "number" then
            return {
                standing = data.reaction,
                value = Safe(data.currentStanding) or 0,
                min = Safe(data.currentReactionThreshold) or 0,
                max = Safe(data.nextReactionThreshold) or 0,
                name = Safe(data.name),
            }
        end
    end
    if type(G.GetFactionInfoByID) == "function" then
        local name, _, standingId, barMin, barMax, barValue = try(G.GetFactionInfoByID, factionId)
        if type(standingId) == "number" then
            return { standing = standingId, value = barValue or 0, min = barMin or 0, max = barMax or 0, name = name }
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Currency
-- ---------------------------------------------------------------------------

--- Amount for a currency record from ns.Data.Currencies (GOLD / CURRENCY / ITEM / UNKNOWN → nil).
function Compat.GetCurrencyAmount(record)
    if type(record) ~= "table" then
        return nil
    end
    if record.kind == "GOLD" or record.key == "GOLD" then
        return Compat.GetMoneyGold()
    elseif record.kind == "CURRENCY" and type(record.currencyId) == "number" then
        local fn = api("C_CurrencyInfo", "GetCurrencyInfo", nil)
        if fn then
            local info = try(fn, record.currencyId)
            if type(info) == "table" then
                return Safe(info.quantity)
            end
        end
        if type(G.GetCurrencyInfo) == "function" then
            local _, amount = try(G.GetCurrencyInfo, record.currencyId)
            return type(amount) == "number" and amount or nil
        end
        return nil
    elseif record.kind == "ITEM" and type(record.itemId) == "number" then
        return Compat.GetItemCount(record.itemId, true)
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Quests
-- ---------------------------------------------------------------------------

--- Is the spell (e.g. a craft spell) known by the player? nil when it cannot be determined.
function Compat.IsSpellKnown(spellId)
    if type(spellId) ~= "number" then
        return nil
    end
    local fn = G.IsPlayerSpell or G.IsSpellKnown
    if type(fn) ~= "function" then
        return nil
    end
    local known = try(fn, spellId)
    if known == nil then
        return nil
    end
    return known == true
end

function Compat.IsQuestCompleted(questId)
    if type(questId) ~= "number" then
        return nil
    end
    local fn = api("C_QuestLog", "IsQuestFlaggedCompleted", "IsQuestFlaggedCompleted")
    if fn then
        return try(fn, questId) == true
    end
    if type(G.GetQuestsCompleted) == "function" then
        local done = try(G.GetQuestsCompleted)
        return type(done) == "table" and done[questId] == true
    end
    return nil
end

function Compat.IsOnQuest(questId)
    if type(questId) ~= "number" then
        return nil
    end
    local fn = api("C_QuestLog", "IsOnQuest", nil)
    if fn then
        return try(fn, questId) == true
    end
    fn = api("C_QuestLog", "GetLogIndexForQuestID", "GetQuestLogIndexByID")
    if fn then
        local index = try(fn, questId)
        return type(index) == "number" and index > 0
    end
    return nil
end

function Compat.GetQuestTitle(questId)
    if type(questId) ~= "number" then
        return nil
    end
    return try(api("C_QuestLog", "GetTitleForQuestID", nil), questId)
end

-- ---------------------------------------------------------------------------
-- Instances / map
-- ---------------------------------------------------------------------------

function Compat.IsInInstance()
    local inInstance, instanceType = try(G.IsInInstance)
    return inInstance == true or inInstance == 1, instanceType
end

--- { name, instanceType, difficultyId, maxPlayers, instanceId } – every field secret-safe (nil if secret).
function Compat.GetInstanceInfo()
    local name, instanceType, difficultyId, _, maxPlayers, _, _, instanceId = try(G.GetInstanceInfo)
    return {
        name = type(name) == "string" and name or nil,
        instanceType = type(instanceType) == "string" and instanceType or nil,
        difficultyId = type(difficultyId) == "number" and difficultyId or nil,
        maxPlayers = type(maxPlayers) == "number" and maxPlayers or nil,
        instanceId = type(instanceId) == "number" and instanceId or nil,
    }
end

function Compat.GetSubZone()
    local text = try(G.GetSubZoneText)
    if type(text) == "string" and text ~= "" then
        return text
    end
    return nil
end

function Compat.GetZone()
    local text = try(G.GetRealZoneText) or try(G.GetZoneText)
    return type(text) == "string" and text ~= "" and text or nil
end

function Compat.GetPlayerMapId()
    local id = try(api("C_Map", "GetBestMapForUnit", nil), "player")
    return type(id) == "number" and id or nil
end

function Compat.GetMapName(uiMapId)
    if type(uiMapId) ~= "number" then
        return nil
    end
    local info = try(api("C_Map", "GetMapInfo", nil), uiMapId)
    return type(info) == "table" and Safe(info.name) or nil
end

-- Zone name → uiMapID, for data points that have coordinates but no uiMapId yet (data/README: never guess
-- IDs – the client answers instead). Built once from the map tree: start at the player's map (or the
-- client's fallback world map), walk up to the root, list every descendant. Zone maps win over other map
-- types with the same name. Names are compared case-insensitively.
local mapNameIndex

local function mapKey(name)
    return type(name) == "string" and name:lower():gsub("^%s+", ""):gsub("%s+$", "") or nil
end

local function buildMapNameIndex()
    local getInfo = api("C_Map", "GetMapInfo", nil)
    local getChildren = api("C_Map", "GetMapChildrenInfo", nil)
    if not getInfo or not getChildren then
        return nil
    end
    local start = Compat.GetPlayerMapId() or try(api("C_Map", "GetFallbackWorldMapID", nil))
    if type(start) ~= "number" then
        return nil
    end
    local root, guard = start, 0
    while guard < 20 do
        guard = guard + 1
        local info = try(getInfo, root)
        local parent = type(info) == "table" and Safe(info.parentMapID)
        if type(parent) ~= "number" or parent == 0 or parent == root then
            break
        end
        root = parent
    end
    local children = try(getChildren, root, nil, true)
    if type(children) ~= "table" then
        return nil
    end
    local enum = G.Enum and G.Enum.UIMapType
    local zoneType = enum and enum.Zone
    local index, isZone = {}, {}
    for _, info in ipairs(children) do
        local key = type(info) == "table" and mapKey(Safe(info.name))
        local id = key and Safe(info.mapID)
        if key and key ~= "" and type(id) == "number" then
            local zone = zoneType ~= nil and Safe(info.mapType) == zoneType
            if index[key] == nil or (zone and not isZone[key]) then
                index[key] = id
                isZone[key] = zone
            end
        end
    end
    return index
end

--- uiMapID of a zone by its (localized) name, or nil. "Subzone, Zone" also tries the part after the comma.
function Compat.FindMapIdByName(name)
    local key = mapKey(name)
    if not key or key == "" then
        return nil
    end
    if not mapNameIndex then
        mapNameIndex = buildMapNameIndex()
        if not mapNameIndex then
            return nil -- API missing or no map yet: try again next time
        end
    end
    local id = mapNameIndex[key]
    if not id then
        local outer = key:match(",%s*([^,]+)$")
        id = outer and mapNameIndex[mapKey(outer)]
    end
    return id
end

--- Tests / map data reload.
function Compat.ResetMapNameIndex()
    mapNameIndex = nil
end

function Compat.RequestRaidInfo()
    try(G.RequestRaidInfo)
end

--- Normalized saved instance list:
--- { { name, instanceId?, reset, locked, numEncounters, encounters = { {name, killed} } } }
function Compat.GetSavedInstances()
    local list = {}
    local num = try(G.GetNumSavedInstances)
    if type(num) ~= "number" then
        return list
    end
    for i = 1, num do
        local r = { try(G.GetSavedInstanceInfo, i) }
        -- name, lockoutId, reset, difficultyId, locked, extended, instanceIDMostSig, isRaid, maxPlayers,
        -- difficultyName, numEncounters, encounterProgress, extendDisabled, instanceId
        if type(r[1]) == "string" then
            local entry = {
                name = r[1],
                reset = type(r[3]) == "number" and r[3] or nil,
                locked = r[5] == true,
                isRaid = r[8] == true,
                numEncounters = type(r[11]) == "number" and r[11] or 0,
                progress = type(r[12]) == "number" and r[12] or 0,
                instanceId = type(r[14]) == "number" and r[14] or nil,
                encounters = {},
            }
            for e = 1, entry.numEncounters do
                local bossName, _, killed = try(G.GetSavedInstanceEncounterInfo, i, e)
                if type(bossName) == "string" then
                    entry.encounters[#entry.encounters + 1] = { name = bossName, killed = killed == true }
                end
            end
            list[#list + 1] = entry
        end
    end
    return list
end

-- Loot window / group loot (secret-safe: non-string links are treated as unknown)
function Compat.GetNumLootItems()
    local n = try(G.GetNumLootItems)
    return type(n) == "number" and n or 0
end

function Compat.GetLootSlotLink(slot)
    local link = try(G.GetLootSlotLink, slot)
    return type(link) == "string" and link or nil
end

function Compat.GetLootRollItemLink(rollId)
    local link = try(G.GetLootRollItemLink, rollId)
    return type(link) == "string" and link or nil
end

function Compat.CanSetUserWaypoint(uiMapId)
    if type(uiMapId) ~= "number" then
        return false
    end
    local fn = api("C_Map", "CanSetUserWaypointOnMap", nil)
    if not fn or not G.UiMapPoint then
        return false
    end
    return try(fn, uiMapId) == true
end

--- Blizzard user waypoint + super-track. Returns true on success.
function Compat.SetUserWaypoint(uiMapId, x, y)
    if not Compat.CanSetUserWaypoint(uiMapId) or type(x) ~= "number" or type(y) ~= "number" then
        return false
    end
    local UiMapPoint = G.UiMapPoint
    local point = try(UiMapPoint and UiMapPoint.CreateFromCoordinates, uiMapId, x, y)
    if not point then
        return false
    end
    local ok = pcall(G.C_Map.SetUserWaypoint, point)
    if ok and G.C_SuperTrack and G.C_SuperTrack.SetSuperTrackedUserWaypoint then
        pcall(G.C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    end
    return ok
end

-- ---------------------------------------------------------------------------
-- Time
-- ---------------------------------------------------------------------------

function Compat.GetServerTime()
    local t = try(G.GetServerTime)
    if type(t) == "number" then
        return t
    end
    return (G.time and G.time()) or os.time()
end

function Compat.GetSecondsUntilWeeklyReset()
    local s = try(api("C_DateAndTime", "GetSecondsUntilWeeklyReset", nil))
    return type(s) == "number" and s or nil
end

-- ---------------------------------------------------------------------------
-- Tooltip
-- ---------------------------------------------------------------------------

--- fn(tooltip, itemId) for every item tooltip. Returns the mechanism used ("processor" | "script" | nil).
function Compat.AddItemTooltipPostCall(fn)
    local TDP = G.TooltipDataProcessor
    local Enum_ = G.Enum
    if TDP and TDP.AddTooltipPostCall and Enum_ and Enum_.TooltipDataType and Enum_.TooltipDataType.Item then
        local ok = pcall(TDP.AddTooltipPostCall, Enum_.TooltipDataType.Item, function(tooltip, data)
            if tooltip and tooltip.IsForbidden and tooltip:IsForbidden() then
                return
            end
            local id
            if type(data) == "table" and Compat.CanAccessTable(data) then
                local ok, v = pcall(function() return data.id end)
                id = ok and Safe(v) or nil
            end
            if type(id) ~= "number" and tooltip and tooltip.GetItem then
                local _, link = tooltip:GetItem()
                id = Compat.ItemIdFromLink(link)
            end
            if type(id) == "number" then
                fn(tooltip, id)
            end
        end)
        if ok then
            return "processor"
        end
    end
    local tip = G.GameTooltip
    if tip and tip.HookScript then
        local hooked = false
        for _, t in ipairs({ G.GameTooltip, G.ItemRefTooltip }) do
            if t and t.HookScript then
                local ok = pcall(t.HookScript, t, "OnTooltipSetItem", function(tooltip)
                    if tooltip.IsForbidden and tooltip:IsForbidden() then
                        return
                    end
                    local _, link = tooltip:GetItem()
                    local id = Compat.ItemIdFromLink(link)
                    if id then
                        fn(tooltip, id)
                    end
                end)
                hooked = hooked or ok
            end
        end
        if hooked then
            return "script"
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------

--- Register a canvas category in the Blizzard settings panel. Returns the category (or true) / nil.
function Compat.RegisterSettingsCategory(frame, name)
    local S = G.Settings
    if S and S.RegisterCanvasLayoutCategory and S.RegisterAddOnCategory then
        local ok, category = pcall(S.RegisterCanvasLayoutCategory, frame, name)
        if ok and category then
            pcall(S.RegisterAddOnCategory, category)
            return category
        end
    end
    if type(G.InterfaceOptions_AddCategory) == "function" then
        frame.name = name
        local ok = pcall(G.InterfaceOptions_AddCategory, frame)
        return ok or nil
    end
    return nil
end

function Compat.OpenSettingsCategory(category)
    local S = G.Settings
    if S and S.OpenToCategory and type(category) == "table" then
        local id = category.GetID and category:GetID() or category.ID
        return pcall(S.OpenToCategory, id)
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Gamepad
-- ---------------------------------------------------------------------------

function Compat.IsGamePadEnabled()
    local fn = api("C_GamePad", "IsEnabled", nil)
    return try(fn) == true
end

--- true if a gamepad device is currently connected/active.
function Compat.IsGamePadActive()
    local fn = api("C_GamePad", "GetActiveDeviceID", nil)
    local id = try(fn)
    return type(id) == "number" and id >= 0
end

--- Native Forever Beta interface is distinct from the hardware setting.
--- nil means the client does not expose a readable capability.
function Compat.IsNativeGamepadUIEnabled()
    local value = try(api("InputUtil", "IsGamepadUIEnabled", nil))
    if type(value) == "boolean" then return value end
end

--- Observe native UI focus without touching Blizzard's secure input/binding stack.
function Compat.GetNativeGamepadFocus()
    local mode = Safe(G.GamepadMode)
    if not Compat.CanAccessTable(mode) then return nil end
    local manager = Safe(mode.FrameControlsManager)
    if not Compat.CanAccessTable(manager) then return nil end
    local frame = try(manager.GetActiveFrame, manager)
    if not Compat.CanAccessTable(frame) then return nil end
    local shown = try(frame.IsShown, frame)
    if shown == true then return frame end
end

function Compat.SetVibration(kind, intensity)
    local fn = api("C_GamePad", "SetVibration", nil)
    if fn then
        return pcall(fn, kind or "Low", intensity or 0.5)
    end
    return false
end

function Compat.FrameSupportsGamePad(frame)
    return type(frame) == "table" and type(frame.EnableGamePadButton) == "function"
end

-- ---------------------------------------------------------------------------
-- Addons / timers
-- ---------------------------------------------------------------------------

function Compat.IsAddOnLoaded(name)
    local fn = api("C_AddOns", "IsAddOnLoaded", "IsAddOnLoaded")
    local loaded = try(fn, name)
    return loaded == true or loaded == 1
end

function Compat.After(seconds, fn)
    local T = G.C_Timer
    if T and T.After then
        T.After(seconds, fn)
        return true
    end
    fn()
    return false
end

function Compat.NewTicker(seconds, fn, iterations)
    local T = G.C_Timer
    if T and T.NewTicker then
        return T.NewTicker(seconds, fn, iterations)
    end
    return nil
end

--- Debounce helper: returns a function that schedules `fn` once after `delay` (coalescing calls).
function Compat.Debounce(delay, fn)
    local pending = false
    return function()
        if pending then
            return
        end
        pending = true
        Compat.After(delay, function()
            pending = false
            fn()
        end)
    end
end
