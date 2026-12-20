--[[
    WoW API mock for headless tests (Lua 5.1 compatible).
    Keep behaviour close to the real client (see docs/claude/SPEC_LOGIC.md §16). Extend here instead of
    defining ad-hoc globals in specs.

    Usage:
      dofile("tests/mocks/wow_api.lua")
      WoWMock.FireEvent("PLAYER_LOGIN")
      WoWMock.RunTimers()                 -- run C_Timer callbacks that are due (advance with WoWMock.Advance)
      WoWMock.state.*                     -- player/inventory/bags/quests/... used by the API functions

    Frames: a generic widget object. Known methods are implemented; any unknown method is a no-op
    returning nil (so UI code can be smoke-tested without re-implementing the whole widget API).
]]
-- Legacy / optional globals some tests install: always start without them.
for _, name in ipairs({
    "GetItemInfoInstant", "GetItemInfo", "GetItemIcon", "GetItemCount", "GetContainerItemID", "GetContainerNumSlots",
    "GetFactionInfoByID", "GetCurrencyInfo", "IsQuestFlaggedCompleted", "GetQuestsCompleted", "InterfaceOptions_AddCategory",
    "IsAddOnLoaded", "GetSpecialization", "GetSpecializationInfo", "GetNumSkillLines", "GetSkillLineInfo",
    "INVSLOT_HEAD", "TomTom", "ConsolePort", "LibStub", "BisJourneyDB", "BisJourney", "C_SpecializationInfo",
    "C_Bank", "canaccesstable",
}) do
    _G[name] = nil
end

-- unknownEvents: events this mocked client rejects (LEARNED_SPELL_IN_TAB is absent from Forever 1.60).
WoWMock = { frames = {}, printed = {}, locale = "enUS", errors = {}, timers = {}, now = 1000,
            unknownEvents = { LEARNED_SPELL_IN_TAB = true } }

local function defaultState()
    return {
        name = "Mockshaman",
        class = "SHAMAN",
        className = "Shaman",
        classId = 7,
        faction = "Alliance",
        level = 60,
        money = 1234567,
        inCombat = false,
        equipped = {}, -- [slotId] = itemId
        bags = {}, -- [bagId] = { [slot] = itemId }
        bagSize = 16,
        stacks = {}, -- [bagId] = { [slot] = stackCount } (default 1)
        itemCounts = {}, -- [itemId] = { bags = n, bank = n }
        itemInfo = {}, -- [itemId] = { name, quality, equipLoc, icon, ilvl } (cached on the "client")
        invalidItems = {}, -- [itemId] = true → DoesItemExistByID false / load fails
        questsDone = {}, -- [questId] = true
        questsActive = {},
        talents = { 0, 0, 51 },
        talentGroup = 1,
        professions = {}, -- list of { skillLine, rank, name }
        factions = {}, -- [factionId] = { reaction, current, min, max, name }
        currencies = {}, -- [currencyId] = quantity
        instance = nil, -- { name, type, difficulty, maxPlayers, instanceId }
        subzone = "",
        zone = "Elwynn Forest",
        mapId = 37,
        savedInstances = {},
        secondsUntilReset = 3 * 86400,
        gamepadEnabled = false,
        gamepadDevice = nil,
        loot = {}, -- list of item links
        secretValues = false, -- if true UnitGUID/UnitName return secret objects
    }
end
WoWMock.state = defaultState()

function WoWMock.Reset()
    WoWMock.state = defaultState()
    WoWMock.printed = {}
    WoWMock.errors = {}
    WoWMock.timers = {}
end

-- Secret values ------------------------------------------------------------------
local SecretMeta = {
    __tostring = function() error("attempt to use a secret value") end,
    __concat = function() error("attempt to concatenate a secret value") end,
    __eq = function() error("attempt to compare a secret value") end,
    __lt = function() error("attempt to compare a secret value") end,
    __le = function() error("attempt to compare a secret value") end,
    __index = function() error("attempt to index a secret value") end,
}
function WoWMock.Secret()
    return setmetatable({}, SecretMeta)
end
function issecretvalue(v)
    return type(v) == "table" and getmetatable(v) == SecretMeta
end

-- Frames ---------------------------------------------------------------------
local FrameMethods = {}
local FrameMeta = {
    __index = function(_, key)
        local m = FrameMethods[key]
        if m then
            return m
        end
        -- Unknown widget API methods (capitalised) are no-ops; data fields stay nil.
        if type(key) == "string" and key:match("^%u") then
            return function() return nil end
        end
        return nil
    end,
}

