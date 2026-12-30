--[[
    BiS Journey – UI/ExportDialog.lua
    Export / import dialog (Settings → Data). Plain frames, no templates.

      ns.ExportUI:ShowExport(kind?)   kind = CUSTOMLISTS (default) | SELECTION | PROFILE
      ns.ExportUI:ShowImport()        paste → Check (preview) → Import → confirm → apply

    Controller: every button is in the EXPORT focus context; A on the text field focuses it for the
    keyboard (copy/paste needs a keyboard, the hint says so). B closes.
    Logic: Logic/ExportImport.lua
]]
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local Widgets = ns.Widgets

local ExportUI = ns:NewModule("ExportUI")
ns.ExportUI = ExportUI

local CONTEXT = "EXPORT"
local KINDS = { "CUSTOMLISTS", "SELECTION", "PROFILE" }
local frame
local state = { mode = nil, kind = "CUSTOMLISTS", preview = nil }
ExportUI.state = state

local function create()
    frame = Theme.CreatePanel(_G.UIParent, "BisJourneyExport")
    frame:SetSize(540, 428)
    frame:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 40)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    Theme.ApplyBackdrop(frame, "WINDOW")
    tinsert(_G.UISpecialFrames, "BisJourneyExport")

    frame.title = Theme.CreateHeader(frame, "")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)

    -- kind buttons (export only)
    frame.kinds = {}
    for i, kind in ipairs(KINDS) do
        local b = Theme.CreateButton(frame, L["EXPORT_KIND_" .. kind], 165, 26)
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", 14 + (i - 1) * 172, -42)
        b:SetScript("OnClick", function()
            ExportUI:ShowExport(kind)
        end)
        ns.FocusManager:Register(b, { context = CONTEXT })
        frame.kinds[i] = b
    end

    frame.info = Theme.FontString(frame, "GameFontHighlightSmall")
    frame.info:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -76)
    frame.info:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
    frame.info:SetJustifyH("LEFT")
    frame.info:SetWordWrap(true)

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -100)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 178)
    scroll:EnableMouseWheel(true)
    frame.scroll = scroll

    local box = CreateFrame("EditBox", "BisJourneyExportBox", scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject("ChatFontNormal")
    box:SetWidth(500)
    box:SetMaxLetters(ns.Serializer.MAX_INPUT)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput and state.mode == "IMPORT" then
            state.preview = nil
            ExportUI:UpdateButtons()
        elseif userInput and state.mode == "EXPORT" then
            self:SetText(state.text or "") -- read-only
            self:HighlightText()
        end
    end)
    scroll:SetScrollChild(box)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, (box:GetHeight() or 0) - (self:GetHeight() or 0))
        self:SetVerticalScroll(math.max(0, math.min(max, (self:GetVerticalScroll() or 0) - delta * 20)))
    end)
    scroll:SetScript("OnMouseDown", function() box:SetFocus() end)
    frame.box = box
    ns.FocusManager:Register(box, { context = CONTEXT, onActivate = function()
        box:SetFocus()
        box:HighlightText()
    end })

    frame.preview = Theme.FontString(frame, "GameFontHighlightSmall")
    frame.preview:SetPoint("TOPLEFT", scroll, "BOTTOMLEFT", 0, -8)
    frame.preview:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
    frame.preview:SetHeight(96)
    frame.preview:SetJustifyH("LEFT")
    frame.preview:SetJustifyV("TOP")
    frame.preview:SetWordWrap(true)

    local function button(text, x, onClick)
        local b = Theme.CreateButton(frame, text, 160, 28)
        b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, 40)
        b:SetScript("OnClick", onClick)
        ns.FocusManager:Register(b, { context = CONTEXT })
        return b
    end
    frame.selectAll = button(L["BTN_SELECT_ALL"], 14, function()
        frame.box:SetFocus()
        frame.box:HighlightText()
    end)
    frame.check = button(L["BTN_CHECK_IMPORT"], 14, function() ExportUI:Check() end)
    frame.apply = button(L["BTN_DO_IMPORT"], 190, function() ExportUI:ConfirmApply() end)
    frame.close = button(L["BTN_CLOSE"], 366, function() ExportUI:Hide() end)

    frame.hint, frame.refreshHints = ns.Widgets.CreateDialogHints(frame, {
        { button = "PAD1", label = L["HINT_SELECT"] }, { button = "PAD2", label = L["BTN_CLOSE"] },
    })
    frame:SetScript("OnHide", function()
        frame.box:ClearFocus()
        ns.FocusManager:PopContext(CONTEXT)
        state.mode = nil
        if ns.Gamepad then
            ns.Gamepad:DetachWindow(frame)
        end
    end)
    frame:Hide()
end

