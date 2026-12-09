--[[
    BiS Journey – Logic/ExportImport.lua
    Export/import of custom lists, build selection and pinned goals as copy-paste strings
    (Core/Serializer.lua). No frames; the dialog lives in UI/ExportDialog.lua.

      Export(kind) → string            kind = "CUSTOMLISTS" | "SELECTION" | "PROFILE"
      Preview(str) → preview | nil, errorKey
          preview = { kind, addon, data, clean = <sanitized payload>, skipped = { "text", … },
                      counts = { builds, slots, entries, selection, pins } }
      Apply(preview) → true            replaces the custom lists of every imported build (other builds
                                       keep theirs), the selection/phase and the pins.

    Only whitelisted keys survive; unknown builds, phases, slots, ranks and pin types are reported and
    skipped. Spec: docs/claude/SPEC_LOGIC.md §13
]]
local _, ns = ...

local EI = ns:NewModule("ExportImport")
ns.ExportImport = EI

EI.KINDS = { CUSTOMLISTS = true, SELECTION = true, PROFILE = true }

local MAX_ADD, MAX_ORDER, MAX_PINS = 40, 60, 20
-- Sections each export kind may carry; anything else in an import is ignored (and reported).
EI.SECTIONS = {
    CUSTOMLISTS = { customLists = true },
    SELECTION = { builds = true, active = true, phase = true },
    PROFILE = { customLists = true, builds = true, active = true, phase = true, pinned = true },
}

local function isItemId(v)
    return type(v) == "number" and v > 0 and v < 10000000 and v == math.floor(v)
end

local function shortString(v, max)
    return type(v) == "string" and #v > 0 and #v <= (max or 120) and v or nil
end

-- ---------------------------------------------------------------------------
-- Export
-- ---------------------------------------------------------------------------

function EI:BuildPayload(kind)
    local payload = { v = 1, kind = kind, addon = ns.version, data = ns.DataAPI:GetVersion() }
    if kind == "CUSTOMLISTS" or kind == "PROFILE" then
        payload.customLists = ns.Util.DeepCopy(ns.db and ns.db.customLists or {})
    end
    if kind == "SELECTION" or kind == "PROFILE" then
        payload.builds = ns.Builds:GetSelected()
        payload.active = ns.Builds:GetActive()
        payload.phase = ns.Builds:GetPhase()
    end
    if kind == "PROFILE" then
        payload.pinned = ns.Util.DeepCopy(ns.Planner and ns.Planner:GetPinned() or {})
    end
    return payload
end

function EI:Export(kind)
    if not EI.KINDS[kind] then
        return nil, "KIND"
    end
    return ns.Serializer.Encode(self:BuildPayload(kind))
end

-- ---------------------------------------------------------------------------
-- Sanitizing
-- ---------------------------------------------------------------------------