local function newObject(objType, name, parent)
    local o = setmetatable({
        type = objType, name = name, parent = parent, events = {}, scripts = {}, hooks = {}, shown = true,
        width = 0, height = 0, points = {}, text = nil, children = {}, alpha = 1, enabled = true,
        x = 0, y = 0, scale = 1, regions = {},
    }, FrameMeta)
    if parent and parent.children then
        table.insert(parent.children, o)
    end
    if name then
        _G[name] = o
    end
    return o
end

-- Like the client, registering an event the client does not know raises an error.
function FrameMethods:RegisterEvent(event)
    if WoWMock.unknownEvents[event] then
        error("Attempt to register unknown event \"" .. tostring(event) .. "\"")
    end
    self.events[event] = true
end
function FrameMethods:UnregisterEvent(event) self.events[event] = nil end
function FrameMethods:UnregisterAllEvents() self.events = {} end
function FrameMethods:IsEventRegistered(event) return self.events[event] == true end
function FrameMethods:SetScript(name, fn) self.scripts[name] = fn end
function FrameMethods:GetScript(name) return self.scripts[name] end
function FrameMethods:HasScript() return true end
function FrameMethods:HookScript(name, fn)
    self.hooks[name] = self.hooks[name] or {}
    table.insert(self.hooks[name], fn)
end
function FrameMethods:RunScript(name, ...)
    if self.scripts[name] then self.scripts[name](self, ...) end
    for _, fn in ipairs(self.hooks[name] or {}) do fn(self, ...) end
end
function FrameMethods:Show()
    local was = self:IsVisible()
    self.shown = true
    if not was and self:IsVisible() then self:RunScript("OnShow") end
end
function FrameMethods:Hide()
    local was = self:IsVisible()
    self.shown = false
    if was then self:RunScript("OnHide") end
end
function FrameMethods:SetShown(v) if v then self:Show() else self:Hide() end end
function FrameMethods:IsShown() return self.shown end
function FrameMethods:IsVisible()
    if not self.shown then return false end
    if self.parent and self.parent.IsVisible then return self.parent:IsVisible() end
    return true
end
function FrameMethods:GetName() return self.name end
function FrameMethods:GetParent() return self.parent end
function FrameMethods:SetParent(p) self.parent = p end
function FrameMethods:GetObjectType() return self.type end
function FrameMethods:IsObjectType(t) return self.type == t end
function FrameMethods:SetSize(w, h) self.width, self.height = w, h end
function FrameMethods:SetWidth(w) self.width = w end
function FrameMethods:SetHeight(h) self.height = h end
function FrameMethods:GetWidth() return self.width end
function FrameMethods:GetHeight() return self.height end
function FrameMethods:GetSize() return self.width, self.height end
function FrameMethods:SetPoint(point, rel, relPoint, x, y)
    if type(rel) == "number" then x, y, rel = rel, relPoint, nil end
    table.insert(self.points, { point, rel, relPoint, x or 0, y or 0 })
    self.x, self.y = x or 0, y or 0
