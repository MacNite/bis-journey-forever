--[[
    BiS Journey – UI/Widgets/HintBar.lua
    Bottom bar with context-sensitive button hints (glyph + label), shown while the controller mode is
    active; in mouse mode the footer shows a status text instead (data version etc.).

      local bar = Widgets.CreateHintBar(parent)
      bar:SetHints({ {button="PAD1", label=L["DETAILS"]}, ... })   -- up to 6
      bar:SetStatus("data b9b5…")

    Glyphs come from ns.Gamepad:GetGlyph(button) (atlas markup or text such as "[A]").

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §17
]]
local _, ns = ...
local Theme = ns.Theme
ns.Widgets = ns.Widgets or {}
local Widgets = ns.Widgets

local MAX = 6

local TEXT_GLYPHS = {
    PAD1 = "[A]", PAD2 = "[B]", PAD3 = "[X]", PAD4 = "[Y]",
    PADLSHOULDER = "[LB]", PADRSHOULDER = "[RB]", PADLTRIGGER = "[LT]", PADRTRIGGER = "[RT]",
    PADDUP = "[Up]", PADDDOWN = "[Down]", PADDLEFT = "[Left]", PADDRIGHT = "[Right]",
    PADFORWARD = "[Menu]", PADBACK = "[View]", PADLSTICK = "[LS]", PADRSTICK = "[RS]",
}
Widgets.TEXT_GLYPHS = TEXT_GLYPHS

local function glyph(button)
    if ns.Gamepad and ns.Gamepad.GetGlyph then
        return ns.Gamepad:GetGlyph(button)
    end
    return TEXT_GLYPHS[button] or button
end

function Widgets.CreateHintBar(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(Theme.sizes.footer)
    f.items = {}
    for i = 1, MAX do
        local fs = Theme.FontString(f, "GameFontHighlightSmall")
        if i == 1 then
            fs:SetPoint("LEFT", f, "LEFT", 4, 0)
        else
            fs:SetPoint("LEFT", f.items[i - 1], "RIGHT", 16, 0)
        end
        f.items[i] = fs
    end
    f.status = Theme.FontString(f, "GameFontDisableSmall")
    f.status:SetPoint("RIGHT", f, "RIGHT", -4, 0)
    f.status:SetJustifyH("RIGHT")

    -- Hints that would run into the status text / past the window edge are hidden (small screens,
    -- long translations): the bar never draws outside its window.
    function f:FitHints()
        local avail = (self:GetWidth() or 0) - 8
        if avail <= 0 then
            return
        end
        local status = self.status:GetText()
        if status and status ~= "" then
            avail = avail - (self.status:GetStringWidth() or 0) - 16
        end
        local used = 0
        for i = 1, MAX do
            local fs = self.items[i]
            if fs:IsShown() then
                used = used + (i > 1 and 16 or 0) + (fs:GetStringWidth() or 0)
                if used > avail then
                    fs:Hide()
                end
            end
        end
    end

    function f:SetHints(hints)
        hints = hints or {}
        for i = 1, MAX do
            local h = hints[i]
            if h then
                self.items[i]:SetText(Theme.Color(glyph(h.button), "HEADER") .. " " .. h.label)
                self.items[i]:Show()
            else
                self.items[i]:SetText("")
                self.items[i]:Hide()
            end
        end
        self:FitHints()
    end

    function f:SetStatus(text)
        self.status:SetText(text or "")
        self:FitHints()
    end

    return f
end


--- Compact wrapping hints for dialogs rather than a clipped horizontal footer.
function Widgets.CreateDialogHints(parent, hints)
    local f = Theme.FontString(parent, "GameFontHighlightSmall")
    f:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 6, 4)
    f:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -6, 4)
    f:SetJustifyH("CENTER")
    f:SetWordWrap(true)
    local function refresh()
        local parts = {}
        for _, h in ipairs(hints) do
            parts[#parts + 1] = Theme.Color(glyph(h.button), "HEADER") .. " " .. h.label
        end
        f:SetText(table.concat(parts, "  "))
        f:SetShown(ns.Gamepad ~= nil and ns.Gamepad:GetMode() ~= "OFF"
            and ns.Gamepad:IsEnabled() and ns.db.global.controller.hints ~= false)
    end
    refresh()
    return f, refresh
end
