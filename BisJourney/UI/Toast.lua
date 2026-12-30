--[[
    BiS Journey – UI/Toast.lua
    In-instance popups: instance summary on entry (bosses with relevant items), next boss after a kill or
    when approaching it, "nothing on your lists here" once per run. ≤ 6 icons for this character, ≤ 4 for
    alts (+ "n more"). Modes (popups.mode): TOAST (auto-hide after popups.duration unless pinned, hovered or
    focused), MODAL (larger, centre, stays), CHAT (item links in chat), OFF. Queued in combat and during an
    encounter, flushed on PLAYER_REGEN_ENABLED. Never steals gamepad input: the binding "Show loot of current
    instance" focuses it (LB/RB = boss stepper, D-pad = focus, A = details, B = close).

      Toast:ShowSummary(instanceKey)  Toast:ShowBoss(bossKey, reason)  Toast:FocusOrShowCurrent()  Toast:Hide()

    Spec: docs/claude/SPEC_UI_AND_INPUT.md §9
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets
local Compat = ns.Compat
local Util = ns.Util

local Toast = ns:NewModule("Toast")
ns.Toast = Toast

local CONTEXT = "TOAST"
local MAX_MINE, MAX_ALTS = 6, 4
local frame
local queue = {}
local inEncounter = false
Toast.queue = queue

local function settings()
    return ns.db.global.popups
end

-- ---------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------

local function savePosition(f)
    local point, _, relPoint, x, y = f:GetPoint(1)
    settings().point = { point, relPoint, x, y }
end

local function create()
    if frame then
        return frame
    end
    local f = Theme.CreatePanel(_G.UIParent, "BisJourneyToast")
    frame = f
    f:SetSize(440, 150)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(w) w:StartMoving() end)
    f:SetScript("OnDragStop", function(w)
        w:StopMovingOrSizing()
        savePosition(w)
    end)
    Theme.ApplyBackdrop(f, "PANEL")
    f.title = Theme.FontString(f, "GameFontNormal")
    f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -8)
    f.title:SetPoint("RIGHT", f, "RIGHT", -70, 0)

    f.close = Theme.CreateButton(f, "X", 26, 22)
    f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    f.close:SetScript("OnClick", function() Toast:Hide() end)
    f.pin = Theme.CreateButton(f, L["TOAST_PIN"], 34, 22)
    f.pin:SetPoint("RIGHT", f.close, "LEFT", -2, 0)
    f.pin:SetScript("OnClick", function() Toast:TogglePinned() end)

    f.mineLabel = Theme.FontString(f, "GameFontNormalSmall")
    f.mineLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -34)
    f.mineLabel:SetText(L["TOAST_FOR_YOU"])
    f.mine = {}
    for i = 1, MAX_MINE do
        local b = Widgets.CreateItemButton(f, { size = 30, context = CONTEXT })
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 70 + (i - 1) * 34, -28)
        f.mine[i] = b
    end
    f.mineMore = Theme.FontString(f, "GameFontDisableSmall")
    f.mineMore:SetPoint("TOPLEFT", f, "TOPLEFT", 70 + MAX_MINE * 34, -38)

    f.altLabel = Theme.FontString(f, "GameFontNormalSmall")
    f.altLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -72)
    f.altLabel:SetText(L["TOAST_ALTS"])
    f.alts = {}
    for i = 1, MAX_ALTS do
        local b = Widgets.CreateItemButton(f, { size = 26, context = CONTEXT })
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 70 + (i - 1) * 86, -66)
        b.who = Theme.FontString(b, "GameFontHighlightSmall")
        b.who:SetPoint("LEFT", b, "LEFT", 30, 0)
        b.who:SetWidth(54)
        f.alts[i] = b
    end
    f.altMore = Theme.FontString(f, "GameFontDisableSmall")
    f.altMore:SetPoint("TOPLEFT", f, "TOPLEFT", 70, -88)

    -- Manual summaries show boss counts directly, without requiring a mouse hover.
    f.summaryPanel = Widgets.CreateScrollPanel(f, 414, 100)
    f.summaryPanel:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -102)
    f.summaryText = Theme.FontString(f.summaryPanel.child, "GameFontHighlightSmall")
    f.summaryText:SetPoint("TOPLEFT", f.summaryPanel.child, "TOPLEFT", 0, 0)
    f.summaryText:SetPoint("TOPRIGHT", f.summaryPanel.child, "TOPRIGHT", 0, 0)
    f.summaryText:SetJustifyH("LEFT")
    f.summaryText:SetWordWrap(true)
    f.summaryPanel:Hide()
    f.hint = Theme.FontString(f, "GameFontHighlightSmall")
    f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, 6)
    f.hint:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 6)
    f.hint:SetWordWrap(true)
    f.hint:SetJustifyH("CENTER")
    f.hint:Hide()

    f.prev = Theme.CreateButton(f, L["TOAST_PREV"], 120, 24)
    f.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, 8)
    f.prev:SetScript("OnClick", function() Toast:Step(-1) end)
    f.details = Theme.CreateButton(f, L["TOAST_DETAILS"], 120, 24)
    f.details:SetPoint("BOTTOM", f, "BOTTOM", 0, 8)
    f.details:SetScript("OnClick", function() Toast:OpenDetails() end)
    f.next = Theme.CreateButton(f, L["TOAST_NEXT"], 120, 24)
    f.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 8)
    f.next:SetScript("OnClick", function() Toast:Step(1) end)
    for _, b in ipairs({ f.prev, f.details, f.next, f.pin, f.close }) do
        ns.FocusManager:Register(b, { context = CONTEXT })
    end

    -- hovering keeps the toast open and lists the per-boss summary
    f:SetScript("OnEnter", function(self)
        self.hovered = true
        local tip = _G.GameTooltip
        if tip and self.summaryLines and #self.summaryLines > 0 then
            tip:SetOwner(self, "ANCHOR_BOTTOM")
            tip:SetText(self.title:GetText() or "")
            for _, line in ipairs(self.summaryLines) do
                tip:AddLine(line, 1, 1, 1)
            end
            tip:Show()
        end
    end)
    f:SetScript("OnLeave", function(self)
        self.hovered = false
        if _G.GameTooltip and _G.GameTooltip:GetOwner() == self then
            _G.GameTooltip:Hide()
        end
    end)
    f:SetScript("OnUpdate", function(self, elapsed)
        if self.hideAt and not self.pinned and not self.hovered and not self.focused then
            self.hideAt = self.hideAt - elapsed
            if self.hideAt <= 0 then
                Toast:Hide()
            end
        end
    end)
    f:SetScript("OnHide", function()
        if f.focused then
            f.focused = false
            ns.FocusManager:PopContext(CONTEXT)
            if ns.Gamepad then
                ns.Gamepad:DetachWindow(f)
            end
        end
    end)
    f:Hide()
    return f
