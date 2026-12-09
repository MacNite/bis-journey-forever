--[[
    BiS Journey – Core/Util.lua
    Small pure helpers (no WoW frames). Safe to use from Logic/ and unit tests.
]]
local _, ns = ...

local Util = {}
ns.Util = Util

--- Deep copy of plain tables.
function Util.DeepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for k, v in pairs(value) do
        out[k] = Util.DeepCopy(v)
    end
    return out
end

--- Fill missing keys of `target` from `defaults` (recursively). Existing values win.
function Util.ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            Util.ApplyDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

--- Pick the best text from a localizedString table ({ enUS = "...", deDE = "..." }).
---@param loc table|string|nil
---@param locale string|nil defaults to the client locale
function Util.Loc(loc, locale)
    if type(loc) ~= "table" then
        return loc
    end
    locale = locale or (GetLocale and GetLocale()) or "enUS"
    return loc[locale] or loc.enUS or loc.enGB or next(loc) and select(2, next(loc)) or nil
end

--- Number of keys in a table.
function Util.Count(t)
    local n = 0
    if type(t) == "table" then
        for _ in pairs(t) do
            n = n + 1
        end
    end
    return n
end
