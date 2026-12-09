--[[
    BiS Journey – UI/Waypoints.lua
    Waypoints for sources and planner activities: TomTom (if loaded and allowed by waypoints.provider) →
    Blizzard user waypoint + super tracking → chat line "Zone 43.2, 84.1". Locations come from the data
    only (npc.location, quest giver, instance entrance); missing coordinates → no waypoint button.

      Waypoints:LocationForSource(src)          → { uiMapId, x, y, zone, title } or nil
      Waypoints:LocationForActivity(kind, key)  → same
      Waypoints:Set(loc)                        → "TOMTOM" | "BLIZZARD" | "CHAT"

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §13
]]
local _, ns = ...
local L = ns.L
local Compat = ns.Compat
local Util = ns.Util

local Waypoints = ns:NewModule("Waypoints")
ns.Waypoints = Waypoints

local function valid(point, title)
    if type(point) ~= "table" or type(point.uiMapId) ~= "number" or type(point.x) ~= "number" or type(point.y) ~= "number" then
        return nil
    end
    return { uiMapId = point.uiMapId, x = point.x, y = point.y, zone = point.zone and Util.Loc(point.zone), title = title }
end
Waypoints.Valid = valid

local function npcLocation(npcKey)
    local npc = npcKey and ns.DataAPI:GetNpc(npcKey)
    return npc and valid(npc.location, Util.Loc(npc.name))
end

local function questLocation(questKey)
    local q = questKey and ns.DataAPI:GetQuest(questKey)
    return q and npcLocation(q.giver)
end

local function instanceLocation(instanceKey)
    local inst = instanceKey and ns.DataAPI:GetInstance(instanceKey)
    return inst and valid(inst.entrance, Util.Loc(inst.name))
end

function Waypoints:LocationForSource(src)
    if not src then
        return nil
    end
    if src.type == "vendor" then
        return npcLocation(src.npcKey)
    elseif src.type == "quest" then
        return questLocation(src.questKey)
    elseif src.type == "drop" then
        return instanceLocation(src.instanceKey)
    end
    return nil
end

function Waypoints:LocationForActivity(kind, key)
    local _, a = strsplit(":", key or "")
    if kind == "INSTANCE" then
        return instanceLocation(a)
    elseif kind == "VENDOR" then
        return npcLocation(a)
    elseif kind == "QUEST" then
        return questLocation(a)
    end
    return nil
end

local function tomtom()
    local tt = _G.TomTom
    return type(tt) == "table" and type(tt.AddWaypoint) == "function" and tt or nil
end

function Waypoints:Set(loc)
    if not loc then
        ns:Print(L["WAYPOINT_NONE"])
        return nil
    end
    local provider = ns.db.global.waypoints.provider or "AUTO"
    local title = loc.title or loc.zone or ""
    local tt = tomtom()
    if tt and provider ~= "BLIZZARD" then
        local ok = pcall(tt.AddWaypoint, tt, loc.uiMapId, loc.x, loc.y, { title = title, from = "BiS Journey", persistent = false })
        if ok then
            ns:Print(L["WAYPOINT_SET"]:format(title))
            return "TOMTOM"
        end
    end
    if provider ~= "TOMTOM" and Compat.SetUserWaypoint(loc.uiMapId, loc.x, loc.y) then
        ns:Print(L["WAYPOINT_SET"]:format(title))
        return "BLIZZARD"
    end
    local zone = loc.zone or Compat.GetMapName(loc.uiMapId) or "?"
    ns:Print(L["WAYPOINT_CHAT"]:format(title, zone, loc.x * 100, loc.y * 100))
    return "CHAT"
end