local function open(mode)
    if not frame then
        create()
    end
    state.mode = mode
    state.preview = nil
    Theme.FitToScreen(frame)
    frame:Show()
    frame.refreshHints()
    ns.FocusManager:PushContext(CONTEXT, {
        onBack = function() ExportUI:Hide() end,
        defaultFocus = function() return mode == "EXPORT" and frame.selectAll or frame.box end,
    })
    if ns.Gamepad then
        ns.Gamepad:AttachWindow(frame)
    end
end

function ExportUI:UpdateButtons()
    if not frame then
        return
    end
    local export = state.mode == "EXPORT"
    for i, b in ipairs(frame.kinds) do
        b:SetShown(export)
        b:SetEnabledState(not export or KINDS[i] ~= state.kind)
    end
    frame.selectAll:SetShown(export)
    frame.check:SetShown(not export)
    frame.apply:SetShown(not export)
    frame.apply:SetEnabledState(not export and state.preview ~= nil and state.preview.applicable == true)
end

function ExportUI:ShowExport(kind)
    kind = kind or state.kind or "CUSTOMLISTS"
    state.kind = kind
    if not frame or state.mode ~= "EXPORT" then
        open("EXPORT")
    end
    local text, err = ns.ExportImport:Export(kind)
    state.text = text or ""
    frame.title:SetText(L["EXPORT_TITLE"])
    frame.info:SetText(text and L["EXPORT_INFO"] or (L["EXPORT_FAILED"] .. " (" .. tostring(err) .. ")"))
    frame.box:SetText(state.text)
    frame.preview:SetText(L["EXPORT_KIND_DESC_" .. kind])
    frame.box:SetFocus()
    frame.box:HighlightText()
    self:UpdateButtons()
end

function ExportUI:ShowImport()
    open("IMPORT")
    state.text = nil
    frame.title:SetText(L["IMPORT_TITLE"])
    frame.info:SetText(L["IMPORT_INFO"])
    frame.box:SetText("")
    frame.preview:SetText("")
    frame.box:SetFocus()
    self:UpdateButtons()
end

--- Preview lines for the dialog (pure, used by specs).
function ExportUI.PreviewText(p)
    local lines = { L["IMPORT_PREVIEW_KIND"]:format(L["EXPORT_KIND_" .. p.kind]) }
    local c = p.counts
    if c.builds > 0 then
        lines[#lines + 1] = L["IMPORT_PREVIEW_LISTS"]:format(c.builds, c.slots, c.entries)
    end
    if c.selection > 0 then
        lines[#lines + 1] = L["IMPORT_PREVIEW_SELECTION"]:format(c.selection)
    end
    if c.pins > 0 then
        lines[#lines + 1] = L["IMPORT_PREVIEW_PINS"]:format(c.pins)
    end
    if p.dataMismatch then
        lines[#lines + 1] = Theme.Color(L["IMPORT_PREVIEW_DATA"]:format(p.data or "?"), "WARN")
    end
    if #p.skipped > 0 then
        local shown = {}
        for i = 1, math.min(#p.skipped, 4) do
            shown[i] = p.skipped[i]
        end
        lines[#lines + 1] = Theme.Color(L["IMPORT_PREVIEW_SKIPPED"]:format(#p.skipped, table.concat(shown, ", ")), "WARN")
    end
    if c.builds == 0 and c.selection == 0 and c.pins == 0 then
        lines[#lines + 1] = L["IMPORT_PREVIEW_NOTHING"]
    end
    return table.concat(lines, "\n")
end

function ExportUI:Check()
    if not frame then
        return
    end
    local preview, err = ns.ExportImport:Preview(frame.box:GetText() or "")
    state.preview = preview
    if not preview then
        frame.preview:SetText(Theme.Color(L["IMPORT_ERR_" .. tostring(err)], "WARN"))
    else
        local c = preview.counts
        preview.applicable = c.builds > 0 or c.selection > 0 or c.pins > 0
        frame.preview:SetText(ExportUI.PreviewText(preview))
    end
    self:UpdateButtons()
    if preview and preview.applicable then
        ns.FocusManager:SetFocus(frame.apply)
    end
end

function ExportUI:ConfirmApply()
    local preview = state.preview
    if not preview or not preview.applicable then
        return
    end
    Widgets.Confirm(L["CONFIRM_IMPORT"], function()
        ns.ExportImport:Apply(preview)
        ns:Print(L["IMPORT_DONE"])
        ExportUI:Hide()
    end, L["BTN_DO_IMPORT"])
end

function ExportUI:Hide()
    if frame and frame:IsShown() then
        frame:Hide()
    end
end

function ExportUI:IsShown()
    return frame ~= nil and frame:IsShown() and true or false
end

function ExportUI:GetFrame()
    return frame
end
