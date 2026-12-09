--[[
    BiS Journey – UI/LootHighlight.lua
    Loot window and group loot rolls: items on any character's list (rank ≥ loot.minRank) get a glow on the
    loot button (frames found defensively – classic LootButtonN or the retail ScrollBox), a chat line with the
    link and who needs it, a sound for BIS and an optional gamepad rumble. Never rolls automatically.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §12
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Compat = ns.Compat

local LH = ns:NewModule("LootHighlight")
ns.LootHighlight = LH

local RANK_ORDER = { BIS = 1, ALT = 2, EASY = 3 }
local announced = {} -- per loot window / roll: [key] = true
local glows = {}

--- Relevant needs (rank threshold applied), current character first.
function LH:Needs(itemId)
    local s = ns.db.global.loot
    local limit = RANK_ORDER[s.minRank or "ALT"] or 2
    local out = {}
    for _, need in ipairs(ns.Progress:WhoNeeds(itemId)) do
        if (RANK_ORDER[need.rank] or 9) <= limit then
            out[#out + 1] = need
        end
    end
    return out
end

local function whoText(needs)
    local parts, seen = {}, {}
    for _, n in ipairs(needs) do
        if not seen[n.charKey] then
            seen[n.charKey] = true
            parts[#parts + 1] = (n.isCurrentChar and L["LOOT_YOU"] or ns.Format.CharName(n.charKey)) .. " " .. Theme.RankLabel(n.rank)
        end
        if #parts >= 3 then
            break
        end
    end
    return table.concat(parts, ", ")
end
LH.WhoText = whoText

local function hideGlows()
    for _, g in ipairs(glows) do
        g:Hide()
    end
end

local function glowOn(button, rank)
    if not button or not button.CreateTexture then
        return false
    end
    local g = button.bjGlow
    if not g then
        local ok
        ok, g = pcall(button.CreateTexture, button, nil, "OVERLAY")
        if not ok or not g then
            return false
        end
        g:SetAllPoints(button)
        g:SetColorTexture(1, 1, 1, 0.25)
        button.bjGlow = g
        glows[#glows + 1] = g
    end
    local c = Theme.colors[rank] or Theme.colors.ALT
    g:SetColorTexture(c[1], c[2], c[3], 0.35)
    g:Show()
    return true
end

--- Loot button for a loot slot: classic LootButtonN, else retail ScrollBox frames with GetSlotIndex().
local function lootButton(slot)
    local b = _G["LootButton" .. slot]
    if b then
        return b
    end
    local lf = _G.LootFrame
    local box = lf and lf.ScrollBox
    if box and box.EnumerateFrames then
        local ok, found = pcall(function()
            for _, frame in box:EnumerateFrames() do
                local idx = frame.GetSlotIndex and frame:GetSlotIndex()
                if idx == slot then
                    return frame
                end
            end
        end)
        if ok then
            return found
        end
    end
    return nil
end
LH.LootButton = lootButton

local function alert(link, needs, key)
    if announced[key] then
        return
    end
    announced[key] = true
    local s = ns.db.global.loot
    if s.chatAlert ~= false then
        ns:Print(L["LOOT_ALERT"]:format(link, whoText(needs)))
    end
    if needs[1] and needs[1].rank == "BIS" and needs[1].isCurrentChar then
        if ns.db.global.popups.sound ~= false then
            Theme.PlaySound("RAID_WARNING")
        end
        if ns.Gamepad then
            ns.Gamepad:Rumble()
        end
    end
end

function LH:OnLootOpened()
    -- LOOT_OPENED and LOOT_READY both fire: alerts are de-duplicated until LOOT_CLOSED
    hideGlows()
    if ns.db.global.loot.highlight == false then
        return 0
    end
    local count = 0
    for slot = 1, Compat.GetNumLootItems() do
        local link = Compat.GetLootSlotLink(slot)
        local id = link and Compat.ItemIdFromLink(link)
        if id then
            local needs = self:Needs(id)
            if #needs > 0 then
                count = count + 1
                glowOn(lootButton(slot), needs[1].rank)
                alert(link, needs, "loot:" .. id)
            end
        end
    end
    return count
end

local function rollFrame(rollId)
    for i = 1, 4 do
        local f = _G["GroupLootFrame" .. i]
        if f and f.rollID == rollId then
            return f.IconFrame or f
        end
    end
    return nil
end

function LH:OnLootRoll(rollId)
    if ns.db.global.loot.highlight == false then
        return false
    end
    rollId = Compat.Safe(rollId)
    local link = Compat.GetLootRollItemLink(rollId)
    local id = link and Compat.ItemIdFromLink(link)
    if not id then
        return false
    end
    local needs = self:Needs(id)
    if #needs == 0 then
        return false
    end
    glowOn(rollFrame(rollId), needs[1].rank)
    alert(link, needs, "roll:" .. tostring(rollId))
    return true
end

function LH:OnEnable()
    ns:RegisterEvent("LOOT_OPENED", self, function() LH:OnLootOpened() end)
    ns:RegisterEvent("LOOT_READY", self, function() LH:OnLootOpened() end)
    ns:RegisterEvent("LOOT_CLOSED", self, function()
        hideGlows()
        announced = {}
    end)
    ns:RegisterEvent("START_LOOT_ROLL", self, function(_, _, rollId) LH:OnLootRoll(rollId) end)
end
