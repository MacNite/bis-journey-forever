--[[
    BiS Journey – Input/ConsolePort.lua
    Optional bridge to the third-party ConsolePort addon. If it is loaded and controller.mode is AUTO or
    CONSOLEPORT, our top-level frames are registered with its interface cursor (API checked at runtime –
    versions differ; never hard errors) and native focus handling stays off to avoid double input.
    Our buttons are plain Buttons with OnClick/OnEnter, so ConsolePort can click and hover them.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §18
]]
local _, ns = ...
local Compat = ns.Compat

local CP = ns:NewModule("ConsolePort")
ns.ConsolePort = CP

local registered = {}

local function api()
    return _G.ConsolePort
end

--- ConsolePort is loaded and offers a way to register frames.
function CP:IsAvailable()
    local cp = api()
    if type(cp) ~= "table" and not Compat.IsAddOnLoaded("ConsolePort") then
        return false
    end
    return type(cp) == "table" and (type(cp.AddInterfaceCursorFrame) == "function" or type(cp.AddFrame) == "function")
end

--- Bridge in use (setting allows it and ConsolePort is available).
function CP:IsActive()
    local mode = ns.db and ns.db.global.controller.mode or "AUTO"
    if mode ~= "AUTO" and mode ~= "CONSOLEPORT" then
        return false
    end
    if mode == "AUTO" and Compat.IsNativeGamepadUIEnabled() == true then return false end
    return self:IsAvailable() and not self.failed
end

--- Register a top-level frame with ConsolePort's cursor (once per frame).
function CP:RegisterFrame(frame)
    if not frame or registered[frame] or not self:IsActive() then
        return false
    end
    local cp = api()
    local fn = cp.AddInterfaceCursorFrame or cp.AddFrame
    local ok, result = pcall(fn, cp, frame)
    ok = ok and result ~= false
    if not ok then
        -- some versions expect the frame name instead of the frame
        local name = frame.GetName and frame:GetName()
        if name then
            ok, result = pcall(fn, cp, name)
            ok = ok and result ~= false
        end
    end
    registered[frame] = ok or nil
    if not ok then
        self.failed = true
        ns:Debug("ConsolePort: registration rejected; using native navigation")
    end
    return ok
end

function CP:IsRegistered(frame)
    return registered[frame] == true
end
