--[[
    BiS Journey – UI/Theme.lua
    Colours, symbols, spacing and small frame helpers shared by every widget/view.
    Blizzard-like chrome (templates when available, BackdropTemplate fallback), compact content area.
    Skins (ui.skin): CLASSIC (default: gold-rimmed dialog frame, red buttons, quest-title font) and MODERN
    (flat dark); chrome is styled by role and restyled live on a skin change (BJ_SKIN_CHANGED).

    Rank/status markers: Blizzard fonts do not reliably contain ★ ◇ ⚑ ✓ ●, so ranks are shown as short
    coloured labels (BiS / Alt / Easy) and statuses as inline textures with a text fallback
    (setting ui.symbolStyle, see QUESTIONNAIRE Part B 51).

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §19
]]
local _, ns = ...
local L = ns.L

local Theme = {}
ns.Theme = Theme

Theme.colors = {
    BIS = { 1.00, 0.82, 0.00 },
    ALT = { 0.75, 0.80, 0.88 },
    EASY = { 0.40, 0.90, 0.40 },
    PENDING = { 0.50, 0.50, 0.50 },
    OWNED = { 0.30, 1.00, 0.30 },
    MISSING = { 0.60, 0.60, 0.60 },
    HEADER = { 1.00, 0.82, 0.00 },
    TEXT = { 1, 1, 1 },
    DIM = { 0.65, 0.65, 0.65 },
    WARN = { 1.00, 0.45, 0.25 },
    FOCUS = { 0.25, 0.75, 1.00 },
    BG = { 0.05, 0.05, 0.07, 0.92 },
    ROW = { 1, 1, 1, 0.04 },
    ROW_HL = { 1, 1, 1, 0.10 },
    EFFORT = {
        { 0.30, 0.90, 0.30 }, -- 1 trivial
        { 0.75, 0.95, 0.30 }, -- 2 easy
        { 1.00, 0.80, 0.20 }, -- 3 medium
        { 1.00, 0.45, 0.20 }, -- 4 hard
        { 0.75, 0.40, 1.00 }, -- 5 very hard / raid
    },
    STANDING = {
        { 0.80, 0.13, 0.13 }, { 1.00, 0.25, 0.00 }, { 0.93, 0.40, 0.13 }, { 1.00, 1.00, 0.00 },
        { 0.00, 0.80, 0.00 }, { 0.00, 0.80, 0.40 }, { 0.00, 0.80, 0.80 }, { 0.00, 1.00, 1.00 },
    },
}

Theme.sizes = {
    pad = 8,
    row = 40,
    icon = 37,
    smallIcon = 24,
    focusMin = 32,
    width = 900,
    height = 620,
    header = 64,
    tabs = 28,
    footer = 28,
}

Theme.textures = {
    EQUIPPED = "Interface\\RaidFrame\\ReadyCheck-Ready",
    OWNED = "Interface\\RaidFrame\\ReadyCheck-Waiting",
    MISSING = nil,
    QUESTION = 134400, -- INV_Misc_QuestionMark
    WHITE = "Interface\\Buttons\\WHITE8X8",
    PIN = "Interface\\Minimap\\Tracking\\None",
    -- Addon icon (minimap button, DataBroker, window title, macro): a parchment map for the "journey".
    -- Keep in sync with "## IconTexture" in BisJourney.toc (checked by tests/spec/ui_spec.lua).
    ICON = "Interface\\Icons\\INV_Misc_Map_01",
    ICON_NAME = "INV_Misc_Map_01", -- file name only (CreateMacro)
}

