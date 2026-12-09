--[[
    BiS Journey – Core/Events.lua
    One hidden frame dispatches WoW events to any number of owners, plus an internal
    message bus for addon-level signals (BJ_READY, BJ_INVENTORY_CHANGED, BJ_PROGRESS_CHANGED, …).
    Handler signature for both: handler(owner, eventOrMessage, ...).
    Errors in one handler are reported via geterrorhandler() and never stop the others.
]]
local _, ns = ...

local frame = CreateFrame("Frame")
local eventHandlers = {} -- event -> { [owner] = fn }
local messageHandlers = {} -- message -> { [owner] = fn }

local function dispatch(handlers, name, ...)
    if not handlers then
        return
    end
    for owner, fn in pairs(handlers) do
        local ok, err = pcall(fn, owner, name, ...)
        if not ok then
            geterrorhandler()(err)
        end
    end
end

frame:SetScript("OnEvent", function(_, event, ...)
    dispatch(eventHandlers[event], event, ...)
end)

--- Register `fn(owner, event, ...)` for a WoW event. One handler per owner and event.
--- Returns false (without raising) if the running client does not know the event.
function ns:RegisterEvent(event, owner, fn)
    assert(type(fn) == "function", "RegisterEvent: handler must be a function")
    local handlers = eventHandlers[event]
    if not handlers then
        local ok = pcall(frame.RegisterEvent, frame, event)
        if not ok then
            return false
        end
        handlers = {}
        eventHandlers[event] = handlers
    end
    handlers[owner] = fn
    return true
end

function ns:UnregisterEvent(event, owner)
    local handlers = eventHandlers[event]
    if not handlers then
        return
    end
    handlers[owner] = nil
    if next(handlers) == nil then
        eventHandlers[event] = nil
        frame:UnregisterEvent(event)
    end
end

--- Internal message bus.
function ns:On(message, owner, fn)
    messageHandlers[message] = messageHandlers[message] or {}
    messageHandlers[message][owner] = fn
end

function ns:Off(message, owner)
    if messageHandlers[message] then
        messageHandlers[message][owner] = nil
    end
end

function ns:Fire(message, ...)
    dispatch(messageHandlers[message], message, ...)
end
