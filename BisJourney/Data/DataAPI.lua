--[[
    BiS Journey – Data/DataAPI.lua
    Read-only access to the generated tables in ns.Data (Meta.lua, World.lua, Items.lua, Builds/*.lua).
    Builds indexes once at OnInitialize: item -> sources, instance/boss -> items, quest -> items, npc -> items,
    faction -> items, profession -> items, reagent -> crafted items, item -> build usage, instanceId / encounterId
    lookups, quest relations (items needing a quest, follow-up quests, instances a quest unlocks). All other modules use this API, never ns.Data directly. ns.Data is never mutated.

    Missing game IDs (instanceId, encounterId, questId, …) are normal while research is ongoing:
    every lookup returns nil for them and callers degrade gracefully.

    Spec: docs/claude/SPEC_LOGIC.md §1
]]
local _, ns = ...
local Util = ns.Util

local DataAPI = ns:NewModule("DataAPI")
ns.DataAPI = DataAPI

local TRASH = "_TRASH"
DataAPI.TRASH = TRASH

local idx -- built by BuildIndexes

local function D()
    return ns.Data or {}
end

local function push(map, key, value)
    if key == nil then
        return
    end
    local list = map[key]
    if not list then
        list = {}
        map[key] = list
    end
    list[#list + 1] = value
end

local function pushUnique(map, key, value)
    if key == nil then
        return
    end
    local list = map[key]
    if not list then
        list = {}
        map[key] = list
    end
    for i = 1, #list do
        if list[i] == value then
            return
        end
    end
    list[#list + 1] = value
end

local function sortedIds(list)
    table.sort(list)
    return list
end

--- (Re)build all indexes. Called at OnInitialize and by tests after swapping ns.Data.
function DataAPI:BuildIndexes()
    local data = D()
    idx = {
        sources = {}, -- itemId -> normalized sources (lazy)
        byInstance = {}, -- instanceKey -> { [bossKey|_TRASH] = {ids} }
        byQuest = {},
        byRequiredQuest = {}, -- questKey -> item ids whose source (or recipe source) needs the quest done
        questFollowUps = {}, -- questKey -> quest keys listing it in `prereqs`
        unlockedBy = {}, -- questKey -> instance keys with `attunement` = questKey
        byNpc = {},
        byFaction = {},
        byProfession = {},
        reagentUsers = {},
        buildUsage = {},
        instanceById = {},
        bossByEncounter = {},
        bossByKey = {}, -- instanceKey -> bossKey -> boss
        phaseList = {},
        buildsByClass = {},
        trackedIds = {}, -- every item id referenced by a build, as reagent or as a dungeon set piece
        setByItem = {}, -- itemId -> set key (Tier 0 / Tier 0.5 piece)
    }

    for key, inst in pairs(data.Instances or {}) do
        if type(inst.instanceId) == "number" then
            idx.instanceById[inst.instanceId] = key
        end
        if inst.attunement then
            pushUnique(idx.unlockedBy, inst.attunement, key)
        end
        local bosses = {}
        idx.bossByKey[key] = bosses
        for _, boss in ipairs(inst.bosses or {}) do
            bosses[boss.key] = boss
            if type(boss.encounterId) == "number" then
                idx.bossByEncounter[boss.encounterId] = { instanceKey = key, bossKey = boss.key, boss = boss }
            end
        end
    end

    local function indexSource(itemId, src)
        local t = src.type
        if t == "drop" and src.instance then
            local inst = idx.byInstance[src.instance]
            if not inst then
                inst = {}
                idx.byInstance[src.instance] = inst
            end
            pushUnique(inst, src.boss or TRASH, itemId)
        elseif t == "quest" then
            pushUnique(idx.byQuest, src.quest, itemId)
        elseif t == "vendor" then
            pushUnique(idx.byNpc, src.npc, itemId)
        elseif t == "craft" then
            pushUnique(idx.byProfession, src.profession, itemId)
            for _, r in ipairs(src.reagents or {}) do
                pushUnique(idx.reagentUsers, r.item, itemId)
                idx.trackedIds[r.item] = true
            end
        elseif t == "trainer" then
            pushUnique(idx.byProfession, src.profession, itemId)
        end
        local req = src.requires
        if req and req.reputation and req.reputation.faction then
            pushUnique(idx.byFaction, req.reputation.faction, itemId)
        end
        if req and req.quest then
            pushUnique(idx.byRequiredQuest, req.quest, itemId)
        end
        if t == "craft" and src.recipe then
            for _, rs in ipairs(src.recipe.sources or {}) do
                if rs.requires and rs.requires.quest then
                    pushUnique(idx.byRequiredQuest, rs.requires.quest, itemId)
                end
            end
        end
    end

    for itemId, item in pairs(data.Items or {}) do
        for _, src in ipairs(item.sources or {}) do
            indexSource(itemId, src)
        end
    end
    for key, quest in pairs(data.Quests or {}) do
        for _, pre in ipairs(quest.prereqs or {}) do
            pushUnique(idx.questFollowUps, pre, key)
        end
    end
    for _, map in ipairs({ idx.unlockedBy, idx.questFollowUps }) do
        for _, list in pairs(map) do
            table.sort(list)
        end
    end
    for _, map in ipairs({ idx.byQuest, idx.byRequiredQuest, idx.byNpc, idx.byFaction, idx.byProfession, idx.reagentUsers }) do
        for _, list in pairs(map) do
            sortedIds(list)
        end
    end
    for _, inst in pairs(idx.byInstance) do
        for _, list in pairs(inst) do
            sortedIds(list)
        end
    end

    for buildKey, build in pairs(data.Builds or {}) do
        push(idx.buildsByClass, build.class, buildKey)
        for phaseKey, phase in pairs(build.phases or {}) do
            for slot, entries in pairs(phase.slots or {}) do
                for _, entry in ipairs(entries) do
                    push(idx.buildUsage, entry.item, { build = buildKey, phase = phaseKey, slot = slot, rank = entry.rank })
                    idx.trackedIds[entry.item] = true
                end
            end
        end
    end
    for _, list in pairs(idx.buildUsage) do
        table.sort(list, function(a, b)
            if a.build ~= b.build then
                return a.build < b.build
            end
            if a.phase ~= b.phase then
                return a.phase < b.phase
            end
            return a.slot < b.slot
        end)
    end

    -- Class build order: classes.json order first, then anything else alphabetically.
    for classKey, list in pairs(idx.buildsByClass) do
        local class = (data.Classes or {})[classKey]
        local order = {}
        for i, key in ipairs(class and class.builds or {}) do
            order[key] = i
        end
        table.sort(list, function(a, b)
            local oa, ob = order[a] or 1000, order[b] or 1000
            if oa ~= ob then
                return oa < ob
            end
            return a < b
        end)
    end

    -- dungeon set pieces are tracked so the Sets view can show what the character owns
    for _, set in pairs(data.Sets or {}) do
        for _, piece in ipairs(set.pieces or {}) do
            for _, id in ipairs(piece.items or {}) do
                idx.trackedIds[id] = true
                idx.setByItem[id] = set.key
            end
        end
    end

    for _, key in ipairs(data.PhaseOrder or {}) do
        idx.phaseList[#idx.phaseList + 1] = key
    end
    if #idx.phaseList == 0 then
        for key in pairs(data.Phases or {}) do
            idx.phaseList[#idx.phaseList + 1] = key
        end
        table.sort(idx.phaseList, function(a, b)
            return ((data.Phases[a].order or 0) < (data.Phases[b].order or 0))
        end)
    end
    return idx
end

function DataAPI:OnInitialize()
    self:BuildIndexes()
    ns:Fire("BJ_DATA_INDEXED")
end

local function I()
    return idx or DataAPI:BuildIndexes()
end

-- ---------------------------------------------------------------------------
-- Records
-- ---------------------------------------------------------------------------

function DataAPI:GetVersion()
    return D().version
end

function DataAPI:GetItem(id)
    return id and (D().Items or {})[id] or nil
end

function DataAPI:GetAllItems()
    return D().Items or {}
end

--- Client name (ItemCache) → data name → "item:<id>".
function DataAPI:GetItemDisplayName(id)
    local cache = ns.ItemCache
    local name = cache and cache.GetClientName and cache:GetClientName(id)
    if name then
        return name
    end
    local item = self:GetItem(id)
    if item and item.name then
        return Util.Loc(item.name)
    end
    return "item:" .. tostring(id)
end

function DataAPI:GetClass(classKey)
    return classKey and (D().Classes or {})[classKey] or nil
end

--- Class record by the client's classFile ("SHAMAN"); the data keys equal the class file names.
function DataAPI:GetClassByFile(classFile)
    return self:GetClass(classFile)
end

function DataAPI:GetClassOrder()
    return D().ClassOrder or {}
end

function DataAPI:GetBuild(key)
    return key and (D().Builds or {})[key] or nil
end

function DataAPI:GetAllBuilds()
    return D().Builds or {}
end

function DataAPI:GetBuildsForClass(classKey)
    return I().buildsByClass[classKey] or {}
end

function DataAPI:GetPhase(key)
    return key and (D().Phases or {})[key] or nil
end

--- Ordered list of phase keys.
function DataAPI:GetPhases()
    return I().phaseList
end

function DataAPI:GetInstance(key)
    return key and (D().Instances or {})[key] or nil
end

function DataAPI:GetAllInstances()
    return D().Instances or {}
end

function DataAPI:GetInstanceByInstanceId(id)
    if type(id) ~= "number" then
        return nil
    end
    local key = I().instanceById[id]
    return key and self:GetInstance(key), key
end

--- Match a localized instance name (any locale) – fallback when instanceId is unknown.
function DataAPI:GetInstanceByName(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    local lower = name:lower()
    for key, inst in pairs(D().Instances or {}) do
        for _, field in ipairs({ "name", "shortName" }) do
            for _, text in pairs(inst[field] or {}) do
                if type(text) == "string" and text:lower() == lower then
                    return inst, key
                end
            end
        end
    end
    return nil
end

function DataAPI:GetBoss(instanceKey, bossKey)
    local bosses = I().bossByKey[instanceKey]
    return bosses and bosses[bossKey] or nil
end

--- Bosses of an instance sorted by order (stable by data order).
function DataAPI:GetBossesSorted(instanceKey)
    local inst = self:GetInstance(instanceKey)
    local list = {}
    for i, boss in ipairs(inst and inst.bosses or {}) do
        list[#list + 1] = { boss = boss, i = i }
    end
    table.sort(list, function(a, b)
        local oa, ob = a.boss.order or 0, b.boss.order or 0
        if oa ~= ob then
            return oa < ob
        end
        return a.i < b.i
    end)
    for i, e in ipairs(list) do
        list[i] = e.boss
    end
    return list
end

--- boss, instanceKey for an encounter id; nil if unknown.
function DataAPI:GetBossByEncounterId(encId)
    if type(encId) ~= "number" then
        return nil
    end
    local e = I().bossByEncounter[encId]
    if e then
        return e.boss, e.instanceKey
    end
    return nil
end

--- Match a localized boss name inside an instance (any locale).
function DataAPI:GetBossByName(instanceKey, name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    local lower = name:lower()
    local inst = self:GetInstance(instanceKey)
    for _, boss in ipairs(inst and inst.bosses or {}) do
        for _, text in pairs(boss.name or {}) do
            if type(text) == "string" and text:lower() == lower then
                return boss
            end
        end
    end
    return nil
end

function DataAPI:GetQuest(key)
    return key and (D().Quests or {})[key] or nil
end

function DataAPI:GetNpc(key)
    return key and (D().Npcs or {})[key] or nil
end

function DataAPI:GetFaction(key)
    return key and (D().Factions or {})[key] or nil
end

function DataAPI:GetAllFactions()
    return D().Factions or {}
end

function DataAPI:GetCurrency(key)
    return key and (D().Currencies or {})[key] or nil
end

function DataAPI:GetAllCurrencies()
    return D().Currencies or {}
end

function DataAPI:GetRoute(key)
    return key and (D().Routes or {})[key] or nil
end

--- Every game quest ID of a quest record (questId first, then altQuestIds); {} when none is known.
function DataAPI:GetQuestIds(key)
    local q = self:GetQuest(key)
    local out = {}
    if not q then
        return out
    end
    if type(q.questId) == "number" then
        out[1] = q.questId
    end
    for _, id in ipairs(q.altQuestIds or {}) do
        if type(id) == "number" then
            out[#out + 1] = id
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Dungeon sets (Tier 0 / Tier 0.5)
-- ---------------------------------------------------------------------------

function DataAPI:GetSet(key)
    return key and (D().Sets or {})[key] or nil
end

--- Sets in data order, optionally only those of one class.
function DataAPI:GetSets(classKey)
    local data = D()
    local list = {}
    for _, key in ipairs(data.SetOrder or {}) do
        local s = (data.Sets or {})[key]
        if s and (classKey == nil or s.class == classKey) then
            list[#list + 1] = s
        end
    end
    return list
end

--- The set of `tier` ("T0" / "T05") for a class, or nil.
function DataAPI:GetClassSet(classKey, tier)
    for _, s in ipairs(self:GetSets(classKey)) do
        if s.tier == tier then
            return s
        end
    end
    return nil
end

--- Dungeon set record the item belongs to (nil if none).
function DataAPI:GetSetForItem(itemId)
    return self:GetSet(I().setByItem[itemId])
end

--- Tier 0.5 questline stages in order.
function DataAPI:GetSetChain()
    return D().SetChain or {}
end

--- Ordered list of weekly records.
function DataAPI:GetWeekly()
    local data = D()
    local list = {}
    local seen = {}
    for _, key in ipairs(data.WeeklyOrder or {}) do
        local rec = (data.Weekly or {})[key]
        if rec then
            list[#list + 1] = rec
            seen[key] = true
        end
    end
    local rest = {}
    for key in pairs(data.Weekly or {}) do
        if not seen[key] then
            rest[#rest + 1] = key
        end
    end
    table.sort(rest)
    for _, key in ipairs(rest) do
        list[#list + 1] = data.Weekly[key]
    end
    return list
end

-- ---------------------------------------------------------------------------
-- Sources
-- ---------------------------------------------------------------------------

local function normalizeSource(self, src, item)
    local n = {
        type = src.type or "other",
        raw = src,
        requires = src.requires,
        instanceKey = src.instance,
        bossKey = src.boss,
        questKey = src.quest,
        npcKey = src.npc,
        profession = src.profession,
        skill = src.skill,
        dropChance = src.dropChance,
    }
    local groupSize = 1
    local side = (src.requires and src.requires.side) or (item and item.side)
    if n.type == "drop" then
        local inst = self:GetInstance(src.instance)
        groupSize = inst and inst.size or 5
        local boss = src.boss and self:GetBoss(src.instance, src.boss)
        n.boss = boss
        n.instance = inst
    elseif n.type == "quest" then
        local quest = self:GetQuest(src.quest)
        n.quest = quest
        groupSize = quest and quest.groupSize or 1
        side = side or (quest and quest.side)
    elseif n.type == "vendor" then
        local npc = self:GetNpc(src.npc)
        n.npc = npc
        side = side or (npc and npc.side)
    end
    n.groupSize = groupSize
    n.side = side or "BOTH"
    return n
end

--- Normalize one raw source table (e.g. a recipe source).
function DataAPI:NormalizeSource(src, item)
    return normalizeSource(self, src, item)
end

--- Normalized sources of an item (cached).
function DataAPI:GetSources(itemId)
    local cache = I().sources
    local list = cache[itemId]
    if list then
        return list
    end
    list = {}
    local item = self:GetItem(itemId)
    for _, src in ipairs(item and item.sources or {}) do
        list[#list + 1] = normalizeSource(self, src, item)
    end
    cache[itemId] = list
    return list
end

--- Normalized recipe sources of a crafted item (first craft source with recipe sources).
function DataAPI:GetRecipeSources(itemId)
    local item = self:GetItem(itemId)
    local list = {}
    for _, src in ipairs(item and item.sources or {}) do
        if src.type == "craft" and src.recipe and src.recipe.sources then
            for _, rs in ipairs(src.recipe.sources) do
                list[#list + 1] = normalizeSource(self, rs, item)
            end
        end
    end
    return list
end

--- Item ids of a boss (bossKey nil = trash).
function DataAPI:GetItemsForBoss(instanceKey, bossKey)
    local inst = I().byInstance[instanceKey]
    return inst and inst[bossKey or TRASH] or {}
end

--- { [bossKey or "_TRASH"] = {ids} }
function DataAPI:GetItemsForInstance(instanceKey)
    return I().byInstance[instanceKey] or {}
end

function DataAPI:GetItemsForQuest(questKey)
    return I().byQuest[questKey] or {}
end

--- Item ids with a source (or recipe source) that requires `questKey` to be completed first.
function DataAPI:GetItemsRequiringQuest(questKey)
    return I().byRequiredQuest[questKey] or {}
end

--- Quest keys that list `questKey` as a prerequisite (next quests of a chain), sorted.
function DataAPI:GetQuestFollowUps(questKey)
    return I().questFollowUps[questKey] or {}
end

--- Instance keys whose attunement is `questKey`, sorted.
function DataAPI:GetInstancesUnlockedBy(questKey)
    return I().unlockedBy[questKey] or {}
end

function DataAPI:GetItemsForNpc(npcKey)
    return I().byNpc[npcKey] or {}
end

function DataAPI:GetItemsForFaction(factionKey)
    return I().byFaction[factionKey] or {}
end

function DataAPI:GetItemsForProfession(prof)
    return I().byProfession[prof] or {}
end

function DataAPI:GetQuestKeysWithItems()
    local keys = {}
    for key in pairs(I().byQuest) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function DataAPI:GetNpcKeysWithItems()
    local keys = {}
    for key in pairs(I().byNpc) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function DataAPI:GetProfessionsWithItems()
    local keys = {}
    for key in pairs(I().byProfession) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function DataAPI:GetFactionKeysWithItems()
    local keys = {}
    for key in pairs(I().byFaction) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

--- Items with world / auction-house / other sources.
function DataAPI:GetWorldItems()
    local list = {}
    for id, item in pairs(D().Items or {}) do
        for _, src in ipairs(item.sources or {}) do
            if src.type == "world" or src.type == "other" then
                list[#list + 1] = id
                break
            end
        end
    end
    table.sort(list)
    return list
end

function DataAPI:GetReagentUsers(reagentId)
    return I().reagentUsers[reagentId] or {}
end

--- { {build=, phase=, slot=, rank=}, ... } from base data.
function DataAPI:GetBuildUsage(itemId)
    return I().buildUsage[itemId] or {}
end

--- Set of every item id referenced by any build or as a reagent.
function DataAPI:GetTrackedIds()
    return I().trackedIds
end

--- Counts for Settings → Data.
function DataAPI:GetStats()
    local data = D()
    local stats = { builds = 0, byStatus = {}, items = 0, unverified = 0, pending = 0, instances = Util.Count(data.Instances) }
    for _, build in pairs(data.Builds or {}) do
        stats.builds = stats.builds + 1
        local s = build.status or "STUB"
        stats.byStatus[s] = (stats.byStatus[s] or 0) + 1
        for _, phase in pairs(build.phases or {}) do
            stats.pending = stats.pending + #(phase.pending or {})
        end
    end
    for _, item in pairs(data.Items or {}) do
        stats.items = stats.items + 1
        if item.verified ~= true then
            stats.unverified = stats.unverified + 1
        end
    end
    return stats
end
