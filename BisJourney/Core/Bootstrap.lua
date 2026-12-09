--[[
    BiS Journey – Core/Bootstrap.lua
    Drives the module lifecycle. Loaded last.
      ADDON_LOADED (this addon) -> module:OnInitialize()
      PLAYER_LOGIN               -> module:OnEnable(), then fires BJ_READY
]]
local ADDON_NAME, ns = ...

local function callAll(method)
    for _, module in ipairs(ns.moduleOrder) do
        local fn = module[method]
        if fn then
            local ok, err = pcall(fn, module)
            if not ok then
                geterrorhandler()(("BiS Journey %s.%s: %s"):format(module.name, method, tostring(err)))
            end
        end
    end
end

ns:RegisterEvent("ADDON_LOADED", ns, function(_, _, name)
    if name ~= ADDON_NAME then
        return
    end
    ns:UnregisterEvent("ADDON_LOADED", ns)
    callAll("OnInitialize")
end)

ns:RegisterEvent("PLAYER_LOGIN", ns, function()
    ns:UnregisterEvent("PLAYER_LOGIN", ns)
    callAll("OnEnable")
    ns.ready = true
    ns:Fire("BJ_READY")
    ns:Debug("ready", ns.version, ns.Data and ns.Data.version)
end)
