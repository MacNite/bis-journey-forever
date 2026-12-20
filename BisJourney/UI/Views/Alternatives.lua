--[[
    BiS Journey – UI/Views/Alternatives.lua
    Alternatives tab: every ALT and EASY entry of the active build and phase, grouped by slot, with where to
    get it (sources sorted by effort, requirements) and the slot's BiS for comparison. The character page
    shows only BiS by default (ui.showAlternatives); its "+N" button opens this tab at the slot.
    Filter: all / alternatives only / easy only; "hide owned" skips entries the character already has.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §3.4
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Compat = ns.Compat
local Util = ns.Util

local View = {}
View.key = "ALTS"
View.filter = "ALL" -- ALL | ALT | EASY
View.hideOwned = false

local FILTERS = { "ALL", "ALT", "EASY" }

function View:Create(parent)
    local w = parent:GetWidth() or 880
    local h = parent:GetHeight() or 480
    self.panel = ns.Widgets.CreateScrollPanel(parent, w - 16, h - 8)
    self.panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -4)
    self.b = ns.JourneyView.NewBuilder(self.panel, w - 16)
    self.slotY = {}
end

local function itemName(id)
    local name = ns.ItemCache:GetName(id) or ns.DataAPI:GetItemDisplayName(id) or ("#" .. tostring(id))
    local _, _, _, hex = Compat.GetItemQualityColor(ns.ItemCache:GetQuality(id))
    return hex and ("|c" .. hex .. name .. "|r") or name
end

--- Sources of an item, easiest first, filtered once by faction:
---   side = nil   → the character's faction, when the "hide other faction" setting is on
---   side = false → no faction filter
---   side = "ALLIANCE" | "HORDE" → that faction (Sets view preview of the other faction)
function View.Sources(itemId, side)
    local sorted = ns.UI.detail and ns.UI.detail.SortedSources and ns.UI.detail.SortedSources(itemId) or {}
    if side == nil then
        side = ns.db.global.ui.hideOtherFaction ~= false and Compat.GetPlayerSide() or false
    end
    local out = {}
    for _, s in ipairs(sorted) do
        local srcSide = s.src.side
        if not (side and srcSide and srcSide ~= "BOTH" and srcSide ~= side) then
            out[#out + 1] = s
        end
    end
    return out
end

--- One-line summary: the easiest source, its first unmet requirement and how many other sources exist.
--- No source is said explicitly (none known / only the other faction). Details live in the item view.
function View.SourceSummary(itemId, side)
    local sources = View.Sources(itemId, side)
    if #sources == 0 then
        if side ~= false and #View.Sources(itemId, false) > 0 then
            return L["ALTS_OTHER_FACTION_ONLY"]
        end
        return L["DETAIL_NO_SOURCES"]
    end
    local first = sources[1]
    local line = ns.Format.SourceLine(first.src)
    for _, r in ipairs(ns.Format.Requirements(first.src.requires)) do
        if r.met == false then
            line = line .. "  " .. ns.Format.RequirementMarkup(r)
            break
        end
    end
    local seen, more = { [ns.Format.SourceLine(first.src)] = true }, 0
    for i = 2, #sources do
        local l = ns.Format.SourceLine(sources[i].src)
        if not seen[l] then -- faction variants of a quest read the same
            seen[l] = true
            more = more + 1
        end
    end
    if more > 0 then
        line = line .. "  " .. Theme.Color(L["ALTS_MORE_SOURCES"]:format(more), "DIM")
    end
    return line
end

local function wanted(entry)
    if View.filter ~= "ALL" and entry.rank ~= View.filter then
        return false
    end
    if entry.rank == "BIS" then
        return false
    end
    if View.hideOwned and entry.status ~= nil and entry.status ~= "MISSING" then
        return false
    end
    return true
end

--- Text block of one alternative: name + rank + effort, set membership, the source summary and the note.
function View.EntryText(e)
    local lines = {}
    local effort = ns.Effort and ns.Effort:ForItem(e.item)
    local head = itemName(e.item) .. "  " .. Theme.RankLabel(e.rank)
    if effort and effort.tier then
        head = head .. "  " .. Theme.EffortPips(effort.tier)
    end
    lines[1] = head
    local set = ns.DataAPI:GetSetForItem(e.item)
    if set then
        lines[#lines + 1] = Theme.Color(L["ALTS_SET_PIECE"]:format(Util.Loc(set.name) or set.key,
            L[set.tier == "T05" and "SETS_T05" or "SETS_T0"]), "FOCUS")
    end
    lines[#lines + 1] = View.SourceSummary(e.item)
    if e.note then
        lines[#lines + 1] = Theme.Color(Util.Loc(e.note), "DIM")
    end
    return table.concat(lines, "\n")
end

local function entryInfo(e, slotState)
    local data = ns.DataAPI:GetItem(e.item)
    return {
        rank = e.rank, status = e.status, verified = data and data.verified,
        isNext = slotState.nextUpgrade ~= nil and slotState.nextUpgrade.item == e.item,
        effort = ns.Effort and ns.Effort:ForItem(e.item).tier or nil,
    }
end

function View:Refresh()
    if not self.b then
        return
    end
    local b = self.b
    b:Reset()
    self.slotY = {}
    local build = ns.Builds and ns.Builds:GetActive()
    local phase = ns.Builds and ns.Builds:GetPhase() or "PRERAID"
    if not (build and ns.Builds:Resolve(build)) then
        b:Text(L["PAPERDOLL_NO_BUILD"], "GameFontDisableLarge", 6)
        b:Finish()
        return
    end
    b:Text(L["ALTS_INTRO"]:format(ns.Format.BuildFullName(build), ns.Format.Loc(ns.DataAPI:GetPhase(phase) and ns.DataAPI:GetPhase(phase).name) or phase),
        "GameFontHighlightSmall", 0, "DIM")
    local fb = b:Button(L["ALTS_FILTER_" .. View.filter], function() View:CycleFilter() end, 0, 200, false)
    fb.bjFilter = true
    fb.bjKey = "filter:rank"
    local ob = b:Button(View.hideOwned and L["ALTS_SHOW_OWNED"] or L["ALTS_HIDE_OWNED"], function()
        View.hideOwned = not View.hideOwned
        View:Refresh()
    end, 206, 200)
    ob.bjFilter = true
    ob.bjKey = "filter:owned"

    local shown = 0
    for _, slot in ipairs(Compat.SLOT_ORDER) do
        local s = ns.Progress:GetSlotState(build, phase, slot)
        local list = {}
        for _, e in ipairs(s.entries or {}) do
            if wanted(e) then
                list[#list + 1] = e
            end
        end
        if #list > 0 then
            self.slotY[slot] = b.y
            local header = ns.Format.SlotName(slot)
            local bisNames = {}
            for _, e in ipairs(s.entries) do
                if e.rank == "BIS" then
                    local mark = (e.status and e.status ~= "MISSING") and (" " .. Theme.StatusMarkup(e.status)) or ""
                    bisNames[#bisNames + 1] = itemName(e.item) .. mark
                end
            end
            if #bisNames > 0 then
                header = header .. Theme.Color("  ·  " .. L["ALTS_BIS"] .. ": ", "DIM") .. table.concat(bisNames, ", ")
            end
            b:Header(header)
            for _, e in ipairs(list) do
                local it = b:ItemLine(e.item, entryInfo(e, s), View.EntryText(e), 6)
                it.bjSlot = slot
                it.bjKey = "alt:" .. slot .. ":" .. tostring(e.item)
                shown = shown + 1
            end
        end
    end
    if shown == 0 then
        b:Space(10)
        b:Text(L["ALTS_EMPTY"], "GameFontDisable", 6)
    end
    b:Finish()
end

function View:CycleFilter()
    local idx = 1
    for i, f in ipairs(FILTERS) do
        if f == View.filter then
            idx = i
        end
    end
    View.filter = FILTERS[idx % #FILTERS + 1]
    self:Refresh()
end

--- Scroll so the slot's group is at the top (opened from the character page "+N" button).
function View:ScrollToSlot(slot)
    if not self.b then
        return
    end
    if View.filter ~= "ALL" or View.hideOwned then
        View.filter, View.hideOwned = "ALL", false
    end
    self:Refresh()
    local y = self.slotY[slot]
    if y and self.panel.ScrollTo then
        self.panel:ScrollTo(math.max(0, y - 4))
    end
    if ns.FocusManager:IsActive() then
        for _, it in ipairs(self.b.items) do
            if it.bjSlot == slot and it:IsShown() then
                ns.FocusManager:SetFocus(it)
                break
            end
        end
    end
end

function View:GetDefaultFocus()
    for _, it in ipairs(self.b and self.b.items or {}) do
        if it:IsShown() and it.itemId then
            return it
        end
    end
    return self.b and self.b.buttons[1]
end

function View:GetHints(focus)
    if focus and focus.itemId then
        return {
            { button = "PAD1", label = L["HINT_DETAIL"] },
            { button = "PAD3", label = L["HINT_OBTAINED"] },
            { button = "PAD4", label = L["HINT_PIN"] },
        }
    end
    return { { button = "PAD1", label = L["HINT_SELECT"] } }
end

ns.UI:RegisterView("ALTS", View)
ns.AlternativesView = View
