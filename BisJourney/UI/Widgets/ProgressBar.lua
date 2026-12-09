--[[
    BiS Journey – UI/Widgets/ProgressBar.lua
    Progress bar with text overlay ("62 % · BiS 7/17"), colour by percent; reused for reputation
    (standing colours) and currency goals.

      local bar = Widgets.CreateProgressBar(parent, width, height)
      bar:SetProgress(0.62, "62 % · BiS 7/17", optionalColor)

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2.6
]]
local _, ns = ...
local Theme = ns.Theme
ns.Widgets = ns.Widgets or {}
local Widgets = ns.Widgets

local function colorFor(p)
    if p >= 1 then
        return { 0.3, 0.9, 0.3 }
    elseif p >= 0.66 then
        return { 0.6, 0.9, 0.3 }
    elseif p >= 0.33 then
        return { 1.0, 0.8, 0.2 }
    end
    return { 1.0, 0.45, 0.25 }
end
Widgets.ProgressColor = colorFor

function Widgets.CreateProgressBar(parent, width, height)
    local f = CreateFrame("StatusBar", nil, parent)
    f:SetSize(width or 200, height or 16)
    f:SetStatusBarTexture(Theme.textures.WHITE)
    f:SetMinMaxValues(0, 1)
    f:SetValue(0)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)
    f.bg = bg
    local text = Theme.FontString(f, "GameFontHighlightSmall")
    text:SetPoint("CENTER")
    text:SetJustifyH("CENTER")
    f.text = text

    function f:SetProgress(p, label, color)
        p = math.max(0, math.min(1, tonumber(p) or 0))
        self:SetValue(p)
        local c = color or colorFor(p)
        self:SetStatusBarColor(c[1], c[2], c[3], 0.9)
        self.text:SetText(label or ("%d %%"):format(math.floor(p * 100 + 0.5)))
    end

    return f
end
