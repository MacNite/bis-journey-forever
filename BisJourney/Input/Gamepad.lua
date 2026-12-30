--[[
    BiS Journey – Input/Gamepad.lua
    Native gamepad support: detection (C_GamePad, GAME_PAD_* events), modes (controller.mode AUTO / NATIVE /
    CONSOLEPORT / OFF), input capture for our windows (EnableGamePadButton/Stick + OnGamePadButtonDown/Up +
    OnGamePadStick → FocusManager), D-pad/stick repeat (0.35 s delay, 0.08 s rate), right stick scrolling,
    glyphs (Blizzard atlases validated with C_Texture.GetAtlasInfo, else text) and vibration.

    Every client call is existence-checked and pcall-guarded; input settings change only out of combat
    (queued until PLAYER_REGEN_ENABLED). PADSYSTEM / PADSOCIAL are never consumed by the FocusManager.

      Gamepad:IsVisualActive()  Gamepad:OwnsInput()  Gamepad:AttachWindow(f)  Gamepad:DetachWindow(f)
      Gamepad:GetGlyph(button)  Gamepad:Rumble()     Gamepad:GetMode()

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §15, §17
]]
local _, ns = ...
local Compat = ns.Compat

local Gamepad = ns:NewModule("Gamepad")
ns.Gamepad = Gamepad

local REPEAT_DELAY, REPEAT_RATE = 0.35, 0.08
local STICK_THRESHOLD = 0.6
local SCROLL_SPEED = 600 -- pixels per second at full deflection (scroll panels), rows for lists scaled
Gamepad.REPEAT_DELAY, Gamepad.REPEAT_RATE = REPEAT_DELAY, REPEAT_RATE

local attached = {} -- [frame] = true (wanted), frame.bjPadEnabled = applied
local pendingApply = false
local order, owner, watch = {}, nil, nil
local nativeBlocked, nativeBeta
local function externalFocus()
    return Compat.IsNativeGamepadUIEnabled() == true and Compat.GetNativeGamepadFocus() ~= nil
end
local stickDir
Gamepad.active = false -- last input came from the gamepad

local function settings()
    return ns.db and ns.db.global.controller or { mode = "AUTO", glyphs = "AUTO" }
end

function Gamepad:GetMode()
    local mode = settings().mode or "AUTO"
    if mode == "CONSOLEPORT" and not (ns.ConsolePort and ns.ConsolePort:IsAvailable()) then
        return "NATIVE"
    end
    return mode
end

function Gamepad:IsEnabled()
    return Compat.IsGamePadEnabled()
end

--- Is ConsolePort's cursor handling our frames (then we stay out of the way)?
local function consolePortHandles()
    local mode = settings().mode or "AUTO"
    return (mode == "AUTO" or mode == "CONSOLEPORT") and ns.ConsolePort ~= nil and ns.ConsolePort:IsActive()
end

--- Focus visuals + hint bar shown?
function Gamepad:IsVisualActive()
    local mode = self:GetMode()
    if mode == "OFF" or consolePortHandles() or externalFocus() then
        return false
    end
    if mode == "NATIVE" or mode == "CONSOLEPORT" then
        return true
    end
    return self.active == true
end

--- Should our windows capture gamepad buttons?
function Gamepad:OwnsInput()
    local mode = self:GetMode()
    if mode == "OFF" or consolePortHandles() or externalFocus() then
        return false
    end
    return self:IsEnabled() or mode == "NATIVE"
end

-- ---------------------------------------------------------------------------
-- Repeat handling (D-pad and left stick)
-- ---------------------------------------------------------------------------

local repeater = CreateFrame("Frame")
repeater:Hide()
Gamepad.repeater = repeater
local scrollRepeater = CreateFrame("Frame")
scrollRepeater:Hide()
Gamepad.scrollRepeater = scrollRepeater

local function stopScroll()
    scrollRepeater.y, scrollRepeater.context = nil, nil
    scrollRepeater:Hide()
end

