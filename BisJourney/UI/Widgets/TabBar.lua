--[[
    BiS Journey – UI/Widgets/TabBar.lua
    Top tab bar (Paperdoll, Loot, Journey, Tracker, Settings). Mouse click; LB/RB cycle on controller
    (handled by MainFrame through the FocusManager context buttons).

      local bar = Widgets.CreateTabBar(parent, { {key="PAPERDOLL", text="Paperdoll"}, ... }, function(key) end)
      bar:Select(key) / bar:Cycle(delta) / bar:GetSelected()

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §2.2
]]
local _, ns = ...
local Theme = ns.Theme
ns.Widgets = ns.Widgets or {}
local Widgets = ns.Widgets

function Widgets.CreateTabBar(parent, tabs, onSelect, opts)
    opts = opts or {}
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(Theme.sizes.tabs)
    bar.tabs = {}
    bar.order = {}
    local x = 0
    for i, t in ipairs(tabs) do
        local b = Theme.CreateButton(bar, t.text, opts.tabWidth or 120, Theme.sizes.tabs)
        b:SetPoint("LEFT", bar, "LEFT", x, 0)
        x = x + (opts.tabWidth or 120) + 4
        b.key = t.key
        b:SetScript("OnClick", function()
            bar:Select(t.key)
        end)
        bar.tabs[t.key] = b
        bar.order[i] = t.key
        if opts.context and ns.FocusManager then
            ns.FocusManager:Register(b, { context = opts.context, order = -100 + i })
        end
    end

    function bar:Select(key, silent)
        if not self.tabs[key] then
            key = self.order[1]
        end
        self.selected = key
        for k, b in pairs(self.tabs) do
            local active = k == key
            Theme.ApplyBackdrop(b, active and { 0.30, 0.24, 0.05, 0.95 } or { 0.15, 0.15, 0.18, 0.95 })
            b.label:SetTextColor(active and 1 or 0.85, active and 0.82 or 0.85, active and 0 or 0.85)
        end
        if not silent and onSelect then
            onSelect(key)
        end
    end

    function bar:GetSelected()
        return self.selected
    end

    function bar:Cycle(delta)
        local idx = 1
        for i, k in ipairs(self.order) do
            if k == self.selected then
                idx = i
            end
        end
        local n = ((idx - 1 + delta) % #self.order) + 1
        self:Select(self.order[n])
    end

    return bar
end
