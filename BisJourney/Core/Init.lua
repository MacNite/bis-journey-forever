--[[
    BiS Journey – Core/Init.lua
    Creates the addon namespace, a minimal module registry, printing helpers and
    the locale table. Loaded first (after libraries).

    Module lifecycle (driven by Core/Bootstrap.lua):
      module:OnInitialize()  – ADDON_LOADED for this addon; SavedVariables available
      module:OnEnable()      – PLAYER_LOGIN; character/realm info and item APIs usable
    Modules are initialised/enabled in the order they were created (= TOC order).
]]
local ADDON_NAME, ns = ...

ns.name = ADDON_NAME
ns.title = "BiS Journey"

local GetAddOnMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
local version = GetAddOnMetadata and GetAddOnMetadata(ADDON_NAME, "Version") or nil
if not version or version == "" or version:find("@", 1, true) then
    version = "dev"
end
ns.version = version

ns.Data = ns.Data or {}
ns.modules = {}
ns.moduleOrder = {}

--- Locale table: missing keys fall back to the key itself (enUS file defines all keys).
ns.L = setmetatable({}, {
    __index = function(_, key)
        return key
    end,
})

--- Create and register a module table.
---@param name string
---@return table module
function ns:NewModule(name)
    assert(type(name) == "string" and not self.modules[name], "BiS Journey: invalid or duplicate module " .. tostring(name))
    local module = { name = name }
    self.modules[name] = module
    self.moduleOrder[#self.moduleOrder + 1] = module
    return module
end

---@param name string
---@return table|nil
function ns:GetModule(name)
    return self.modules[name]
end

local PREFIX = "|cff33ff99BiS Journey|r:"

function ns:Print(...)
    print(PREFIX, ...)
end

function ns:Debug(...)
    if self.db and self.db.global and self.db.global.debug then
        print(PREFIX, "|cff999999[debug]|r", ...)
    end
end

-- Global handle for debugging (/dump BisJourney.version) and for the public API (see IMPLEMENTATION_PLAN.md).
_G.BisJourney = ns