local function startRepeat(button)
    repeater.button = button
    repeater.elapsed = 0
    repeater.nextAt = REPEAT_DELAY
    repeater:Show()
end

local function stopRepeat(button)
    if button == nil or repeater.button == button then
        repeater.button = nil
        repeater:Hide()
    end
end
Gamepad.StopRepeat = stopRepeat

local function resetInput()
    stopRepeat()
    stickDir = nil
    stopScroll()
end

repeater:SetScript("OnUpdate", function(self, elapsed)
    if not self.button or not Gamepad:OwnsInput() or Compat.InCombat() or not ns.FocusManager:GetContext() then
        resetInput()
        return
    end
    self.elapsed = self.elapsed + elapsed
    while self.elapsed >= self.nextAt do
        self.nextAt = self.nextAt + REPEAT_RATE
        ns.FocusManager:HandleButton(self.button)
    end
end)

local REPEATABLE = { PADDUP = true, PADDDOWN = true, PADDLEFT = true, PADDRIGHT = true }

--- Button down from any attached frame. Returns true if consumed.
function Gamepad:OnButtonDown(button)
    if not self:OwnsInput() or Compat.InCombat() then
        resetInput()
        return false
    end
    if not self.active then
        self.active = true
        ns:Fire("BJ_CONTROLLER_MODE_CHANGED", "ACTIVE")
    end
    local consumed = ns.FocusManager:HandleButton(button)
    if consumed and REPEATABLE[button] then
        startRepeat(button)
    end
    return consumed
end

--- Mouse input inside our windows: in AUTO the focus visuals hide until the next gamepad press.
function Gamepad:OnMouseUsed()
    if self.active and self:GetMode() == "AUTO" then
        self.active = false
        resetInput()
        ns:Fire("BJ_CONTROLLER_MODE_CHANGED", "MOUSE")
    end
end

function Gamepad:OnButtonUp(button)
    stopRepeat(button)
end

local function scrollStep(y, elapsed)
    local fm = ns.FocusManager
    local focus = fm:GetFocus()
    local opts = fm:IsFocusable(focus) and fm:GetOptions(focus)
    local context = fm:GetContextOptions()
    local list = opts and opts.scrollList
    if not list and context and context.scrollList then list = context.scrollList() end
    if not list or not list.ScrollBy then return end
    if list.offset ~= nil then
        scrollRepeater.rows = (scrollRepeater.rows or 0) + math.abs(y) * elapsed * 10
        local count = math.floor(scrollRepeater.rows)
        if count > 0 then
            scrollRepeater.rows = scrollRepeater.rows - count
            list:ScrollBy(y > 0 and -count or count)
        end
    else
        list:ScrollBy(-y * SCROLL_SPEED * elapsed)
    end
end

scrollRepeater:SetScript("OnUpdate", function(self, elapsed)
    if not self.y or not Gamepad:OwnsInput() or Compat.InCombat()
        or self.context ~= ns.FocusManager:GetContext() then
        stopScroll()
        return
    end
    scrollStep(self.y, math.min(elapsed, 0.1))
end)

--- Stick input: left stick navigates (with repeat), right stick scrolls the focused list/panel.
function Gamepad:OnStick(stick, x, y, len)
    if not self:OwnsInput() or Compat.InCombat() then
        resetInput()
        return
    end
    x, y, len = tonumber(x) or 0, tonumber(y) or 0, tonumber(len) or 0
    if stick == "Left" or stick == "Movement" then
        local dir
        if len >= STICK_THRESHOLD then
            if math.abs(x) > math.abs(y) then
                dir = x > 0 and "PADDRIGHT" or "PADDLEFT"
            else
                dir = y > 0 and "PADDUP" or "PADDDOWN"
            end
        end
        if dir ~= stickDir then
            if stickDir then
                stopRepeat(stickDir)
            end
            stickDir = dir
            if dir then
                self:OnButtonDown(dir)
            end
        end
    elseif stick == "Right" or stick == "Camera" then
        if len < 0.25 or math.abs(y) < 0.25 then
            stopScroll()
            return
        end
        if not self.active then
            self.active = true
            ns:Fire("BJ_CONTROLLER_MODE_CHANGED", "ACTIVE")
        end
        local wasActive = scrollRepeater.y ~= nil and scrollRepeater.context == ns.FocusManager:GetContext()
        scrollRepeater.context = ns.FocusManager:GetContext()
        local reversed = wasActive and scrollRepeater.y * y < 0
        scrollRepeater.y = y
        if not wasActive or reversed then
            scrollRepeater.rows = 1
            scrollStep(y, 0.016)
        end
        scrollRepeater:Show()
    end