end

local function position(f, modal)
    f:ClearAllPoints()
    f.modal = modal
    local p = settings().point
    if modal then
        f:SetSize(520, 190)
        f:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 120)
    elseif p then
        f:SetSize(440, 150)
        f:SetPoint(p[1], _G.UIParent, p[2], p[3], p[4])
    else
        f:SetSize(440, 150)
        f:SetPoint("TOP", _G.UIParent, "TOP", 0, -140)
    end
    Theme.FitToScreen(f)
end

local function updateLayout(f)
    local summary = Toast.current and Toast.current.kind == "SUMMARY" and f.summaryLines
        and (Toast.current.reopen or f.focused)
    local showSummary = summary and #f.summaryLines > 0
    f.summaryPanel:SetShown(not not showSummary)
    if showSummary then
        f.summaryText:SetText(table.concat(f.summaryLines, "\n"))
        f.summaryPanel:SetContentHeight(math.max(#f.summaryLines * 16, f.summaryText:GetStringHeight() or 0))
        f.summaryPanel:ScrollTo(0)
    end
    local hints = f.focused and ns.Gamepad and ns.Gamepad:GetMode() ~= "OFF" and ns.db.global.controller.hints ~= false
    f.hint:SetShown(not not hints)
    if hints then
        local function glyph(button) return ns.Gamepad:GetGlyph(button) end
        f.hint:SetText(L["TOAST_CONTROLLER_HINTS"]:format(glyph("PADLSHOULDER"), glyph("PADRSHOULDER"),
            glyph("PAD1"), glyph("PAD2"), glyph("PAD3"), glyph("PAD4"), glyph("PADRSTICK")))
    end
    local bottom = hints and 44 or 8
    for _, b in ipairs({ f.prev, f.details, f.next }) do b:ClearAllPoints() end
    f.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, bottom)
    f.details:SetPoint("BOTTOM", f, "BOTTOM", 0, bottom)
    f.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, bottom)
    local base = Toast.current and Toast.current.kind == "NOTHING" and 60 or (f.modal and 190 or 150)
    f:SetHeight(base + (showSummary and 106 or 0) + (hints and 36 or 0))
    Theme.FitToScreen(f)
