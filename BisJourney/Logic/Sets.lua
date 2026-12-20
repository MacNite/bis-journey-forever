--[[
    BiS Journey – Logic/Sets.lua
    Dungeon sets (Tier 0 / Tier 0.5) and the Tier 0.5 questline for the Sets view. No frames.

      Sets:GetClassSets(classKey)             → t0, t05 set records (either may be nil)
      Sets:IsQuestDone(questKey)              → true | false | nil (no game ID known → cannot be detected)
      Sets:GetPieceState(set, slot, charKey?) → { slot, items = { {item, role, status} }, owned = itemId|nil,
                                                  status = "EQUIPPED"|"OWNED"|nil }
      Sets:GetSetProgress(set, charKey?)      → owned, total
      Sets:GetPreferredVariant(set)           → index into set.variants matching the role of the active (or first
                                                selected) build of the set's class, or nil
      Sets:GetChain(classKey, side?)          → { stages = { stage... }, next = { stage = i, step = j } | nil,
                                                  side, t0, t05 }
        stage = { key, name, note, slots, done = true|false|nil, turnIn = questKey|nil,
                  steps = { { quests = {keys for the side}, anyOf, turnIn, done = true|false|nil } },
                  base = { {slot, item, status} } (Tier 0 pieces handed in), reward = { pieceState... } }

    A step counts as done when any of its quests is completed (faction variants and anyOf alternatives are
    alternatives), or when a later step of the questline is done (the chain is linear). A stage is done when
    its turn-in quest is completed or every Tier 0.5 piece of the stage is owned.

    Spec: docs/claude/SPEC_LOGIC.md §9.1
]]
local _, ns = ...
local Compat = ns.Compat

local Sets = ns:NewModule("Sets")
ns.Sets = Sets

function Sets:GetClassSets(classKey)
    local API = ns.DataAPI
    return API:GetClassSet(classKey, "T0"), API:GetClassSet(classKey, "T05")
end

function Sets:IsQuestDone(questKey)
    local ids = ns.DataAPI:GetQuestIds(questKey)
    if #ids == 0 then
        return nil
    end
    local result = nil
    for _, id in ipairs(ids) do
        local done = Compat.IsQuestCompleted(id)
        if done == true then
            return true
        elseif done == false then
            result = false
        end
    end
    return result
end

--- Quest keys of `list` available to `side` (records without side are available to both).
function Sets:ForSide(list, side)
    local out = {}
    for _, key in ipairs(list or {}) do
        local q = ns.DataAPI:GetQuest(key)
        local qs = q and q.side
        if not side or not qs or qs == "BOTH" or qs == side then
            out[#out + 1] = key
        end
    end
    return out
end

local function statusRank(s)
    return s == "EQUIPPED" and 2 or (s == "OWNED" and 1 or 0)
end

function Sets:GetPieceState(set, slot, charKey)
    local state = { slot = slot, items = {} }
    if not set then
        return state
    end
    for _, piece in ipairs(set.pieces or {}) do
        if piece.slot == slot then
            for i, id in ipairs(piece.items or {}) do
                local st = ns.Inventory:GetStatus(id, charKey)
                state.items[#state.items + 1] = { item = id, role = set.variants and set.variants[i] or nil, status = st }
                if statusRank(st) > statusRank(state.status) then
                    state.status, state.owned = st, id
                end
            end
        end
    end
    return state
end

function Sets:GetSetProgress(set, charKey)
    local owned, total = 0, 0
    for _, piece in ipairs(set and set.pieces or {}) do
        total = total + 1
        if self:GetPieceState(set, piece.slot, charKey).owned then
            owned = owned + 1
        end
    end
    return owned, total
end

local ROLE_VARIANT = { TANK = "TANK", HEALER = "HEALER", DPS_MELEE = "MELEE", DPS_CASTER = "CASTER", DPS_RANGED = "RANGED" }
Sets.ROLE_VARIANT = ROLE_VARIANT

function Sets:GetPreferredVariant(set)
    if not (set and set.variants and ns.Builds) then
        return nil
    end
    local function classOf(key)
        local b = key and ns.DataAPI:GetBuild(key)
        return b and b.class, b
    end
    local cls, build = classOf(ns.Builds:GetActive())
    if cls ~= set.class then
        build = nil
        for _, key in ipairs(ns.Builds:GetSelected()) do
            local c, b = classOf(key)
            if c == set.class then
                build = b
                break
            end
        end
    end
    local want = build and ROLE_VARIANT[build.role]
    for i, role in ipairs(set.variants) do
        if role == want then
            return i
        end
    end
    return nil
end

--- Combined state of alternatives: true if any is done, false if at least one is detectably open, else nil.
local function anyDone(self, keys)
    local result = nil
    for _, key in ipairs(keys) do
        local d = self:IsQuestDone(key)
        if d == true then
            return true
        elseif d == false then
            result = false
        end
    end
    return result
end

local function turnInFor(t05, stageKey, side)
    for _, ti in ipairs(t05 and t05.turnIns or {}) do
        if ti.stage == stageKey then
            local q = ti.quests or {}
            if side then
                return q[side]
            end
            return q.ALLIANCE or q.HORDE
        end
    end
    return nil
end

function Sets:GetChain(classKey, side)
    side = side or Compat.GetPlayerSide()
    local t0, t05 = self:GetClassSets(classKey)
    local out = { stages = {}, side = side, t0 = t0, t05 = t05 }
    if not t05 then
        return out
    end
    out.preferred = self:GetPreferredVariant(t05)
    for _, st in ipairs(ns.DataAPI:GetSetChain()) do
        local stage = { key = st.stage, name = st.name, note = st.note, slots = st.slots or {}, steps = {},
                        base = {}, reward = {} }
        stage.turnIn = turnInFor(t05, st.stage, side)
        for _, step in ipairs(st.steps or {}) do
            local s = { anyOf = step.anyOf, note = step.note }
            if step.turnIn then
                s.turnIn = true
                s.quests = stage.turnIn and { stage.turnIn } or {}
            else
                s.quests = self:ForSide(step.quests, side)
            end
            if #s.quests > 0 then
                s.done = anyDone(self, s.quests) -- true | false | nil (keep false: detectable but open)
            end
            stage.steps[#stage.steps + 1] = s
        end
        local allOwned = #stage.slots > 0
        for _, slot in ipairs(stage.slots) do
            local base = self:GetPieceState(t0, slot)
            stage.base[#stage.base + 1] = { slot = slot, item = base.items[1] and base.items[1].item, status = base.status }
            local reward = self:GetPieceState(t05, slot)
            stage.reward[#stage.reward + 1] = reward
            if not reward.owned then
                allOwned = false
            end
        end
        local last = stage.steps[#stage.steps]
        stage.done = (last and last.done) or nil
        if allOwned then
            stage.done = true
        end
        out.stages[#out.stages + 1] = stage
    end
    -- the chain is linear: a done step (or stage) implies everything before it is done
    local later = false
    for i = #out.stages, 1, -1 do
        local stage = out.stages[i]
        if later then
            stage.done = true
        end
        local laterStep = stage.done == true
        for j = #stage.steps, 1, -1 do
            local s = stage.steps[j]
            if laterStep then
                s.done = true
            elseif s.done then
                laterStep = true
            end
        end
        if laterStep then
            later = true
        end
    end
    for i, stage in ipairs(out.stages) do
        if not stage.done then
            for j, s in ipairs(stage.steps) do
                if not s.done then
                    out.next = { stage = i, step = j }
                    return out
                end
            end
        end
    end
    return out
end
