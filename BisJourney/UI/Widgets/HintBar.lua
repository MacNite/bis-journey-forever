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
    end

    function f:SetStatus(text)
        self.status:SetText(text or "")
    end

    return f
end