end

-- ---------------------------------------------------------------------------
-- Attaching windows
-- ---------------------------------------------------------------------------

local function setEnabled(frame, on)
    if not Compat.FrameSupportsGamePad(frame) then
        return false
    end
    local ok, result = pcall(frame.EnableGamePadButton, frame, on)
    if not ok or result == false then
        return false
    end
    frame.bjPadEnabled = on or nil
    if type(frame.EnableGamePadStick) == "function" then
        local stickOK, stickResult = pcall(frame.EnableGamePadStick, frame, on and frame.bjPadStickScript == true)
        frame.bjPadStickEnabled = stickOK and stickResult ~= false and on and frame.bjPadStickScript == true or nil
    end
    return true
end

local function installScripts(frame)
    if frame.bjPadScripts then
        return true
    end
    local down = pcall(frame.SetScript, frame, "OnGamePadButtonDown", function(f, button) if f == owner and f.bjPadEnabled then Gamepad:OnButtonDown(button) end end)
    local up = pcall(frame.SetScript, frame, "OnGamePadButtonUp", function(f, button) if f == owner then Gamepad:OnButtonUp(button) end end)
    local stick = pcall(frame.SetScript, frame, "OnGamePadStick", function(f, name, x, y, len) if f == owner and f.bjPadStickEnabled then Gamepad:OnStick(name, x, y, len) end end)
    frame.bjPadScripts = down and up or nil
    frame.bjPadStickScript = stick or nil
    return frame.bjPadScripts == true
end

--- One visible root owns input. Never edit Blizzard binding groups or override bindings.
local function visibleRoot()
    for i = #order, 1, -1 do
        if attached[order[i]] and order[i]:IsShown() then return order[i] end
    end
end

local function removeFromOrder(frame)
    for i = #order, 1, -1 do
        if order[i] == frame then table.remove(order, i) end
    end
end

function Gamepad:GetStatus()
    return {
        hardware = self:IsEnabled(), nativeUI = Compat.IsNativeGamepadUIEnabled(),
        nativeFocus = externalFocus(), mode = self:GetMode(),
        consolePort = consolePortHandles(), captured = owner ~= nil and owner.bjPadEnabled == true,
        window = owner,
    }
end

function Gamepad:Apply()
    if Compat.InCombat() then
        pendingApply = true
        return false
    end
    pendingApply = false
    local root = visibleRoot()
    if root and ns.ConsolePort then ns.ConsolePort:RegisterFrame(root) end
    local target = self:OwnsInput() and root or nil
    if owner ~= target or not target then resetInput() end
    owner = nil
    local success = true
    -- Release the old root before enabling another; a failed release must not create two captures.
    for frame, wanted in pairs(attached) do
        if frame ~= target and frame.bjPadEnabled then
            if not setEnabled(frame, false) then
                success = false
                ns:Debug("Gamepad: input release rejected")
            end
        end
        if not wanted and not frame.bjPadEnabled then attached[frame] = nil end
    end
    if target and success then
        if not installScripts(target) then
            success = false
            ns:Debug("Gamepad: button handler unavailable")
        elseif not target.bjPadEnabled and not setEnabled(target, true) then
            success = false
            ns:Debug("Gamepad: input capture rejected")
        else
            owner = target
        end
    end
    nativeBlocked, nativeBeta = externalFocus(), Compat.IsNativeGamepadUIEnabled()
    return success