end
function FrameMethods:ClearAllPoints() self.points = {} end
function FrameMethods:GetPoint(i) local p = self.points[i or 1]; if p then return unpack(p) end end
function FrameMethods:GetNumPoints() return #self.points end
function FrameMethods:SetAllPoints() end
function FrameMethods:GetCenter() return self.x + self.width / 2, self.y + self.height / 2 end
function FrameMethods:GetLeft() return self.x end
function FrameMethods:GetRight() return self.x + self.width end
function FrameMethods:GetTop() return self.y + self.height end
function FrameMethods:GetBottom() return self.y end
function FrameMethods:GetRect() return self.x, self.y, self.width, self.height end
function FrameMethods:GetEffectiveScale() return self.scale end
function FrameMethods:SetScale(s) self.scale = s end
function FrameMethods:GetScale() return self.scale end
function FrameMethods:SetAlpha(a) self.alpha = a end
function FrameMethods:GetAlpha() return self.alpha end
function FrameMethods:SetText(t) self.text = t end
function FrameMethods:GetText() return self.text end
function FrameMethods:SetFormattedText(fmt, ...) self.text = fmt:format(...) end
function FrameMethods:GetStringWidth() return #(tostring(self.text or "")) * 6 end
function FrameMethods:GetStringHeight() return 12 end
function FrameMethods:SetValue(v) self.value = v end
function FrameMethods:GetValue() return self.value or 0 end
function FrameMethods:SetMinMaxValues(a, b) self.min, self.max = a, b end
function FrameMethods:GetMinMaxValues() return self.min or 0, self.max or 1 end
function FrameMethods:SetChecked(v) self.checked = v and true or false end
function FrameMethods:GetChecked() return self.checked end
function FrameMethods:Enable() self.enabled = true end
function FrameMethods:Disable() self.enabled = false end
function FrameMethods:SetEnabled(v) self.enabled = v and true or false end
function FrameMethods:IsEnabled() return self.enabled end
function FrameMethods:SetTexture(t) self.texture = t end
function FrameMethods:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
function FrameMethods:SetBackdrop(b) self.backdrop = b end
function FrameMethods:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function FrameMethods:GetTexture() return self.texture end
function FrameMethods:SetAtlas(a) self.atlas = a; return true end
function FrameMethods:SetFrameStrata(s) self.strata = s end
function FrameMethods:GetFrameStrata() return self.strata or "MEDIUM" end
function FrameMethods:SetFrameLevel(l) self.level = l end
function FrameMethods:GetFrameLevel() return self.level or 1 end
function FrameMethods:GetChildren() return unpack(self.children) end
function FrameMethods:GetNumChildren() return #self.children end
function FrameMethods:IsForbidden() return false end
function FrameMethods:IsMouseOver() return false end
function FrameMethods:GetID() return self.id or 0 end
function FrameMethods:SetID(id) self.id = id end
function FrameMethods:CreateTexture(name) local t = newObject("Texture", name, self); table.insert(self.regions, t); return t end
function FrameMethods:CreateFontString(name) local t = newObject("FontString", name, self); table.insert(self.regions, t); return t end
function FrameMethods:CreateLine(name) return newObject("Line", name, self) end
function FrameMethods:CreateAnimationGroup()
    local g = newObject("AnimationGroup", nil, nil)
    g.CreateAnimation = function() return newObject("Animation", nil, nil) end
    g.Play = function(s) s.playing = true end
    g.Stop = function(s) s.playing = false end
    g.IsPlaying = function(s) return s.playing end
    return g
end
function FrameMethods:Click(button) self:RunScript("OnClick", button or "LeftButton", true) end
function FrameMethods:GetFontString()
    if not self.fontString then self.fontString = newObject("FontString", nil, self) end
    return self.fontString
end
function FrameMethods:SetFontString(fs) self.fontString = fs end
function FrameMethods:SetNormalTexture(t) self.normalTexture = t end
function FrameMethods:GetNormalTexture() self.normalTextureObj = self.normalTextureObj or newObject("Texture", nil, self); return self.normalTextureObj end
function FrameMethods:GetHighlightTexture() self.hlTextureObj = self.hlTextureObj or newObject("Texture", nil, self); return self.hlTextureObj end
function FrameMethods:GetPushedTexture() self.pTextureObj = self.pTextureObj or newObject("Texture", nil, self); return self.pTextureObj end
function FrameMethods:GetCheckedTexture() self.cTextureObj = self.cTextureObj or newObject("Texture", nil, self); return self.cTextureObj end
function FrameMethods:GetVerticalScroll() return self.vscroll or 0 end
function FrameMethods:SetVerticalScroll(v) self.vscroll = v end
function FrameMethods:GetVerticalScrollRange() return self.vrange or 0 end
function FrameMethods:SetScrollChild(c) self.scrollChild = c end
function FrameMethods:GetScrollChild() return self.scrollChild end
function FrameMethods:SetOwner(owner) self.owner = owner; self.lines = {} end
function FrameMethods:GetOwner() return self.owner end
function FrameMethods:AddLine(text) self.lines = self.lines or {}; table.insert(self.lines, text) end
function FrameMethods:AddDoubleLine(a, b) self.lines = self.lines or {}; table.insert(self.lines, tostring(a) .. " " .. tostring(b)) end
function FrameMethods:SetItemByID(id) self.itemId = id; self.lines = {} end
function FrameMethods:GetItem() if self.itemId then return "item", "|Hitem:" .. self.itemId .. "|h" end end
function FrameMethods:NumLines() return #(self.lines or {}) end
function FrameMethods:ClearLines() self.lines = {} end
function FrameMethods:SetMultiLine(v) self.multiLine = v end
function FrameMethods:HighlightText() end
function FrameMethods:SetFocus() self.focused = true end
function FrameMethods:ClearFocus() self.focused = false end
function FrameMethods:HasFocus() return self.focused end
function FrameMethods:SetModel() end
function FrameMethods:EnableGamePadButton(v) self.gamepadButton = v end
function FrameMethods:EnableGamePadStick(v) self.gamepadStick = v end
function FrameMethods:EnableKeyboard(v) self.keyboard = v end
function FrameMethods:SetPropagateKeyboardInput(v) self.propagate = v end