local function sanitizeSlot(raw, where, skipped)
    if type(raw) ~= "table" then
        skipped[#skipped + 1] = where
        return nil, 0
    end
    local out = { mode = raw.mode == "REPLACE" and "REPLACE" or "PATCH", add = {}, remove = {}, rank = {} }
    local entries = 0
    if type(raw.add) == "table" then
        for i, a in ipairs(raw.add) do
            if i > MAX_ADD then
                break
            end
            if type(a) == "table" and isItemId(a.item) and ns.CustomLists.RANKS[a.rank] then
                local e = { item = a.item, rank = a.rank }
                if type(a.value) == "number" and a.value >= 1 and a.value <= 100 then
                    e.value = a.value
                end
                if isItemId(a.position) and a.position <= 100 then
                    e.position = a.position
                end
                out.add[#out.add + 1] = e
                entries = entries + 1
            else
                skipped[#skipped + 1] = where .. " #" .. i
            end
        end
    end
    if type(raw.remove) == "table" then
        for id, v in pairs(raw.remove) do
            if isItemId(id) and v == true then
                out.remove[id] = true
                entries = entries + 1
            end
        end
    end
    if type(raw.rank) == "table" then
        for id, r in pairs(raw.rank) do
            if isItemId(id) and ns.CustomLists.RANKS[r] then
                out.rank[id] = r
                entries = entries + 1
            end
        end
    end
    if type(raw.order) == "table" then
        local order = {}
        for i, id in ipairs(raw.order) do
            if i > MAX_ORDER then
                break
            end
            if isItemId(id) then
                order[#order + 1] = id
            end
        end
        if #order > 0 then
            out.order = order
        end
    end
    return out, entries
end

--- Whitelist the payload. Returns clean payload, skipped list, counts.
function EI:Sanitize(payload)
    local skipped, counts = {}, { builds = 0, slots = 0, entries = 0, selection = 0, pins = 0 }
    local clean = { v = 1, kind = payload.kind, addon = shortString(payload.addon, 40),
                    data = shortString(payload.data, 40) }
    local allowed = EI.SECTIONS[payload.kind] or {}
    for _, section in ipairs({ "customLists", "builds", "active", "phase", "pinned" }) do
        if payload[section] ~= nil and not allowed[section] then
            skipped[#skipped + 1] = section
        end
    end

    if allowed.customLists and type(payload.customLists) == "table" then
        clean.customLists = {}
        for build, phases in pairs(payload.customLists) do
            if type(build) ~= "string" or not ns.DataAPI:GetBuild(build) then
                skipped[#skipped + 1] = tostring(shortString(build, 60) or "?")
            elseif type(phases) == "table" then
                local outPhases, any = {}, false
                for phase, slots in pairs(phases) do
                    if type(phase) ~= "string" or not ns.DataAPI:GetPhase(phase) or type(slots) ~= "table" then
                        skipped[#skipped + 1] = build .. " / " .. tostring(shortString(phase, 40) or "?")
                    else
                        local outSlots = {}
                        for slot, raw in pairs(slots) do
                            if type(slot) ~= "string" or not ns.Compat.SLOT_EQUIPLOCS[slot] then
                                skipped[#skipped + 1] = build .. " / " .. phase .. " / " .. tostring(shortString(slot, 40) or "?")
                            else
                                local s, n = sanitizeSlot(raw, build .. " / " .. phase .. " / " .. slot, skipped)
                                if s then
                                    outSlots[slot] = s
                                    counts.slots = counts.slots + 1
                                    counts.entries = counts.entries + n
                                    any = true
                                end
                            end
                        end
                        if next(outSlots) then
                            outPhases[phase] = outSlots
                        end
                    end
                end
                if any then
                    clean.customLists[build] = outPhases
                    counts.builds = counts.builds + 1
                end
            end
        end
    end

    if allowed.builds and type(payload.builds) == "table" then
        clean.builds = {}
        for _, key in ipairs(payload.builds) do
            if type(key) == "string" and ns.DataAPI:GetBuild(key) then
                clean.builds[#clean.builds + 1] = key
            else
                skipped[#skipped + 1] = tostring(shortString(key, 60) or "?")
            end
        end
        counts.selection = #clean.builds
        if type(payload.active) == "string" and ns.DataAPI:GetBuild(payload.active) then
            clean.active = payload.active
        end
        if type(payload.phase) == "string" and ns.DataAPI:GetPhase(payload.phase) then
            clean.phase = payload.phase
        end
    end

    if allowed.pinned and type(payload.pinned) == "table" then
        clean.pinned = {}
        for i, pin in ipairs(payload.pinned) do
            if i > MAX_PINS then
                break
            end
            -- each pin type keeps exactly the field it needs (ITEM → id, ACTIVITY / STEP → key)
            local p
            if type(pin) == "table" and pin.type == "ITEM" and isItemId(pin.id) then
                p = { type = "ITEM", id = pin.id }
            elseif type(pin) == "table" and (pin.type == "ACTIVITY" or pin.type == "STEP") and shortString(pin.key) then
                p = { type = pin.type, key = shortString(pin.key) }
            end
            if p and ns.Planner.IsValidPin(p) then
                clean.pinned[#clean.pinned + 1] = p
            else
                skipped[#skipped + 1] = "pin #" .. i
            end
        end
        counts.pins = #clean.pinned
    end
    return clean, skipped, counts
end

-- ---------------------------------------------------------------------------
-- Import
-- ---------------------------------------------------------------------------

function EI:Preview(str)
    local payload, err = ns.Serializer.Decode(str)
    if not payload then
        return nil, err
    end
    if type(payload) ~= "table" or payload.v ~= 1 or not EI.KINDS[payload.kind] then
        return nil, "KIND"
    end
    local clean, skipped, counts = self:Sanitize(payload)
    return { kind = clean.kind, addon = clean.addon, data = clean.data, clean = clean, skipped = skipped,
             counts = counts,
             dataMismatch = clean.data ~= nil and clean.data ~= ns.DataAPI:GetVersion() }
end

function EI:Apply(preview)
    local clean = preview and preview.clean
    if not clean then
        return false
    end
    if clean.customLists then
        for build, lists in pairs(clean.customLists) do
            ns.CustomLists:SetBuildLists(build, lists) -- fires BJ_CUSTOMLIST_CHANGED
        end
    end
    if clean.builds and #clean.builds > 0 then
        ns.Builds:SetSelection(clean.builds)
        if clean.active then
            ns.Builds:SetActive(clean.active)
        end
    end
    if clean.phase then
        ns.Builds:SetPhase(clean.phase)
    end
    if clean.pinned and ns.char then
        local max = ns.db and ns.db.global and ns.db.global.planner and ns.db.global.planner.maxPinned or 5
        local pins = {}
        for i, pin in ipairs(clean.pinned) do
            if i <= max then
                pins[i] = pin
            end
        end
        ns.char.pinned = pins
        if ns.Planner and ns.Planner.Changed then
            ns.Planner:Changed()
        end
    end
    return true
end