local function hex(c)
    return ("ff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
end
Theme.Hex = hex

--- "|cff......text|r"
function Theme.Color(text, colorKey)
    local c = type(colorKey) == "table" and colorKey or Theme.colors[colorKey] or Theme.colors.TEXT
    return "|c" .. hex(c) .. tostring(text) .. "|r"
end

function Theme.RankLabel(rank)
    if not rank then
        return ""
    end
    return Theme.Color(L["RANK_" .. rank], rank)
end

function Theme.StatusMarkup(status)
    local tex = Theme.textures[status]
    if not tex then
        return ""
    end
    if ns.db and ns.db.global.ui.symbolStyle == "TEXT" then
        return Theme.Color(L["STATUS_SHORT_" .. status], status == "EQUIPPED" and "OWNED" or "BIS")
    end
    return ("|T%s:14:14|t"):format(tex)
end

function Theme.EffortPips(tier)
    if type(tier) ~= "number" then
        return ""
    end
    local c = Theme.colors.EFFORT[tier] or Theme.colors.EFFORT[3]
    local filled = string.rep("||", tier) -- "||" renders a single pipe
    local empty = string.rep("||", 5 - tier)
    return Theme.Color(filled, c) .. Theme.Color(empty, { 0.3, 0.3, 0.3 })
end

function Theme.ClassColor(classFile)
    local colors = _G.RAID_CLASS_COLORS
    local c = colors and classFile and colors[classFile]
    if c then
        return { c.r, c.g, c.b }
    end
    return Theme.colors.TEXT
end

-- ---------------------------------------------------------------------------
-- Frame helpers
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- Skins (setting ui.skin: CLASSIC = default fantasy look, MODERN = flat dark)
-- ---------------------------------------------------------------------------
-- Every chrome element asks for a *role* (WINDOW, PANEL, POPUP, BUTTON, TAB, TAB_ACTIVE) instead of
-- raw colours; the active skin maps the role to backdrop files + colours. Only stock client textures are
-- used (no custom art), all with a plain-colour fallback when SetBackdrop is unavailable.
-- In-game check of the texture paths: docs/FOREVER_CLIENT_NOTES.md (in-game checklist).

local TEX_TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
local TEX_DIALOG_EDGE = "Interface\\DialogFrame\\UI-DialogBox-Border"
local TEX_DIALOG_BG = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"
local TEX_WHITE = Theme.textures.WHITE

Theme.SKINS = { "CLASSIC", "MODERN" }
Theme.DEFAULT_SKIN = "CLASSIC"

local GOLD = { 0.79, 0.63, 0.29, 1 }
local BRONZE = { 0.42, 0.29, 0.08, 1 }

Theme.skinDefs = {
    MODERN = {
        inset = 8, -- main window content inset
        roles = {
            WINDOW = { bgColor = { 0.05, 0.05, 0.07, 0.92 } },
            PANEL = { bgColor = { 0.06, 0.06, 0.08, 0.98 } },
            POPUP = { bgColor = { 0.08, 0.08, 0.10, 0.98 } },
            BUTTON = { bgColor = { 0.15, 0.15, 0.18, 0.95 } },
            TAB = { bgColor = { 0.15, 0.15, 0.18, 0.95 } },
            TAB_ACTIVE = { bgColor = { 0.30, 0.24, 0.05, 0.95 } },
        },
        defaults = { bgFile = TEX_WHITE, edgeFile = TEX_TOOLTIP_EDGE, edgeSize = 12, inset = 3, border = { 0.4, 0.4, 0.45, 1 } },
        fonts = { TITLE = { "GameFontNormalLarge" }, HEADER = { "GameFontNormalLarge" } },
        headerLine = { 1, 0.82, 0, 0.25 },
        tabText = { 0.85, 0.85, 0.85 },
        bar = TEX_WHITE,
    },
    CLASSIC = {
        inset = 12,
        roles = {
            -- carved stone/gold dialog frame on the dark dialog background
            WINDOW = { bgFile = TEX_DIALOG_BG, tile = true, tileSize = 32, edgeFile = TEX_DIALOG_EDGE, edgeSize = 24,
                inset = 6, bgColor = { 1, 1, 1, 0.95 }, border = { 1, 1, 1, 1 } },
            -- dark leather panels with a gold rim (detail overlay, toast)
            PANEL = { bgFile = TEX_DIALOG_BG, tile = true, tileSize = 32, bgColor = { 0.55, 0.42, 0.30, 0.97 }, border = GOLD, edgeSize = 14 },
            POPUP = { bgColor = { 0.09, 0.06, 0.04, 0.98 }, border = GOLD },
            -- classic red button with gold rim
            BUTTON = { bgColor = { 0.36, 0.07, 0.04, 0.95 }, border = { 0.85, 0.70, 0.36, 1 } },
            TAB = { bgColor = { 0.12, 0.09, 0.06, 0.95 }, border = BRONZE },
            TAB_ACTIVE = { bgColor = { 0.35, 0.25, 0.13, 0.97 }, border = { 0.95, 0.78, 0.35, 1 } },
        },
        defaults = { bgFile = TEX_WHITE, edgeFile = TEX_TOOLTIP_EDGE, edgeSize = 12, inset = 3, border = GOLD },
        -- first font object the client has wins (Morpheus quest-title font, then the default)
        fonts = { TITLE = { "QuestTitleFontBlackShadow", "QuestTitleFont", "GameFontNormalLarge" },
            HEADER = { "QuestTitleFont", "GameFontNormalLarge" } },
        headerLine = { 0.79, 0.63, 0.29, 0.6 },
        headerStrip = { 0.16, 0.12, 0.08, 0.85 },
        iconFrame = true,
        tabText = { 0.75, 0.68, 0.53 },
        bar = "Interface\\TargetingFrame\\UI-StatusBar",
    },
}

--- Key of the active skin (falls back to the default for unknown / missing values).
function Theme.GetSkin()
    local key = ns.db and ns.db.global and ns.db.global.ui and ns.db.global.ui.skin
    if key and Theme.skinDefs[key] then
        return key
    end
    return Theme.DEFAULT_SKIN
end

function Theme.Skin()
    return Theme.skinDefs[Theme.GetSkin()]
end

--- Resolved backdrop spec of a role in the active (or given) skin.
function Theme.RoleSpec(role, skinKey)
    local skin = Theme.skinDefs[skinKey or Theme.GetSkin()] or Theme.skinDefs[Theme.DEFAULT_SKIN]
    local r = skin.roles[role] or skin.roles.PANEL
    local d = skin.defaults
    return {
        bgFile = r.bgFile or d.bgFile,
        edgeFile = r.edgeFile or d.edgeFile,
        edgeSize = r.edgeSize or d.edgeSize,
        inset = r.inset or d.inset,
        tile = r.tile or false,
        tileSize = r.tileSize,
        bgColor = r.bgColor,
        border = r.border or d.border,
    }
end

-- Frames/regions styled by role, re-styled on a skin change (weak keys: no leaks).
local skinned = setmetatable({}, { __mode = "k" })

-- ---------------------------------------------------------------------------
-- Main window background opacity (ui.backgroundOpacity, 40–100 % in steps of 5). Only frames styled with
-- Theme.ApplyWindowBackdrop follow it; their skin's background alpha is multiplied, nothing else changes.
-- ---------------------------------------------------------------------------

Theme.OPACITY_MIN, Theme.OPACITY_MAX, Theme.OPACITY_STEP, Theme.OPACITY_DEFAULT = 40, 100, 5, 100
local opacityPreview = nil -- live value while the slider is dragged (not saved)

--- Clamp and snap a percentage; anything that is not a number gives the default (100).
function Theme.ClampOpacity(v)
    if type(v) ~= "number" or v ~= v then
        return Theme.OPACITY_DEFAULT
    end
    local min, max, step = Theme.OPACITY_MIN, Theme.OPACITY_MAX, Theme.OPACITY_STEP
    v = math.floor((v - min) / step + 0.5) * step + min
    return math.max(min, math.min(max, v))
end

--- Effective background opacity in percent (live preview, else the saved setting).
function Theme.BackgroundOpacity()
    if opacityPreview then
        return opacityPreview
    end
    local ui = ns.db and ns.db.global and ns.db.global.ui
    return Theme.ClampOpacity(ui and ui.backgroundOpacity)
end

local function applyBackdropSpec(frame, spec, bg, border, alpha)
    bg = bg or spec.bgColor
    border = border or spec.border
    if alpha and alpha ~= 1 then
        bg = { bg[1], bg[2], bg[3], (bg[4] or 1) * alpha } -- a copy: skin colours are shared
    end
    if frame.SetBackdrop then
        local ok = pcall(frame.SetBackdrop, frame, {
            bgFile = spec.bgFile,
            edgeFile = spec.edgeFile,
            tile = spec.tile, tileSize = spec.tileSize, edgeSize = spec.edgeSize,
            insets = { left = spec.inset, right = spec.inset, top = spec.inset, bottom = spec.inset },
        })
        if ok then
            frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
            frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
            if frame.bjBg then
                frame.bjBg:Hide()
            end
            return
        end
    end
    local tex = frame.bjBg or frame:CreateTexture(nil, "BACKGROUND")
    frame.bjBg = tex
    tex:SetAllPoints()
    tex:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
    tex:Show()
end

--- Style a frame. `role` is a role name (WINDOW, PANEL, POPUP, BUTTON, TAB, TAB_ACTIVE) – it then follows
--- skin changes – or, for older callers, a raw background colour table (+ optional border colour).
function Theme.ApplyBackdrop(frame, role, border)
    if type(role) == "table" then
        skinned[frame] = nil
        applyBackdropSpec(frame, Theme.RoleSpec("PANEL", "MODERN"), role, border or { 0.4, 0.4, 0.45, 1 })
        return
    end
    role = role or "WINDOW"
    skinned[frame] = { kind = "backdrop", role = role }
    applyBackdropSpec(frame, Theme.RoleSpec(role))
end

local function opacityFactor(info)
    return info and info.opacity and Theme.BackgroundOpacity() / 100 or 1
end

--- Main window backdrop: WINDOW role of the skin with the background opacity applied.
function Theme.ApplyWindowBackdrop(frame)
    local info = { kind = "backdrop", role = "WINDOW", opacity = true }
    skinned[frame] = info
    applyBackdropSpec(frame, Theme.RoleSpec("WINDOW"), nil, nil, opacityFactor(info))
end

local function reapplyOpacity()
    for obj, info in pairs(skinned) do
        if info.kind == "backdrop" and info.opacity then
            applyBackdropSpec(obj, Theme.RoleSpec(info.role), nil, nil, opacityFactor(info))
        end
    end
end

--- Live preview while dragging (nil ends the preview); the setting itself is not written.
function Theme.PreviewOpacity(percent)
    opacityPreview = percent and Theme.ClampOpacity(percent) or nil
    reapplyOpacity()
end

--- Apply the saved setting (after it changed); ends any preview.
function Theme.RefreshOpacity()
    opacityPreview = nil
    reapplyOpacity()
end

--- Font object name for a text role (TITLE, HEADER) in the active skin; only names the client has,
--- the last entry of the list is the safe default.
function Theme.Font(role)
    local list = Theme.Skin().fonts[role] or { "GameFontNormal" }
    for i = 1, #list - 1 do
        if _G[list[i]] then
            return list[i]
        end
    end
    return list[#list]
end

--- FontString that follows the skin's font for `role`.
function Theme.RoleFontString(parent, role, layer)
    local fs = Theme.FontString(parent, Theme.Font(role), layer)
    skinned[fs] = { kind = "font", role = role }
    return fs
end

--- StatusBar texture of the active skin (classic: textured unit-frame bar).
function Theme.SkinStatusBar(bar)
    skinned[bar] = { kind = "bar" }
    bar:SetStatusBarTexture(Theme.Skin().bar)
end

--- Re-style everything registered and tell the UI (BJ_SKIN_CHANGED) to update its extras.
function Theme.RefreshSkin()
    local skin = Theme.Skin()
    for obj, info in pairs(skinned) do
        if info.kind == "backdrop" then
            applyBackdropSpec(obj, Theme.RoleSpec(info.role), nil, nil, opacityFactor(info))
        elseif info.kind == "font" then
            local font = _G[Theme.Font(info.role)]
            if font and obj.SetFontObject then
                obj:SetFontObject(font)
            end
        elseif info.kind == "bar" then
            obj:SetStatusBarTexture(skin.bar)
        elseif info.kind == "line" then
            local c = skin.headerLine
            obj:SetColorTexture(c[1], c[2], c[3], c[4])
        end
    end
    if ns.Fire then
        ns:Fire("BJ_SKIN_CHANGED", Theme.GetSkin())
    end
end

--- Change the skin (saved in ns.db.global.ui.skin) and apply it live.
function Theme.SetSkin(key)
    if not Theme.skinDefs[key] then
        return false
    end
    ns.db.global.ui.skin = key
    Theme.RefreshSkin()
    return true
end

local BACKDROP_TEMPLATE = "BackdropTemplate"
Theme.BACKDROP_TEMPLATE = BACKDROP_TEMPLATE

--- CreateFrame with BackdropTemplate when the client has it.
function Theme.CreatePanel(parent, name, frameType)
    local ok, frame = pcall(CreateFrame, frameType or "Frame", name, parent, _G.BackdropTemplateMixin and BACKDROP_TEMPLATE or nil)
    if not ok or not frame then
        frame = CreateFrame(frameType or "Frame", name, parent)
    end
    return frame
end

function Theme.FontString(parent, font, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY", font or "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

--- Plain text button (non-secure, focusable by the FocusManager when registered).
function Theme.CreateButton(parent, text, width, height)
    local b = Theme.CreatePanel(parent, nil, "Button")
    b:SetSize(width or 120, math.max(height or 26, 26))
    Theme.ApplyBackdrop(b, "BUTTON")
    local fs = Theme.FontString(b, "GameFontNormal")
    -- Anchored on both sides: a label longer than the button is truncated ("…") instead of drawing
    -- outside it (long translations, larger client text size, low resolutions).
    fs:SetPoint("LEFT", b, "LEFT", 2, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    fs:SetJustifyH("CENTER")
    fs:SetText(text or "")
    b.label = fs
    b:SetFontString(fs)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.08)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    function b:SetLabel(t)
        self.label:SetText(t)
    end
    function b:SetEnabledState(enabled)
        self:SetEnabled(enabled)
        self.label:SetTextColor(enabled and 1 or 0.5, enabled and 0.82 or 0.5, enabled and 0 or 0.5)
    end
    return b
end

--- Section header text with a thin line.
function Theme.CreateHeader(parent, text)
    local fs = Theme.RoleFontString(parent, "HEADER")
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    local c = Theme.Skin().headerLine
    line:SetColorTexture(c[1], c[2], c[3], c[4])
    skinned[line] = { kind = "line" }
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -2)
    line:SetPoint("RIGHT", parent, "RIGHT", -Theme.sizes.pad, 0)
    fs.line = line
    return fs
end

-- ---------------------------------------------------------------------------
-- Screen fit (small / low-resolution screens such as the Steam Deck, large UI scale)
-- ---------------------------------------------------------------------------

Theme.SCREEN_MARGIN = 16
Theme.MIN_FIT_SCALE = 0.5

-- Frames fitted with Theme.FitToScreen and their wanted scale (weak keys: no leaks).
local fitted = setmetatable({}, { __mode = "k" })

--- Visible size of the screen in UIParent units (0, 0 when unknown).
function Theme.ScreenSize()
    local parent = _G.UIParent
    if not parent then
        return 0, 0
    end
    return parent:GetWidth() or 0, parent:GetHeight() or 0
end

--- Largest scale ≤ `want` at which a frame of `width` × `height` (unscaled, child of UIParent) fits on the
--- screen with `margin` around it. Never below Theme.MIN_FIT_SCALE; `want` when the screen size is unknown.
function Theme.FitScale(width, height, want, margin)
    want = want or 1
    margin = margin or Theme.SCREEN_MARGIN
    local sw, sh = Theme.ScreenSize()
    if not width or not height or width <= 0 or height <= 0 or sw <= 2 * margin or sh <= 2 * margin then
        return want
    end
    local fit = math.min((sw - 2 * margin) / width, (sh - 2 * margin) / height)
    return math.max(Theme.MIN_FIT_SCALE, math.min(want, fit))
end

local fitEventsRegistered = false

local function refitAll()
    for f, want in pairs(fitted) do
        Theme.FitToScreen(f, want)
    end
end

--- Scale a top-level frame (parent UIParent) down so it fits on the screen; `want` is the wanted scale
--- (default 1). Re-applied automatically when the UI scale or the resolution changes.
function Theme.FitToScreen(frame, want)
    if not frame then
        return 1
    end
    want = want or 1
    fitted[frame] = want
    local scale = Theme.FitScale(frame:GetWidth(), frame:GetHeight(), want)
    frame:SetScale(scale)
    if not fitEventsRegistered and ns.RegisterEvent then
        fitEventsRegistered = true
        ns:RegisterEvent("UI_SCALE_CHANGED", Theme, refitAll)
        ns:RegisterEvent("DISPLAY_SIZE_CHANGED", Theme, refitAll)
    end
    return scale
end

--- Re-centre a top-level frame that lies (partly) outside the screen, e.g. a position saved on a bigger
--- screen or before the frame was scaled down. Returns true if it was moved.
function Theme.KeepOnScreen(frame)
    if not frame or not frame.GetLeft then
        return false
    end
    local l, r, t, b = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    local sw, sh = Theme.ScreenSize()
    if not (l and r and t and b) or sw <= 0 or sh <= 0 then
        return false
    end
    local s = frame:GetScale() or 1
    if l * s < -1 or b * s < -1 or r * s > sw + 1 or t * s > sh + 1 then
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 0)
        return true
    end
    return false
end

function Theme.PlaySound(kind)
    local kit = _G.SOUNDKIT
    if kit and kit[kind] and _G.PlaySound then
        pcall(_G.PlaySound, kit[kind])
    end
end

-- Live skin switch from the Settings tab / Blizzard settings panel.
if ns.On then
    ns:On("BJ_SETTINGS_CHANGED", Theme, function(_, _, path)
        if path == "ui.skin" then
            Theme.RefreshSkin()
        end
    end)
end