function CreateFrame(frameType, name, parent, template)
    local frame = newObject(frameType, name, parent)
    frame.template = template
    if frameType == "ScrollFrame" then frame.vscroll = 0 end
    table.insert(WoWMock.frames, frame)
    return frame
end

function WoWMock.FireEvent(event, ...)
    local list = {}
    for _, frame in ipairs(WoWMock.frames) do list[#list + 1] = frame end
    for _, frame in ipairs(list) do
        if frame.events[event] and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame, event, ...)
        end
    end
end

UIParent = CreateFrame("Frame", "UIParent")
UIParent.width, UIParent.height = 1920, 1080
WorldFrame = CreateFrame("Frame", "WorldFrame")
Minimap = CreateFrame("Minimap", "Minimap")
Minimap.width, Minimap.height = 140, 140
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip", UIParent)
UISpecialFrames = {}

-- Timers -----------------------------------------------------------------------
C_Timer = {}
function C_Timer.After(seconds, fn)
    table.insert(WoWMock.timers, { at = WoWMock.now + (seconds or 0), fn = fn })
end
function C_Timer.NewTicker(seconds, fn, iterations)
    local ticker = { cancelled = false }
    function ticker:Cancel() self.cancelled = true end
    function ticker:IsCancelled() return self.cancelled end
    local count = 0
    local function tick()
        if ticker.cancelled then return end
        count = count + 1
        fn(ticker)
        if not iterations or count < iterations then C_Timer.After(seconds, tick) end
    end
    C_Timer.After(seconds, tick)
    return ticker
end
C_Timer.NewTimer = function(seconds, fn) return C_Timer.NewTicker(seconds, fn, 1) end

