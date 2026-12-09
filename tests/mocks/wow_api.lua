--[[
    Minimal WoW API mock for headless tests (Lua 5.1 compatible).
    Only what the addon touches at load/login time. Extend as modules grow; keep behaviour
    close to the real client (see docs/claude/SPEC_LOGIC.md §16).
    Usage: dofile("tests/mocks/wow_api.lua"); WoWMock.FireEvent("PLAYER_LOGIN")
]]
WoWMock = { frames = {}, printed = {}, locale = "enUS", errors = {} }


-- Frames ---------------------------------------------------------------------
local FrameMethods = {}
FrameMethods.__index = FrameMethods

function FrameMethods:RegisterEvent(event) self.events[event] = true end
function FrameMethods:UnregisterEvent(event) self.events[event] = nil end
function FrameMethods:SetScript(name, fn) self.scripts[name] = fn end
function FrameMethods:GetScript(name) return self.scripts[name] end
function FrameMethods:Show() self.shown = true end
function FrameMethods:Hide() self.shown = false end
function FrameMethods:IsShown() return self.shown end
function FrameMethods:SetOwner() end
function FrameMethods:SetText() end
function FrameMethods:AddLine() end
function FrameMethods:EnableGamePadButton() end

function CreateFrame(frameType, name)
    local frame = setmetatable({ type = frameType, name = name, events = {}, scripts = {}, shown = true }, FrameMethods)
    table.insert(WoWMock.frames, frame)
    if name then _G[name] = frame end
    return frame
end

function WoWMock.FireEvent(event, ...)
    for _, frame in ipairs(WoWMock.frames) do
        if frame.events[event] and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame, event, ...)
        end
    end
end

UIParent = CreateFrame("Frame", "UIParent")
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")

-- Globals ----------------------------------------------------------------------
SlashCmdList = {}
time = os.time
date = os.date

function print(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    local line = table.concat(parts, " ")
    table.insert(WoWMock.printed, line)
    if WoWMock.echo then io.write(line, "\n") end
end

function geterrorhandler()
    return function(err)
        table.insert(WoWMock.errors, tostring(err))
        io.stderr:write("LUA ERROR: ", tostring(err), "\n")
    end
end

function GetLocale() return WoWMock.locale end
function GetBuildInfo() return "1.60.1", "71139", "Nov 1 2026", 16001 end
function GetRealmName() return "Mock Realm" end
function GetNormalizedRealmName() return "MockRealm" end
function UnitName() return "Mockshaman" end
function UnitClass() return "Shaman", "SHAMAN", 7 end
function UnitFactionGroup() return "Alliance", "Alliance" end
function UnitLevel() return 60 end
function InCombatLockdown() return false end

C_AddOns = {
    GetAddOnMetadata = function(_, field)
        if field == "Version" then return "@project-version@" end
    end,
}
WOW_PROJECT_ID = 18
WOW_PROJECT_CAMELOT = 18

function issecretvalue() return false end

return WoWMock
