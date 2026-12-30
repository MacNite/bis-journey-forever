--[[
    BiS Journey – Input/FocusManager.lua
    Controller/keyboard focus navigation for all BiS Journey windows.

      FocusManager:Register(widget, opts)   opts = { context, onActivate, onSecondary, onTertiary, tooltip,
                                                     neighbors = {up,down,left,right}, group, scrollList, order }
      FocusManager:Unregister(widget)
      FocusManager:PushContext(name, opts)  opts = { onBack = fn, defaultFocus = fn|widget, root = frame }
      FocusManager:PopContext(name?)
      FocusManager:SetFocus(widget) / GetFocus() / Move(dir) / Activate(kind)
      FocusManager:HandleButton(button)     gamepad button names (PAD1, PADDUP, …) → actions
      FocusManager:HandleKey(key)           keyboard arrows / ENTER / SPACE (dev & testing without a pad)
      FocusManager.PickNeighbor(rects, fromIndex, dir)   pure spatial navigation (unit tested)

    Contexts form a stack (main window → item detail → selector popup …). B / back pops the top context
    (its onBack decides: close a popup, close the window at the root). Last focus is remembered per context.
    Focus visuals (glow border + tooltip after 0.2 s) are only shown while the controller mode is active
    (ns.Gamepad:IsVisualActive()); mouse use hides them again in AUTO mode.

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §16
]]
local _, ns = ...
local Compat = ns.Compat

local FocusManager = ns:NewModule("FocusManager")
ns.FocusManager = FocusManager

local registry = {} -- widget -> opts
local contexts = {} -- stack of { name, opts, last }
local current -- focused widget
local glow
local tooltipToken = 0

-- ---------------------------------------------------------------------------
-- Pure navigation math
-- ---------------------------------------------------------------------------

local DIRS = {
    up = { 0, 1 },
    down = { 0, -1 },
    left = { -1, 0 },
    right = { 1, 0 },
}
FocusManager.DIRS = DIRS

--- rects: list of { x = centerX, y = centerY } (WoW coordinates: y grows upwards).
--- Returns the index of the best candidate in direction dir from rects[fromIndex], or nil.
--- Score = primaryDelta + 2 × |secondaryDelta|; candidates need a positive primary delta.
function FocusManager.PickNeighbor(rects, fromIndex, dir)
    local d = DIRS[dir]
    local from = rects[fromIndex]
    if not d or not from then
        return nil
    end
    local best, bestScore
    for i, r in ipairs(rects) do
        if i ~= fromIndex and r then
            local dx, dy = r.x - from.x, r.y - from.y
            local primary = dx * d[1] + dy * d[2]
            if primary > 0.5 then
                local secondary = math.abs(dx * d[2] + dy * d[1])
                local score = primary + 2 * secondary
                if not bestScore or score < bestScore - 0.001 then
                    best, bestScore = i, score
                end
            end
        end
    end
    return best
end

-- ---------------------------------------------------------------------------
-- Registration & contexts
-- ---------------------------------------------------------------------------

function FocusManager:Register(widget, opts)
    opts = opts or {}
    opts.context = opts.context or "MAIN"
    registry[widget] = opts
    widget.bjFocus = opts
    return widget
end

function FocusManager:Unregister(widget)
    registry[widget] = nil
    if widget then
        widget.bjFocus = nil
    end
    if current == widget then
        self:ClearFocus()
    end
end

function FocusManager:GetOptions(widget)
    return registry[widget]
end