--- Run timers that are due (repeatedly, so timers scheduled by timers with delay 0 run too).
function WoWMock.RunTimers(maxRounds)
    for _ = 1, maxRounds or 50 do
        local due, rest = {}, {}
        for _, t in ipairs(WoWMock.timers) do
            if t.at <= WoWMock.now then due[#due + 1] = t else rest[#rest + 1] = t end
        end
        WoWMock.timers = rest
        if #due == 0 then return end
        for _, t in ipairs(due) do t.fn() end
    end
end
function WoWMock.Advance(seconds)
    WoWMock.now = WoWMock.now + seconds
    WoWMock.RunTimers()
end
function GetTime() return WoWMock.now end

-- Globals ----------------------------------------------------------------------
SlashCmdList = {}
time = os.time
date = os.date
strsplit = function(sep, s)
    local out = {}
    for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = part end
    return unpack(out)
end
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
tinsert = table.insert
tremove = table.remove
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
format = string.format
bit = bit or {
    band = function(a, b) local r, m = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + m end; a, b, m = math.floor(a / 2), math.floor(b / 2), m * 2 end; return r end,
}

function print(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    local line = table.concat(parts, " ")
    table.insert(WoWMock.printed, line)
    if WoWMock.echo then io.write(line, "\n") end
end

function geterrorhandler()
    return function(err)
        table.insert(WoWMock.errors, tostring(err))
        if not WoWMock.quietErrors then io.stderr:write("LUA ERROR: ", tostring(err), "\n") end
    end
end
function hooksecurefunc(a, b, c)
    local tbl, name, fn = a, b, c
    if type(a) == "string" then tbl, name, fn = _G, a, b end
    local orig = tbl[name]
    tbl[name] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end
end

local S = function() return WoWMock.state end

function GetLocale() return WoWMock.locale end
function GetBuildInfo() return "1.60.1", "71139", "Nov 1 2026", 16001 end
function GetRealmName() return "Mock Realm" end
function GetNormalizedRealmName() return "MockRealm" end
function UnitName(unit)
    if unit ~= "player" and S().secretValues then return WoWMock.Secret() end
    return S().name
end
function UnitGUID(unit)
    if S().secretValues then return WoWMock.Secret() end
    if unit == "player" then return "Player-1-00000001" end
    return nil
end
function UnitClass() return S().className, S().class, S().classId end
function UnitFactionGroup() return S().faction, S().faction end
function UnitLevel() return S().level end
function UnitExists(unit) return unit == "player" end
function InCombatLockdown() return S().inCombat end
function GetMoney() return S().money end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
function GetCursorPosition() return 0, 0 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function PlaySound() end
SOUNDKIT = { IG_MAINMENU_OPEN = 850, IG_MAINMENU_CLOSE = 851, RAID_WARNING = 8959, IG_CHARACTER_INFO_TAB = 841 }
function GetServerTime() return 1800000000 + WoWMock.now end
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, colorStr = "ffffffff" } end })
ITEM_QUALITY_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, hex = "|cffffffff" } end })
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 7
BANK_CONTAINER = -1
StaticPopupDialogs = {}
function StaticPopup_Show() end
function StaticPopup_Hide() end
function ChatEdit_InsertLink() return true end
function DressUpItemLink() return true end
function CreateMacro() return 1 end
function GetNumMacros() return 0, 0 end
function GetMacroIndexByName() return 0 end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGB = function(c) return c.r, c.g, c.b end } end
function Mixin(obj, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do obj[k] = v end end return obj end
function CreateFromMixins(...) return Mixin({}, ...) end

C_AddOns = {
    GetAddOnMetadata = function(_, field)
        if field == "Version" then return "@project-version@" end
    end,
    IsAddOnLoaded = function(name) return WoWMock.loadedAddons and WoWMock.loadedAddons[name] or false end,
}
WOW_PROJECT_ID = 18
WOW_PROJECT_CAMELOT = 18

-- Items ------------------------------------------------------------------------
local function info(id) return S().itemInfo[id] end
C_Item = {}
function C_Item.GetItemInfoInstant(item)
    local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
    local i = id and info(id)
    if not i then return nil end
    return id, "Armor", "Misc", i.equipLoc or "", i.icon or 134400, 4, 0
end
function C_Item.GetItemInfo(item)
    local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
    local i = id and info(id)
    if not i or not i.loaded then return nil end
    return i.name, "|cffa335ee|Hitem:" .. id .. "::::::::::::|h[" .. i.name .. "]|h|r", i.quality or 4, i.ilvl or 60, 1, "Armor", "Misc", 1, i.equipLoc or "", i.icon or 134400
end
function C_Item.GetItemIconByID(id) local i = info(id); return i and (i.icon or 134400) or nil end
function C_Item.GetItemCount(id, includeBank)
    local c = S().itemCounts[id]
    if not c then return 0 end
    return (c.bags or 0) + (includeBank and (c.bank or 0) or 0)
end
function C_Item.GetItemQualityColor() return 1, 1, 1, "ffffffff" end
function C_Item.DoesItemExistByID(id) return not S().invalidItems[id] end
function C_Item.RequestLoadItemDataByID(id)
    C_Timer.After(0, function()
        local ok = not S().invalidItems[id]
        if ok then
            S().itemInfo[id] = S().itemInfo[id] or { name = "Item " .. id }
            S().itemInfo[id].loaded = true
        end
        WoWMock.FireEvent("GET_ITEM_INFO_RECEIVED", id, ok)
    end)
end
Item = {}
function Item:CreateFromItemID(id)
    return {
        id = id,
        IsItemEmpty = function() return false end,
        ContinueOnItemLoad = function(_, fn)
            C_Item.RequestLoadItemDataByID(id)
            if not S().invalidItems[id] then C_Timer.After(0, fn) end
        end,
    }
end

-- Equipment / containers ---------------------------------------------------------
function GetInventoryItemID(_, slot) return S().equipped[slot] end
function GetInventoryItemLink(_, slot) local id = S().equipped[slot]; return id and ("|Hitem:" .. id .. "|h") or nil end
C_Container = {}
function C_Container.GetContainerNumSlots(bag) return S().bags[bag] and S().bagSize or 0 end
function C_Container.GetContainerItemID(bag, slot) return S().bags[bag] and S().bags[bag][slot] or nil end
function C_Container.GetContainerItemInfo(bag, slot)
    local id = S().bags[bag] and S().bags[bag][slot]
    if not id then
        return nil
    end
    local n = S().stacks[bag] and S().stacks[bag][slot] or 1
    return { itemID = id, stackCount = n }
end
Enum = { BagIndex = { Backpack = 0, Bank = -1 }, TooltipDataType = { Item = 0 } }

-- Talents / professions -------------------------------------------------------------
function GetNumTalentTabs() return #S().talents end
function GetTalentTabInfo(tab) return "Tab" .. tab, 136000 + tab, S().talents[tab], "bg" end
function GetActiveTalentGroup() return S().talentGroup end
function GetProfessions()
    local p = S().professions
    return p[1] and 1 or nil, p[2] and 2 or nil
end
function GetProfessionInfo(index)
    local p = S().professions[index]
    if not p then return nil end
    return p.name, 0, p.rank, 300, 0, 0, p.skillLine
end

-- Reputation / currency / quests ------------------------------------------------------
C_Reputation = {}
function C_Reputation.GetFactionDataByID(id)
    local f = S().factions[id]
    if not f then return nil end
    return { name = f.name or ("Faction " .. id), reaction = f.reaction, currentStanding = f.current or 0,
             currentReactionThreshold = f.min or 0, nextReactionThreshold = f.max or 3000 }
end
C_CurrencyInfo = {}
function C_CurrencyInfo.GetCurrencyInfo(id)
    local q = S().currencies[id]
    if q == nil then return nil end
    return { quantity = q, name = "Currency " .. id }
end
C_QuestLog = {}
function C_QuestLog.IsQuestFlaggedCompleted(id) return S().questsDone[id] == true end
function C_QuestLog.IsOnQuest(id) return S().questsActive[id] == true end
function C_QuestLog.GetTitleForQuestID(id) return "Quest " .. id end
C_DateAndTime = { GetSecondsUntilWeeklyReset = function() return S().secondsUntilReset end }

-- Instances / map -----------------------------------------------------------------------
function IsInInstance()
    local i = S().instance
    if i then return true, i.type or "party" end
    return false, "none"
end
function GetInstanceInfo()
    local i = S().instance
    if not i then return S().zone, "none", 0, "", 5, 0, false, 0 end
    return i.name, i.type or "party", i.difficulty or 1, "Normal", i.maxPlayers or 5, 0, false, i.instanceId
end
function GetSubZoneText() return S().subzone end
function GetRealZoneText() return S().zone end
function GetZoneText() return S().zone end
function RequestRaidInfo() end
function GetNumSavedInstances() return #S().savedInstances end
function GetSavedInstanceInfo(i)
    local s = S().savedInstances[i]
    if not s then return nil end
    return s.name, 1, s.reset or 3600, 9, true, false, 0, true, s.maxPlayers or 20, "Normal", #(s.encounters or {}), s.progress or 0, false, s.instanceId
end
function GetSavedInstanceEncounterInfo(i, e)
    local enc = S().savedInstances[i].encounters[e]
    return enc.name, nil, enc.killed
end
C_Map = {}
function C_Map.GetBestMapForUnit() return S().mapId end
function C_Map.GetMapInfo(id) return { name = "Map " .. id } end
function C_Map.CanSetUserWaypointOnMap() return true end
function C_Map.SetUserWaypoint(p) WoWMock.lastWaypoint = p end
C_SuperTrack = { SetSuperTrackedUserWaypoint = function() end }
UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapId = m, x = x, y = y } end }

-- Loot ------------------------------------------------------------------------------------
function GetNumLootItems() return #S().loot end
function GetLootSlotLink(i) return S().loot[i] end
function GetLootRollItemLink() return S().rollLink end

-- Gamepad -----------------------------------------------------------------------------------
C_GamePad = {
    IsEnabled = function() return S().gamepadEnabled end,
    GetActiveDeviceID = function() return S().gamepadDevice end,
    SetVibration = function(kind, intensity) WoWMock.lastVibration = { kind, intensity } end,
}

-- Settings / tooltip ---------------------------------------------------------------------------
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) return { frame = frame, name = name, GetID = function() return 1 end } end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function() end,
}
TooltipDataProcessor = {
    callbacks = {},
    AddTooltipPostCall = function(kind, fn) table.insert(TooltipDataProcessor.callbacks, { kind = kind, fn = fn }) end,
}
function WoWMock.ShowItemTooltip(itemId)
    GameTooltip:SetItemByID(itemId)
    for _, cb in ipairs(TooltipDataProcessor.callbacks) do cb.fn(GameTooltip, { id = itemId }) end
    return GameTooltip.lines
end

return WoWMock