end

local function updateWatch()
    if #order > 0 and not watch then
        watch = Compat.NewTicker(0.2, function()
            if nativeBlocked ~= externalFocus() or nativeBeta ~= Compat.IsNativeGamepadUIEnabled() then
                nativeBlocked, nativeBeta = externalFocus(), Compat.IsNativeGamepadUIEnabled()
                Gamepad:Apply()
                ns:Fire("BJ_CONTROLLER_MODE_CHANGED", "NATIVE_UI")
            end
        end)
    elseif #order == 0 and watch then
        watch:Cancel()
        watch = nil
    end
end

function Gamepad:AttachWindow(frame)
    if not frame then return end
    attached[frame] = true
    removeFromOrder(frame)
    order[#order + 1] = frame
    self:Apply()
    updateWatch()
end

function Gamepad:DetachWindow(frame)
    if not frame then return end
    resetInput()
    attached[frame] = false
    removeFromOrder(frame)
    self:Apply()
    updateWatch()
end

function Gamepad:IsAttached(frame)
    return frame == owner and attached[frame] == true and frame.bjPadEnabled == true
end

-- ---------------------------------------------------------------------------
-- Glyphs
-- ---------------------------------------------------------------------------

local TEXT = {
    XBOX = {
        PAD1 = "[A]", PAD2 = "[B]", PAD3 = "[X]", PAD4 = "[Y]",
        PADLSHOULDER = "[LB]", PADRSHOULDER = "[RB]", PADLTRIGGER = "[LT]", PADRTRIGGER = "[RT]",
        PADFORWARD = "[Menu]", PADBACK = "[View]",
    },
    PLAYSTATION = {
        PAD1 = "[Cross]", PAD2 = "[Circle]", PAD3 = "[Square]", PAD4 = "[Triangle]",
        PADLSHOULDER = "[L1]", PADRSHOULDER = "[R1]", PADLTRIGGER = "[L2]", PADRTRIGGER = "[R2]",
        PADFORWARD = "[Options]", PADBACK = "[Share]",
    },
    COMMON = {
        PADDUP = "[Up]", PADDDOWN = "[Down]", PADDLEFT = "[Left]", PADDRIGHT = "[Right]",
        PADLSTICK = "[LS]", PADRSTICK = "[RS]",
    },
}
Gamepad.TEXT = TEXT

-- Candidate atlas names (retail naming); only used if C_Texture.GetAtlasInfo confirms them in game.
local ATLAS = {
    XBOX = { PAD1 = "Gamepad_Ltr_A_64", PAD2 = "Gamepad_Ltr_B_64", PAD3 = "Gamepad_Ltr_X_64", PAD4 = "Gamepad_Ltr_Y_64",
        PADLSHOULDER = "Gamepad_Ltr_LB_64", PADRSHOULDER = "Gamepad_Ltr_RB_64", PADLTRIGGER = "Gamepad_Ltr_LT_64",
        PADRTRIGGER = "Gamepad_Ltr_RT_64", PADFORWARD = "Gamepad_Ltr_Menu_64", PADBACK = "Gamepad_Ltr_View_64" },
    PLAYSTATION = { PAD1 = "Gamepad_Shp_Cross_64", PAD2 = "Gamepad_Shp_Circle_64", PAD3 = "Gamepad_Shp_Square_64",
        PAD4 = "Gamepad_Shp_Triangle_64", PADLSHOULDER = "Gamepad_Shp_L1_64", PADRSHOULDER = "Gamepad_Shp_R1_64",
        PADLTRIGGER = "Gamepad_Shp_L2_64", PADRTRIGGER = "Gamepad_Shp_R2_64", PADFORWARD = "Gamepad_Shp_Options_64",
        PADBACK = "Gamepad_Shp_Share_64" },
}
local atlasOk = {}

local function atlasExists(name)
    if atlasOk[name] ~= nil then
        return atlasOk[name]
    end
    local T = _G.C_Texture
    local ok, info = false, nil
    if T and type(T.GetAtlasInfo) == "function" then
        ok, info = pcall(T.GetAtlasInfo, name)
    end
    atlasOk[name] = (ok and type(info) == "table") and true or false
    return atlasOk[name]
end

--- Controller family of the active device: "PLAYSTATION" for Sony devices, else "XBOX".
function Gamepad:DetectStyle()
    local G = _G.C_GamePad
    if not G then
        return "XBOX"
    end
    local id = G.GetActiveDeviceID and select(2, pcall(G.GetActiveDeviceID))
    if type(id) ~= "number" or not G.GetDeviceRawState then
        return "XBOX"
    end
    local ok, raw = pcall(G.GetDeviceRawState, id)
    if ok and type(raw) == "table" then
        local vendor = raw.vendorID
        local name = type(raw.name) == "string" and raw.name:lower() or ""
        if vendor == 1356 or name:find("playstation", 1, true) or name:find("dualsense", 1, true) or name:find("dualshock", 1, true) then
            return "PLAYSTATION"
        end
    end
    return "XBOX"
end

function Gamepad:GetGlyph(button)
    local style = settings().glyphs or "AUTO"
    if style == "AUTO" then
        style = self:DetectStyle()
    end
    if style ~= "TEXT" then
        local atlas = ATLAS[style] and ATLAS[style][button]
        if atlas and atlasExists(atlas) then
            return ("|A:%s:16:16|a"):format(atlas)
        end
    end
    local family = style == "PLAYSTATION" and "PLAYSTATION" or "XBOX"
    return TEXT[family][button] or TEXT.COMMON[button] or button
end

-- ---------------------------------------------------------------------------
-- Vibration
-- ---------------------------------------------------------------------------

function Gamepad:Rumble()
    if settings().vibration and self:IsEnabled() then
        Compat.SetVibration("Low", 0.4)
        Compat.After(0.25, function() Compat.SetVibration("Low", 0) end)
        return true
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Lifecycle
-- ---------------------------------------------------------------------------

function Gamepad:OnEnable()
    self.active = Compat.IsGamePadActive() and self:IsEnabled() or false
    local function changed(reason)
        Gamepad:Apply()
        ns:Fire("BJ_CONTROLLER_MODE_CHANGED", reason)
    end
    ns:RegisterEvent("GAME_PAD_ACTIVE_CHANGED", self, function(_, _, isActive)
        Gamepad.active = isActive == true
        if not Gamepad.active then
            resetInput()
        end
        changed("ACTIVE")
    end)
    ns:RegisterEvent("GAME_PAD_CONNECTED", self, function() changed("CONNECTED") end)
    ns:RegisterEvent("GAME_PAD_DISCONNECTED", self, function()
        Gamepad.active = false
        resetInput()
        changed("DISCONNECTED")
    end)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", self, function()
        if pendingApply then
            Gamepad:Apply()
        end
    end)
    ns:RegisterEvent("PLAYER_REGEN_DISABLED", self, function()
        resetInput()
        -- EnableGamePadButton can be restricted in combat. Hiding our own unprotected
        -- windows releases delivery without mutating secure bindings in combat.
        if owner and owner.bjPadEnabled then
            local closing = {}
            for i = #order, 1, -1 do closing[#closing + 1] = order[i] end
            for _, frame in ipairs(closing) do
                if frame:IsShown() then Compat.Try(frame.Hide, frame) end
            end
        end
        owner = nil
        pendingApply = true
    end)
    ns:RegisterEvent("GAME_PAD_CONFIGS_CHANGED", self, function() changed("CONFIG") end)
    ns:RegisterEvent("ADDON_LOADED", self, function(_, _, name)
        if name == "ConsolePort" then changed("CONSOLEPORT") end
    end)
    ns:On("BJ_SETTINGS_CHANGED", self, function(_, _, path)
        if type(path) == "string" and path:find("^controller") then
            changed("SETTINGS")
        end
    end)
end