local function top()
    return contexts[#contexts]
end

function FocusManager:GetContext()
    local c = top()
    return c and c.name or nil
end

function FocusManager:GetContextOptions()
    local c = top()
    return c and c.opts
end

function FocusManager:PushContext(name, opts)
    for i = #contexts, 1, -1 do
        if contexts[i].name == name then
            table.remove(contexts, i)
        end
    end
    local prev = top()
    if prev then
        prev.last = current
    end
    contexts[#contexts + 1] = { name = name, opts = opts or {} }
    self:ClearFocus()
    if self:IsActive() then
        self:FocusDefault()
    end
end

--- Pop the named context (or the top one). Restores the previous context's last focus.
function FocusManager:PopContext(name)
    local removed, wasTop
    for i = #contexts, 1, -1 do
        if not name or contexts[i].name == name then
            wasTop = i == #contexts
            removed = table.remove(contexts, i)
            break
        end
    end
    if not removed or not wasTop then
        return
    end
    self:ClearFocus()
    local c = top()
    if c and self:IsActive() then
        if c.last and self:IsFocusable(c.last) then
            self:SetFocus(c.last)
        else
            self:FocusDefault()
        end
    end
end

function FocusManager:ClearContexts()
    contexts = {}
    self:ClearFocus()
end

function FocusManager:IsFocusable(widget)
    local opts = registry[widget]
    if not opts then
        return false
    end
    local c = top()
    if not c or opts.context ~= c.name then
        return false
    end
    if widget.IsVisible and not widget:IsVisible() then
        return false
    end
    if widget.IsEnabled and widget:IsEnabled() == false and not opts.focusDisabled then
        return false
    end
    return true
end

--- Visible, enabled widgets of the current context.
function FocusManager:GetCandidates()
    local list = {}
    for widget in pairs(registry) do
        if self:IsFocusable(widget) then
            list[#list + 1] = widget
        end
    end
    table.sort(list, function(a, b)
        local oa, ob = registry[a].order or 0, registry[b].order or 0
        if oa ~= ob then
            return oa < ob
        end
        local ax, ay = a:GetCenter()
        local bx, by = b:GetCenter()
        ax, ay, bx, by = ax or 0, ay or 0, bx or 0, by or 0
        if ay ~= by then
            return ay > by
        end
        return ax < bx
    end)
    return list
end

local function rectOf(widget)
    local x, y = widget:GetCenter()
    local s = widget.GetEffectiveScale and widget:GetEffectiveScale() or 1
    return { x = (x or 0) * s, y = (y or 0) * s }
end

-- ---------------------------------------------------------------------------
-- Visuals
-- ---------------------------------------------------------------------------

--- Controller visuals active? (Gamepad module decides; keyboard navigation setting forces it.)
function FocusManager:IsActive()
    if self.forceActive then
        return true
    end
    local gp = ns.Gamepad
    if gp and gp.IsVisualActive and gp:IsVisualActive() then
        return true
    end
    return ns.db and ns.db.global.controller.keyboardNav == true or false
end

local function ensureGlow()
    if glow then
        return glow
    end
    glow = CreateFrame("Frame", nil, _G.UIParent)
    glow:SetFrameStrata("TOOLTIP")
    local c = ns.Theme and ns.Theme.colors.FOCUS or { 0.25, 0.75, 1 }
    glow.edges = {}
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = glow:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(c[1], c[2], c[3], 0.9)
        glow.edges[i] = t
        if side == "TOP" or side == "BOTTOM" then
            t:SetHeight(2)
            t:SetPoint(side .. "LEFT", glow, side .. "LEFT", 0, 0)
            t:SetPoint(side .. "RIGHT", glow, side .. "RIGHT", 0, 0)
        else
            t:SetWidth(2)
            t:SetPoint("TOP" .. side, glow, "TOP" .. side, 0, 0)
            t:SetPoint("BOTTOM" .. side, glow, "BOTTOM" .. side, 0, 0)
        end
    end
    glow:Hide()
    return glow
end

local function showVisual(widget)
    local g = ensureGlow()
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", widget, "TOPLEFT", -3, 3)
    g:SetPoint("BOTTOMRIGHT", widget, "BOTTOMRIGHT", 3, -3)
    g:Show()
    tooltipToken = tooltipToken + 1
    local token = tooltipToken
    Compat.After(0.2, function()
        if token ~= tooltipToken or current ~= widget then
            return
        end
        local opts = registry[widget]
        if opts and opts.tooltip then
            local ok, err = pcall(opts.tooltip, widget)
            if not ok then
                geterrorhandler()(err)
            end
        elseif widget.GetScript and widget:GetScript("OnEnter") then
            pcall(widget:GetScript("OnEnter"), widget)
        end
    end)
end

local function hideVisual(widget)
    tooltipToken = tooltipToken + 1
    if glow then
        glow:Hide()
    end
    if widget and widget.GetScript and widget:GetScript("OnLeave") then
        pcall(widget:GetScript("OnLeave"), widget)
    elseif _G.GameTooltip and _G.GameTooltip.GetOwner and _G.GameTooltip:GetOwner() == widget then
        _G.GameTooltip:Hide()
    end
end

--- Called when the controller mode changes (mouse use in AUTO mode hides visuals).
function FocusManager:RefreshVisual()
    if current and not self:IsFocusable(current) then
        self:ClearFocus()
    end
    if self:IsActive() then
        if current then
            showVisual(current)
        elseif top() then
            self:FocusDefault()
        end
    else
        hideVisual(current)
    end
end

-- ---------------------------------------------------------------------------
-- Focus
-- ---------------------------------------------------------------------------

function FocusManager:GetFocus()
    return current
end

function FocusManager:ClearFocus()
    local prev = current
    current = nil
    hideVisual(prev)
end

function FocusManager:SetFocus(widget)
    if not widget or not self:IsFocusable(widget) then
        if current == widget then self:ClearFocus() end
        return nil
    end
    if widget == current then
        return current
    end
    local prev = current
    hideVisual(prev)
    current = widget
    local c = top()
    if c then
        c.last = widget
    end
    local opts = registry[widget]
    if opts.scrollList and opts.scrollList.EnsureVisible then
        opts.scrollList:EnsureVisible(widget)
    end
    if opts.onFocus then
        opts.onFocus(widget)
    end
    if self:IsActive() then
        showVisual(widget)
    end
    ns:Fire("BJ_FOCUS_CHANGED", widget)
    return widget
end

function FocusManager:FocusDefault()
    local c = top()
    if not c then
        return nil
    end
    if current and not self:IsFocusable(current) then
        self:ClearFocus()
    end
    local def = c.opts.defaultFocus
    if type(def) == "function" then
        def = def()
    end
    if def and self:SetFocus(def) then
        return def
    end
    if c.last and self:SetFocus(c.last) then
        return c.last
    end
    local list = self:GetCandidates()
    return list[1] and self:SetFocus(list[1]) or nil
end

--- Move focus in a direction ("up"|"down"|"left"|"right"). Returns the new focus or nil.
function FocusManager:Move(dir)
    if not current or not self:IsFocusable(current) then
        return self:FocusDefault()
    end
    local opts = registry[current]
    local explicit = opts.neighbors and opts.neighbors[dir]
    if type(explicit) == "function" then
        explicit = explicit(current)
    end
    if explicit and self:IsFocusable(explicit) then
        return self:SetFocus(explicit)
    end
    if opts.scrollList and opts.scrollList.HandleFocusMove and opts.scrollList:HandleFocusMove(current, dir) then
        if self:IsActive() then
            showVisual(current) -- same widget, new content
        end
        return current
    end
    local list = self:GetCandidates()
    local rects, fromIndex = {}, nil
    for i, w in ipairs(list) do
        rects[i] = rectOf(w)
        if w == current then
            fromIndex = i
        end
    end
    local pick = fromIndex and FocusManager.PickNeighbor(rects, fromIndex, dir)
    if pick then
        return self:SetFocus(list[pick])
    end
    return nil
end

--- kind: "primary" (A / Enter) | "secondary" (X) | "tertiary" (Y)
function FocusManager:Activate(kind)
    local w = current
    if not w or not self:IsFocusable(w) then
        return false
    end
    local opts = registry[w]
    local fn = (kind == "secondary" and opts.onSecondary) or (kind == "tertiary" and opts.onTertiary) or (kind == "primary" and opts.onActivate)
    if fn then
        fn(w)
        return true
    end
    if kind == "primary" and w.Click then
        w:Click("LeftButton")
        return true
    end
    return false
end

--- B / back: let the top context decide; returns true if consumed.
function FocusManager:Back()
    local c = top()
    if c and c.opts.onBack then
        c.opts.onBack()
        return true
    end
    return false
end

local BUTTON_ACTIONS = {
    PADDUP = function(fm) return fm:Move("up") ~= nil end,
    PADDDOWN = function(fm) return fm:Move("down") ~= nil end,
    PADDLEFT = function(fm) return fm:LeftRight("left") end,
    PADDRIGHT = function(fm) return fm:LeftRight("right") end,
    PAD1 = function(fm) return fm:Activate("primary") end,
    PAD2 = function(fm) return fm:Back() end,
    PAD3 = function(fm) return fm:Activate("secondary") end,
    PAD4 = function(fm) return fm:Activate("tertiary") end,
}
FocusManager.BUTTON_ACTIONS = BUTTON_ACTIONS

--- Left/right: a focused selector cycles its value (opts.onLeft/onRight), otherwise spatial move.
function FocusManager:LeftRight(dir)
    if not self:IsFocusable(current) then
        return self:FocusDefault() ~= nil
    end
    local opts = registry[current]
    local fn
    if dir == "left" then
        fn = opts.onLeft
    elseif dir == "right" then
        fn = opts.onRight
    end
    if fn then
        fn(current)
        return true
    end
    return self:Move(dir) ~= nil
end

--- Context-level handlers (tabs, builds, …) are offered via opts.buttons of the top context.
function FocusManager:HandleButton(button)
    if button == "PADSYSTEM" or button == "PADSOCIAL" then
        return false -- never consumed
    end
    local c = top()
    if not c then
        return false
    end
    local handlers = c.opts.buttons
    if handlers and handlers[button] then
        handlers[button]()
        return true
    end
    if button ~= "PAD2" and BUTTON_ACTIONS[button] and not self:IsFocusable(current) then
        local stale = current ~= nil
        self:FocusDefault()
        -- Recover a hidden/disabled focus without activating a different control by accident.
        if stale or button:find("^PADD") then
            return true
        end
    end
    local action = BUTTON_ACTIONS[button]
    if action then
        action(self)
        return true -- navigation buttons are consumed while our window owns input
    end
    return false
end

local KEYS = {
    UP = "PADDUP", DOWN = "PADDDOWN", LEFT = "PADDLEFT", RIGHT = "PADDRIGHT",
    ENTER = "PAD1", SPACE = "PAD3", BACKSPACE = "PAD2",
    TAB = "PADRSHOULDER", ["SHIFT-TAB"] = "PADLSHOULDER",
}
FocusManager.KEYS = KEYS

--- Keyboard testing without a pad (setting controller.keyboardNav). Returns true if consumed.
function FocusManager:HandleKey(key)
    local button = KEYS[key]
    if not button then
        return false
    end
    return self:HandleButton(button)
end

function FocusManager:_Reset() -- tests
    registry, contexts, current = {}, {}, nil
end
