--[[
    BiS Journey – UI/Format.lua
    Shared, localized text formatting for sources, costs, requirements, slots, professions, standings,
    builds and characters. Used by the item detail, loot browser, tooltip, toast and journey views.
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Util = ns.Util
local Compat = ns.Compat

local Format = {}
ns.Format = Format

function Format.SlotName(slot)
    return slot and L["SLOT_" .. slot] or ""
end

function Format.ProfessionName(prof)
    return prof and L["PROF_" .. prof] or ""
end

function Format.StandingName(standing)
    if type(standing) == "number" then
        standing = Compat.STANDINGS[standing]
    end
    return standing and L["STANDING_" .. standing] or "?"
end

function Format.BuildName(key)
    local b = ns.DataAPI:GetBuild(key)
    return b and Util.Loc(b.name) or tostring(key)
end

function Format.BuildFullName(key)
    local b = ns.DataAPI:GetBuild(key)
    if not b then
        return tostring(key)
    end
    local class = ns.DataAPI:GetClass(b.class)
    return Util.Loc(b.name) .. " " .. (class and Util.Loc(class.name) or "")
end

--- "Name" coloured by class (realm stripped).
function Format.CharName(charKey)
    local c = ns.db and ns.db.chars[charKey]
    local name = tostring(charKey):match("^([^%-]+)") or tostring(charKey)
    return Theme.Color(name, Theme.ClassColor(c and c.class))
end

function Format.Loc(t)
    return Util.Loc(t) or ""
end

function Format.CurrencyName(key)
    local c = ns.DataAPI:GetCurrency(key)
    return c and Util.Loc(c.name) or tostring(key)
end

function Format.Cost(costs)
    local parts = {}
    for _, cost in ipairs(costs or {}) do
        local amount = cost.amount
        if cost.currency == "GOLD" then
            parts[#parts + 1] = L["COST_GOLD"]:format(amount)
        else
            parts[#parts + 1] = ("%s %s"):format(tostring(amount), Format.CurrencyName(cost.currency))
        end
    end
    return table.concat(parts, ", ")
end

function Format.InstanceName(key)
    local inst = ns.DataAPI:GetInstance(key)
    return inst and Util.Loc(inst.name) or tostring(key)
end

function Format.BossName(instanceKey, bossKey)
    if not bossKey then
        return L["TRASH"]
    end
    local boss = ns.DataAPI:GetBoss(instanceKey, bossKey)
    return boss and Util.Loc(boss.name) or tostring(bossKey)
end

function Format.QuestName(key)
    local q = ns.DataAPI:GetQuest(key)
    return q and Util.Loc(q.name) or tostring(key)
end

function Format.NpcName(key)
    local n = ns.DataAPI:GetNpc(key)
    return n and Util.Loc(n.name) or tostring(key)
end

function Format.FactionName(key)
    local f = ns.DataAPI:GetFaction(key)
    return f and Util.Loc(f.name) or tostring(key)
end

function Format.GroupSize(n)
    if not n or n <= 1 then
        return L["GROUP_SOLO"]
    end
    return L["GROUP_N"]:format(n)
end

--- One-line description of a normalized source (DataAPI:GetSources entry).
function Format.SourceLine(src)
    local t = src.type
    local raw = src.raw or {}
    local text
    if t == "drop" then
        text = Format.InstanceName(src.instanceKey) .. " – " .. Format.BossName(src.instanceKey, src.bossKey)
        local boss = src.boss
        if boss and boss.wing then
            local inst = ns.DataAPI:GetInstance(src.instanceKey)
            for _, w in ipairs(inst and inst.wings or {}) do
                if w.key == boss.wing then
                    text = text .. " (" .. Util.Loc(w.name) .. ")"
                end
            end
        end
        if src.dropChance then
            text = text .. " · " .. L["DROP_CHANCE"]:format(src.dropChance)
        end
    elseif t == "quest" then
        local q = src.quest
        text = L["SRC_QUEST"]:format(Format.QuestName(src.questKey))
        if q and q.zone then
            text = text .. " (" .. Util.Loc(q.zone) .. ")"
        end
        text = text .. " · " .. Format.GroupSize(src.groupSize)
        if raw.choice then
            text = text .. " · " .. L["QUEST_CHOICE"]
        end
    elseif t == "craft" then
        text = L["SRC_CRAFT"]:format(Format.ProfessionName(src.profession), src.skill or "?")
        local recipe = raw.recipe
        if recipe and recipe.name then
            text = text .. " · " .. Util.Loc(recipe.name)
        end
    elseif t == "vendor" then
        text = L["SRC_VENDOR"]:format(Format.NpcName(src.npcKey))
        if raw.cost and #raw.cost > 0 then
            text = text .. " – " .. Format.Cost(raw.cost)
        end
        if raw.limited then
            text = text .. " · " .. L["LIMITED"]
        end
    elseif t == "world" then
        text = raw.auctionHouse and L["SRC_WORLD_AH"] or L["SRC_WORLD"]
        if raw.zone then
            text = text .. " (" .. Util.Loc(raw.zone) .. ")"
        end
    elseif t == "trainer" then
        text = L["SRC_TRAINER"]:format(Format.ProfessionName(src.profession), src.skill or "?")
    else
        text = raw.text and Util.Loc(raw.text) or L["SRC_OTHER"]
    end
    if raw.note then
        text = text .. " – " .. Util.Loc(raw.note)
    end
    return text
end

--- Requirement list for a source: { {text, met = true|false|nil} }.
function Format.Requirements(req, charKey)
    local list = {}
    if not req then
        return list
    end
    if req.level then
        local lvl = charKey and ns.db.chars[charKey] and ns.db.chars[charKey].level or Compat.GetPlayerLevel()
        list[#list + 1] = { text = L["REQ_LEVEL"]:format(req.level), met = lvl and lvl >= req.level or nil }
    end
    if req.side and req.side ~= "BOTH" then
        list[#list + 1] = { text = L["SIDE_" .. req.side], met = Compat.GetPlayerSide() == nil and nil or Compat.GetPlayerSide() == req.side }
    end
    if req.reputation then
        local r = req.reputation
        local cur = ns.Reputation and ns.Reputation:Get(r.faction, charKey)
        local text = L["REQ_REPUTATION"]:format(Format.StandingName(r.standing), Format.FactionName(r.faction))
        if cur then
            text = text .. " " .. L["YOU_ARE"]:format(Format.StandingName(cur.standing))
        end
        list[#list + 1] = { text = text, met = ns.Reputation and ns.Reputation:Meets(r.faction, r.standing, charKey) }
    end
    if req.profession then
        local p = req.profession
        local cur = ns.Professions and ns.Professions:Get(p.profession, charKey)
        local text = L["REQ_PROFESSION"]:format(Format.ProfessionName(p.profession), p.skill or 1)
        text = text .. " " .. (cur and L["YOU_HAVE"]:format(cur) or L["YOU_HAVE_NONE"])
        list[#list + 1] = { text = text, met = cur ~= nil and cur >= (p.skill or 1) }
    end
    if req.quest then
        local q = ns.DataAPI:GetQuest(req.quest)
        local done = q and Compat.IsQuestCompleted(q.questId)
        list[#list + 1] = { text = L["REQ_QUEST"]:format(Format.QuestName(req.quest)), met = done }
    end
    if req.note then
        list[#list + 1] = { text = Util.Loc(req.note) }
    end
    return list
end

function Format.RequirementMarkup(r)
    if r.met == true then
        return Theme.Color("+ ", "OWNED") .. r.text
    elseif r.met == false then
        return Theme.Color("x ", "WARN") .. r.text
    end
    return Theme.Color("? ", "DIM") .. r.text
end

--- "★ BiS · Restoration (Hands)" style usage line.
function Format.UsageLine(u)
    return ("%s · %s (%s)"):format(Theme.RankLabel(u.rank), Format.BuildName(u.buildKey or u.build), Format.SlotName(u.slot))
end

function Format.EffortText(effort)
    if not effort then
        return ""
    end
    local text = Theme.EffortPips(effort.tier) .. " " .. (effort.label or "")
    if effort.reasons and #effort.reasons > 0 then
        text = text .. " – " .. table.concat(effort.reasons, ", ")
    end
    if effort.expectedRuns then
        text = text .. " · " .. L["EXPECTED_RUNS"]:format(effort.expectedRuns)
    end
    return text
end
