--[[
    BiS Journey – Core/Compat.lua
    The ONLY place that touches version-dependent WoW APIs. Everything else calls ns.Compat.*.

    WoW Forever (interface 16001, codename "Camelot") runs the modern retail client/API family
    with Midnight-era addon restrictions ("secret values"). Classic content, retail UI.
    Every wrapper must:
      * prefer the namespaced API (C_Item, C_Container, C_Reputation, C_CurrencyInfo, C_AddOns …),
      * fall back to the legacy global if present,
      * never error if neither exists (return nil),
      * never pass a secret value on (check with Compat.IsSecret) – see docs/FOREVER_CLIENT_NOTES.md.
    TODO(M1): extend with the full wrapper list from docs/claude/SPEC_LOGIC.md §2.
]]
local _, ns = ...

local Compat = {}
ns.Compat = Compat

--- true if `value` is a Midnight/Forever secret value that must not be compared, stored or concatenated.
function Compat.IsSecret(value)
    local issecretvalue = _G.issecretvalue
    return issecretvalue ~= nil and issecretvalue(value) == true
end

--- Interface/build info.
function Compat.GetBuildInfo()
    local version, build, date, interface = GetBuildInfo()
    return { version = version, build = build, date = date, interface = interface }
end

--- true on the WoW Forever client (project ID constant may still be named CAMELOT).
function Compat.IsForever()
    local projectId = _G.WOW_PROJECT_ID
    if projectId ~= nil and (projectId == _G.WOW_PROJECT_CAMELOT or projectId == _G.WOW_PROJECT_FOREVER) then
        return true
    end
    local _, _, _, interface = GetBuildInfo()
    return interface ~= nil and interface >= 16000 and interface < 20000
end

--- Instant item info (no server round-trip): itemID, itemType, itemSubType, equipLoc, icon, classID, subclassID.
function Compat.GetItemInfoInstant(item)
    local fn = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    if fn then
        return fn(item)
    end
end

--- Full item info; returns nil if not cached yet (use ns.ItemCache for async loading).
function Compat.GetItemInfo(item)
    local fn = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    if fn then
        return fn(item)
    end
end

function Compat.GetItemIcon(itemId)
    local fn = (C_Item and C_Item.GetItemIconByID) or _G.GetItemIcon
    if fn then
        return fn(itemId)
    end
end

--- Count of an item in bags (and bank if includeBank and the bank data is cached).
function Compat.GetItemCount(itemId, includeBank)
    local fn = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    if fn then
        return fn(itemId, includeBank) or 0
    end
    return 0
end

function Compat.GetContainerNumSlots(bag)
    local fn = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
    return fn and fn(bag) or 0
end

function Compat.GetContainerItemID(bag, slot)
    local fn = (C_Container and C_Container.GetContainerItemID) or _G.GetContainerItemID
    return fn and fn(bag, slot) or nil
end
