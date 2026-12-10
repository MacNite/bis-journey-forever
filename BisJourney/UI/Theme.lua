--[[
    BiS Journey – UI/Theme.lua
    Colours, symbols, spacing and small frame helpers shared by every widget/view.
    Blizzard-like chrome (templates when available, BackdropTemplate fallback), compact content area.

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

--- Dark backdrop with thin border (BackdropTemplate when available, plain textures otherwise).
function Theme.ApplyBackdrop(frame, bg, border)
    bg = bg or Theme.colors.BG
    if frame.SetBackdrop then
        local ok = pcall(frame.SetBackdrop, frame, {
            bgFile = Theme.textures.WHITE,
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        if ok then
            frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
            local b = border or { 0.4, 0.4, 0.45, 1 }
            frame:SetBackdropBorderColor(b[1], b[2], b[3], b[4] or 1)
            return
        end
    end
    local tex = frame.bjBg or frame:CreateTexture(nil, "BACKGROUND")
    frame.bjBg = tex
    tex:SetAllPoints()
    tex:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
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
    Theme.ApplyBackdrop(b, { 0.15, 0.15, 0.18, 0.95 })
    local fs = Theme.FontString(b, "GameFontNormal")
    fs:SetPoint("CENTER")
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
    local fs = Theme.FontString(parent, "GameFontNormalLarge")
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.25)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -2)
    line:SetPoint("RIGHT", parent, "RIGHT", -Theme.sizes.pad, 0)
    fs.line = line
    return fs
end

function Theme.PlaySound(kind)
    local kit = _G.SOUNDKIT
    if kit and kit[kind] and _G.PlaySound then
        pcall(_G.PlaySound, kit[kind])
    end
end