end


-- ---------------------------------------------------------------------------
-- Content
-- ---------------------------------------------------------------------------

local function setRows(rel)
    local f = frame
    for i, b in ipairs(f.mine) do
        local e = rel.mine[i]
        if e then
            local data = ns.DataAPI:GetItem(e.item)
            b:SetItem(e.item, { rank = e.need.rank, verified = data and data.verified, context = "TOAST" })
        else
            b:Clear()
        end
    end
    f.mineMore:SetText(#rel.mine > MAX_MINE and L["TOAST_MORE"]:format(#rel.mine - MAX_MINE) or "")
    f.mineLabel:SetShown(#rel.mine > 0)
    for i, b in ipairs(f.alts) do
        local e = rel.alts[i]
        if e then
            b:SetItem(e.item, { rank = e.need.rank, context = "TOAST" })
            b.who:SetText(ns.Format.CharName(e.need.charKey))
        else
            b:Clear()
        end
    end
    f.altMore:SetText(#rel.alts > MAX_ALTS and L["TOAST_MORE"]:format(#rel.alts - MAX_ALTS) or "")
    f.altLabel:SetShown(#rel.alts > 0)
end

local function clearRows()
    for _, b in ipairs(frame.mine) do
        b:Clear()
    end
    for _, b in ipairs(frame.alts) do
        b:Clear()
    end
    frame.mineMore:SetText("")
    frame.altMore:SetText("")
    frame.mineLabel:Hide()
    frame.altLabel:Hide()
end

local function chatOut(title, rel)
    ns:Print(title)
    local links = {}
    for i, e in ipairs(rel.mine) do
        if i > MAX_MINE then
            break
        end
        links[#links + 1] = ns.ItemCache:GetLink(e.item) or ("#" .. e.item)
    end
    if #links > 0 then
        ns:Print(L["TOAST_FOR_YOU"] .. " " .. table.concat(links, " "))
    end
    local alts = {}
    for i, e in ipairs(rel.alts) do
        if i > MAX_ALTS then
            break
        end
        alts[#alts + 1] = ns.Format.CharName(e.need.charKey) .. " " .. (ns.ItemCache:GetLink(e.item) or ("#" .. e.item))
    end
    if #alts > 0 then
        ns:Print(L["TOAST_ALTS"] .. " " .. table.concat(alts, ", "))
    end
end

local function blocked()
    return Compat.InCombat() or inEncounter
end

--- Do the current settings still allow this automatic request? (Checked again when a queued request is
--- delivered, so a setting changed in between wins.) Manual requests (reason "manual") are explicit.
function Toast:Allows(req)
    if req.reason == "manual" then
        return true
    end
    local s = settings()
    if (s.mode or "TOAST") == "OFF" then
        return false
    end
    if req.kind == "BOSS" then
        return s.beforeBoss ~= false
    elseif req.kind == "SUMMARY" then
        return s.onInstanceEnter ~= false
    elseif req.kind == "NOTHING" then
        return s.nothingHere ~= false
    end
    return true
end

--- Show or queue a popup request { kind = "SUMMARY"|"BOSS"|"NOTHING", instanceKey, bossKey, reason }.
function Toast:Request(req)
    if not self:Allows(req) then
        return false
    end
    if blocked() then
        -- keep only the newest request of each kind
        for i = #queue, 1, -1 do
            if queue[i].kind == req.kind then
                -- An automatic event must not replace a deliberate request.
                if queue[i].reason == "manual" and req.reason ~= "manual" then
                    return false
                end
                table.remove(queue, i)
            end
        end
        queue[#queue + 1] = req
        return false
    end
    return self:Present(req)
end

function Toast:Present(req)
    local mode = settings().mode or "TOAST"
    -- Explicit minimap requests always show a window, even with automatic popups off.
    if req.reason == "manual" and (mode == "OFF" or mode == "CHAT") then
        mode = "TOAST"
    end
    local instKey = req.instanceKey or (ns.InstanceTracker:GetCurrent() or {}).instanceKey
    if not instKey then
        return false
    end
    local instName = ns.Format.InstanceName(instKey)
    local title, rel
    local summary = req.kind == "SUMMARY" and ns.InstanceTracker:GetSummary(instKey)
    if summary and #summary == 0 then
        if not req.reopen then
            return false
        end
        req.kind = "NOTHING"
    end
    if req.kind == "SUMMARY" then
        local _, nextKey = ns.InstanceTracker:GetNextBoss()
        title = nextKey and L["TOAST_TITLE_NEXT"]:format(instName, ns.Format.BossName(instKey, nextKey)) or instName
        rel = ns.InstanceTracker:GetRelevant(instKey)
        req.lines = {}
        for _, s in ipairs(summary) do
            local name = s.trash and L["TRASH"] or Util.Loc(s.boss.name)
            req.lines[#req.lines + 1] = L["TOAST_SUMMARY_LINE"]:format(name, #s.mine, #s.alts)
        end
        req.bossKey = nextKey
    elseif req.kind == "BOSS" then
        title = L["TOAST_TITLE_NEXT"]:format(instName, ns.Format.BossName(instKey, req.bossKey))
        rel = ns.InstanceTracker:GetRelevant(instKey, req.bossKey)
    else
        title = L["TOAST_NOTHING"]:format(instName)
        rel = { mine = {}, alts = {}, items = {} }
    end
    self.current = req
    if mode == "CHAT" then
        chatOut(title, rel)
        return true
    end
    local f = create()
    position(f, mode == "MODAL")
    f.title:SetText(title)
    if req.kind == "NOTHING" then
        clearRows()
        f:SetHeight(60)
        f.prev:Hide()
        f.next:Hide()
        f.details:Hide()
    else
        f.prev:Show()
        f.next:Show()
        f.details:Show()
        setRows(rel)
    end
    f.summaryLines = req.lines
    f.pinned = req.reopen == true or (req.reason == "manual" and f:IsShown() and f.pinned == true)
    f.pin:SetLabel(f.pinned and L["TOAST_UNPIN"] or L["TOAST_PIN"])
    local duration = settings().duration or 12
    if req.kind == "NOTHING" then
        duration = math.min(duration > 0 and duration or 6, 6)
    end
    f.hideAt = (mode ~= "MODAL" and duration > 0) and duration or nil
    f:Show()
    updateLayout(f)
    if f.focused and ns.FocusManager:GetContext() == CONTEXT then ns.FocusManager:RefreshVisual() end
    if req.focus then
        self:FocusCurrent()
    end
    if req.reason ~= "manual" and settings().sound ~= false and rel.mine[1] and rel.mine[1].need.rank == "BIS" then
        Theme.PlaySound("RAID_WARNING")
    end
    return true
end

function Toast:Flush()
    if blocked() or #queue == 0 then
        return
    end
    local pending = {}
    for i, r in ipairs(queue) do
        pending[i] = r
    end
    for i = #queue, 1, -1 do
        queue[i] = nil
    end
    -- A deliberate minimap request takes priority over automatic popups queued in combat.
    for i = #pending, 1, -1 do
        if pending[i].reason == "manual" and self:Present(pending[i]) then
            return
        end
    end
    -- the newest boss popup wins over an older summary; requests the settings no longer allow are dropped
    for i = #pending, 1, -1 do
        if self:Allows(pending[i]) then
            self:Present(pending[i])
            return
        end
    end
end

--- Reopen the current instance summary manually (pinned, and combat-safe).
--- Returns true inside a known instance, even when the request is queued.
function Toast:ReopenSummary(focus)
    local cur = ns.InstanceTracker and ns.InstanceTracker:GetCurrent()
    if not cur then
        return false
    end
    self:Request({ kind = "SUMMARY", instanceKey = cur.instanceKey, reason = "manual", reopen = true, focus = focus })
    return true
end

function Toast:ShowSummary(instanceKey)
    return self:Request({ kind = "SUMMARY", instanceKey = instanceKey })
end

function Toast:ShowBoss(bossKey, reason)
    return self:Request({ kind = "BOSS", bossKey = bossKey, reason = reason })
end

function Toast:Hide()
    if frame and frame:IsShown() then
        frame:Hide()
    end
end

function Toast:IsShown()
    return frame ~= nil and frame:IsShown()
end

function Toast:TogglePinned()
    if not frame then
        return
    end
    frame.pinned = not frame.pinned
    frame.pin:SetLabel(frame.pinned and L["TOAST_UNPIN"] or L["TOAST_PIN"])
end

--- Boss stepper; BJ_NEXT_BOSS(manual) re-renders the toast via the message handler.
function Toast:Step(delta)
    if blocked() then return nil end
    return ns.InstanceTracker:Step(delta)
end

function Toast:OpenDetails()
    self:Hide()
    local loot = ns.UI:GetView("LOOT")
    ns.UI:Show("LOOT")
    if loot and loot.ShowCurrentInstance then
        loot:ShowCurrentInstance()
    end
end

--- Key binding "Show loot of current instance": focus the toast (show it first if needed).
--- Returns false when not inside a known instance (caller falls back to the loot browser).
function Toast:FocusOrShowCurrent()
    local cur = ns.InstanceTracker and ns.InstanceTracker:GetCurrent()
    if not cur then
        return false
    end
    return self:ReopenSummary(true)
end

--- Focus an already presented toast, never while combat or an encounter is active.
function Toast:FocusCurrent()
    if blocked() or not self:IsShown() then return false end
    local f = frame
    if f.focused and ns.FocusManager:GetContext() == CONTEXT then
        updateLayout(f)
        return true
    end
    f.focused = true
    updateLayout(f)
    ns.FocusManager:PushContext(CONTEXT, {
        onBack = function() Toast:Hide() end,
        defaultFocus = function()
            for _, row in ipairs({ f.mine, f.alts }) do
                for _, item in ipairs(row) do if item:IsShown() then return item end end
            end
            return f.details:IsShown() and f.details or f.close
        end,
        scrollList = function() return f.summaryPanel:IsShown() and f.summaryPanel or nil end,
        buttons = {
            PADLSHOULDER = function() Toast:Step(-1) end,
            PADRSHOULDER = function() Toast:Step(1) end,
            PAD3 = function() Toast:TogglePinned() end,
            PAD4 = function() Toast:ReopenSummary(true) end,
            PAD1 = function()
                local focused = ns.FocusManager:GetFocus()
                if ns.FocusManager:IsFocusable(focused) and focused.itemId then
                    Toast:Hide()
                    focused:OpenDetail()
                elseif ns.FocusManager:IsFocusable(focused) then
                    ns.FocusManager:Activate("primary")
                else
                    ns.FocusManager:FocusDefault()
                end
            end,
        },
    })
    if ns.Gamepad then
        ns.Gamepad:AttachWindow(f)
    end
    return true
end

function Toast:OnEnable()
    ns:On("BJ_INSTANCE_ENTERED", self, function(_, _, instanceKey, isNew)
        if not settings().onInstanceEnter or not isNew then
            return
        end
        local shown = Toast:ShowSummary(instanceKey)
        local queued = #queue > 0
        if not shown and not queued and settings().nothingHere then
            local r = ns.char.instanceRun
            if r and not r.nothingShown then
                r.nothingShown = true
                Toast:Request({ kind = "NOTHING", instanceKey = instanceKey })
            end
        end
    end)
    ns:On("BJ_NEXT_BOSS", self, function(_, _, bossKey, reason)
        -- "Show the next boss and its loot" covers both the approach (subzone) and the after-kill popup
        if reason ~= "manual" and not settings().beforeBoss then
            return
        end
        Toast:ShowBoss(bossKey, reason)
    end)
    ns:On("BJ_ENCOUNTER_STARTED", self, function()
        inEncounter = true
        if frame and frame:IsShown() and not frame.pinned then
            Toast:Hide()
        end
    end)
    ns:On("BJ_BOSS_KILLED", self, function()
        inEncounter = false
    end)
    ns:On("BJ_INSTANCE_LEFT", self, function()
        inEncounter = false
        for i = #queue, 1, -1 do
            queue[i] = nil
        end
        Toast:Hide()
    end)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", self, function()
        inEncounter = false
        Compat.After(1, function() Toast:Flush() end)
    end)
    ns:RegisterEvent("ENCOUNTER_END", self, function()
        inEncounter = false
        Compat.After(1, function() Toast:Flush() end)
    end)
end
