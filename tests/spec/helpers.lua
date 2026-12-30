--[[
    busted helpers: load the WoW API mock and the whole addon (via the TOC like the client), swap in the
    fixture data library (tests/fixtures/data_small.lua) and run the login lifecycle.

      local H = require("tests.spec.helpers")
      local ns = H.Load({ state = { class = "PALADIN" }, db = savedTable, login = true })
]]
local Helpers = {}

--- opts.fixtures (default true) – replace ns.Data with the fixture library (real generated data is skipped)
--- opts.state – fields merged into WoWMock.state before load
--- opts.db – initial BisJourneyDB
--- opts.login (default true) – fire PLAYER_LOGIN
--- opts.char – fields merged into ns.char after login
function Helpers.Load(opts)
    opts = opts or {}
    _G.InputUtil, _G.GamepadMode = nil, nil
    dofile("tests/mocks/wow_api.lua")
    WoWMock.quietErrors = opts.quietErrors
    for k, v in pairs(opts.state or {}) do
        WoWMock.state[k] = v
    end
    dofile("tests/harness/load_addon.lua")
    local useFixtures = opts.fixtures ~= false
    local ns = LoadAddon("BisJourney", "BisJourney", {
        skip = useFixtures and function(path)
            return path:find("Data/Generated/", 1, true) ~= nil
        end or nil,
    })
    if useFixtures then
        ns.Data = dofile("tests/fixtures/data_small.lua")
    end
    BisJourneyDB = opts.db
    WoWMock.FireEvent("ADDON_LOADED", "BisJourney")
    if opts.login ~= false then
        WoWMock.FireEvent("PLAYER_LOGIN")
        for k, v in pairs(opts.char or {}) do
            ns.char[k] = v
        end
        WoWMock.RunTimers()
    end
    return ns
end

--- Messages fired on the internal bus are recorded in the returned list.
function Helpers.RecordMessages(ns, ...)
    local log = {}
    local owner = {}
    for i = 1, select("#", ...) do
        local msg = select(i, ...)
        ns:On(msg, owner, function(_, name, ...)
            log[#log + 1] = { name = name, args = { ... } }
        end)
    end
    return log
end

function Helpers.Count(log, name)
    local n = 0
    for _, e in ipairs(log) do
        if e.name == name then
            n = n + 1
        end
    end
    return n
end

return Helpers
