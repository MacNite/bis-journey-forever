--[[
    BiS Journey – UI/Tooltip.lua
    Lines appended to every item tooltip (bags, loot, chat links, vendors, our UI):

        BiS Journey
        BiS · Restoration (Hands)            obtained
        Alt · Elemental (Hands)
        Also: Tankadin Alt · Protection, Holybro (+1)

    Uses Compat.AddItemTooltipPostCall (TooltipDataProcessor, fallback OnTooltipSetItem); forbidden tooltips
    and secret values are ignored there. Settings: tooltip.enabled / showAlts / showRank. Lines are cached per
    item until progress, builds or settings change.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §11
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Compat = ns.Compat

local Tooltip = ns:NewModule("Tooltip")
ns.Tooltip = Tooltip

local cache = {}

function Tooltip:Invalidate()
    cache = {}
end

--- Lines for an item: { {text, r, g, b} } (empty if nothing to say).
function Tooltip:GetLines(itemId)
    local cached = cache[itemId]
    if cached then
        return cached
    end
    local s = ns.db.global.tooltip
    local lines = {}
    local phase = ns.Builds:GetPhase()
    local mine = {}
    for _, u in ipairs(ns.Builds:GetUsage(itemId)) do
        if u.phase == phase and ns.Builds:IsSelected(u.build) then
            mine[#mine + 1] = u
        end
    end
    local obtained = ns.Inventory:IsObtained(itemId)
    for i, u in ipairs(mine) do
        local text
        if s.showRank ~= false then
            text = ns.Format.UsageLine(u)
        else
            text = ("%s (%s)"):format(ns.Format.BuildName(u.build), ns.Format.SlotName(u.slot))
        end
        if i == 1 and obtained then
            text = text .. "  " .. Theme.Color(L["TOOLTIP_OBTAINED"], "OWNED")
        end
        lines[#lines + 1] = { text }
    end
    if s.showAlts ~= false then
        local alts, seen = {}, {}
        for _, need in ipairs(ns.Progress:WhoNeeds(itemId)) do
            if not need.isCurrentChar and not seen[need.charKey] then
                seen[need.charKey] = true
                local part = ns.Format.CharName(need.charKey)
                if s.showRank ~= false then
                    part = part .. " " .. Theme.RankLabel(need.rank) .. " · " .. ns.Format.BuildName(need.buildKey)
                end
                alts[#alts + 1] = part
            end
        end
        if #alts > 0 then
            local shown = {}
            for i = 1, math.min(2, #alts) do
                shown[i] = alts[i]
            end
            local text = L["TOOLTIP_ALSO"]:format(table.concat(shown, ", "))
            if #alts > 2 then
                text = text .. " (+" .. (#alts - 2) .. ")"
            end
            lines[#lines + 1] = { text }
        end
    end
    if #lines > 0 then
        table.insert(lines, 1, { L["ADDON_TITLE"], 1, 0.82, 0 })
    end
    cache[itemId] = lines
    return lines
end

function Tooltip:AddOwnLines(tooltip, itemId)
    if not tooltip or not itemId or ns.db.global.tooltip.enabled == false then
        return false
    end
    if tooltip.IsForbidden and tooltip:IsForbidden() then
        return false
    end
    local lines = self:GetLines(itemId)
    if #lines == 0 then
        return false
    end
    tooltip:AddLine(" ")
    for _, l in ipairs(lines) do
        tooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, false)
    end
    if tooltip.Show then
        tooltip:Show()
    end
    return true
end

function Tooltip:OnEnable()
    local mechanism = Compat.AddItemTooltipPostCall(function(tooltip, itemId)
        Tooltip:AddOwnLines(tooltip, itemId)
    end)
    self.mechanism = mechanism
    Tooltip.HooksItemTooltips = mechanism ~= nil
    for _, msg in ipairs({ "BJ_PROGRESS_CHANGED", "BJ_BUILDS_CHANGED", "BJ_PHASE_CHANGED", "BJ_SETTINGS_CHANGED",
        "BJ_INVENTORY_CHANGED", "BJ_CUSTOMLIST_CHANGED", "BJ_ITEMS_LOADED" }) do
        ns:On(msg, self, function() Tooltip:Invalidate() end)
    end
end
