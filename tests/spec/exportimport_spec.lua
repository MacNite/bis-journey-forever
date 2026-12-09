local H = require("tests.spec.helpers")

local function ids(list)
    local out = {}
    for i, e in ipairs(list) do
        out[i] = e.item
    end
    return out
end

describe("CustomLists", function()
    local ns, CL, B
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        CL, B = ns.CustomLists, "SHAMAN_RESTORATION"
    end)

    local function head() return ns.Builds:GetSlotEntries(B, "PRERAID", "HEAD") end

    it("starts with the data lists", function()
        assert.same({ 900001, 900004, 900003, 900002 }, ids(head()))
        assert.is_false(CL:IsCustomized(B))
    end)

    it("adds an item, marks it custom and invalidates before firing", function()
        local log = H.RecordMessages(ns, "BJ_CUSTOMLIST_CHANGED")
        local before = head()
        assert.is_true(CL:AddEntry(B, "PRERAID", "HEAD", 900099, "BIS"))
        assert.equal(1, H.Count(log, "BJ_CUSTOMLIST_CHANGED"))
        local list = head()
        assert.are_not.equal(before, list)
        assert.same({ 900001, 900099, 900004, 900003, 900002 }, ids(list))
        assert.is_true(list[2].custom)
        assert.equal(100, list[2].value)
        assert.is_true(CL:IsCustomized(B, "PRERAID", "HEAD"))
        assert.same({ 900099 }, CL:GetCustomItems())
    end)

    it("rejects items whose equip location does not fit and invalid input", function()
        local ok, reason = CL:AddEntry(B, "PRERAID", "HEAD", 900010, "BIS") -- a ring
        assert.is_false(ok)
        assert.equal("SLOT", reason)
        WoWMock.state.itemInfo[700001] = { name = "Client Ring", equipLoc = "INVTYPE_FINGER" }
        assert.is_false((CL:AddEntry(B, "PRERAID", "HEAD", 700001, "ALT")))
        assert.is_true((CL:AddEntry(B, "PRERAID", "FINGER", 700001, "ALT")))
        assert.is_false((CL:AddEntry(B, "PRERAID", "HEAD", 900099, "BEST")))
        assert.is_false((CL:AddEntry(B, "PRERAID", "NOSLOT", 900099, "BIS")))
        assert.is_false((CL:AddEntry("NO_BUILD", "PRERAID", "HEAD", 900099, "BIS")))
    end)

    it("re-ranks base entries instead of duplicating them", function()
        assert.is_true(CL:AddEntry(B, "PRERAID", "HEAD", 900002, "BIS"))
        local list = head()
        -- stable within a rank: 900002 comes first in the data list
        assert.same({ 900002, 900001, 900004, 900003 }, ids(list))
        assert.equal("BIS", list[1].rank)
        assert.is_true(list[1].custom)
        assert.is_true(CL:SetRank(B, "PRERAID", "HEAD", 900001, "EASY"))
        assert.same({ 900002, 900004, 900003, 900001 }, ids(head()))
    end)

    it("removes base and custom entries and cleans up empty overrides", function()
        CL:AddEntry(B, "PRERAID", "HEAD", 900099, "ALT")
        CL:RemoveEntry(B, "PRERAID", "HEAD", 900099)
        assert.is_false(CL:IsCustomized(B))
        CL:RemoveEntry(B, "PRERAID", "HEAD", 900004)
        assert.same({ 900001, 900003, 900002 }, ids(head()))
        -- adding a removed base item brings it back
        CL:AddEntry(B, "PRERAID", "HEAD", 900004, "ALT")
        assert.same({ 900001, 900004, 900003, 900002 }, ids(head()))
    end)

    it("moves entries within their rank only", function()
        assert.is_true(CL:Move(B, "PRERAID", "HEAD", 900003, -1))
        assert.same({ 900001, 900003, 900004, 900002 }, ids(head()))
        assert.equal(90, head()[2].value)
        assert.is_false(CL:Move(B, "PRERAID", "HEAD", 900003, -1)) -- would cross into BIS
        assert.is_false(CL:Move(B, "PRERAID", "HEAD", 900002, 1))
    end)

    it("resets a slot and a build", function()
        CL:AddEntry(B, "PRERAID", "HEAD", 900099, "BIS")
        CL:AddEntry(B, "PRERAID", "FINGER", 900099, "BIS")
        CL:ResetSlot(B, "PRERAID", "HEAD")
        assert.same({ 900001, 900004, 900003, 900002 }, ids(head()))
        assert.is_true(CL:IsCustomized(B))
        CL:ResetBuild(B)
        assert.is_false(CL:IsCustomized(B))
    end)

    it("feeds progress and usage", function()
        CL:AddEntry(B, "PRERAID", "HEAD", 900099, "BIS")
        local usage = ns.Builds:GetUsage(900099)
        assert.equal(1, #usage)
        assert.equal("HEAD", usage[1].slot)
        local s = ns.Progress:GetSlotState(B, "PRERAID", "HEAD")
        local found = false
        for _, e in ipairs(s.entries) do
            found = found or e.item == 900099
        end
        assert.is_true(found)
    end)

    it("the item detail menu applies a rank via the popup list", function()
        ns.Builds:SetSelection({ B })
        ns.UI:Show("PAPERDOLL")
        ns.UI:OpenDetail(900002)
        ns.UI:OpenCustomMenu(UIParent, 900002)
        local popup = _G.BisJourneyPopupList
        assert.is_true(popup:IsShown())
        assert.equal("BIS", popup.values[1].value)
        popup.rows[1]:GetScript("OnClick")(popup.rows[1])
        assert.equal("BIS", head()[1].rank)
        assert.equal(900002, head()[1].item)
        assert.equal(0, #WoWMock.errors)
    end)
end)

describe("Serializer", function()
    local ns, S
    before_each(function()
        ns = H.Load({ login = false })
        S = ns.Serializer
    end)

    it("base64 and adler32 match known values", function()
        assert.equal("", S.Base64Encode(""))
        assert.equal("Zg==", S.Base64Encode("f"))
        assert.equal("Zm8=", S.Base64Encode("fo"))
        assert.equal("Zm9vYmFy", S.Base64Encode("foobar"))
        assert.equal("foobar", S.Base64Decode("Zm9vYmFy"))
        assert.equal("fo", S.Base64Decode("Zm8="))
        assert.is_nil(S.Base64Decode("Zm8"))
        assert.is_nil(S.Base64Decode("Z=8="))
        assert.equal("11e60398", S.Adler32("Wikipedia"))
    end)

    it("round-trips nested tables of every supported type", function()
        local t = { 1, 2.5, -3, "a:b{c}", true, false, nested = { x = { y = { "deep" } } }, [900001] = "id",
                    ["with space"] = 1e-7, empty = {} }
        local str = S.Encode(t)
        assert.truthy(str:match("^BJ1:[A-Za-z0-9%+/=]+:%x%x%x%x%x%x%x%x$"))
        assert.same(t, S.Decode(str))
        -- whitespace from copy-paste is ignored
        assert.same(t, S.Decode("  " .. str:sub(1, 10) .. "\n" .. str:sub(11) .. " "))
        local all = {}
        for i = 0, 255 do
            all[#all + 1] = string.char(i)
        end
        local bytes = table.concat(all)
        assert.equal(bytes, S.Decode(S.Encode({ bytes }))[1])
    end)

    it("refuses unsupported values when encoding", function()
        assert.is_nil(S.Encode({ f = function() end }))
        assert.is_nil(S.Encode({ n = 0 / 0 }))
        assert.is_nil(S.Encode({ [true] = 1 }))
        local deep = {}
        local cur = deep
        for _ = 1, 12 do
            cur.x = {}
            cur = cur.x
        end
        assert.is_nil(S.Encode(deep))
    end)

    local function wrap(packed)
        return "BJ1:" .. S.Base64Encode(packed) .. ":" .. S.Adler32(packed)
    end

    it("rejects malformed and malicious input without executing it", function()
        _G.PWNED = nil
        local bad = {
            [""] = "EMPTY",
            ["hello"] = "FORMAT",
            ["BJ2:Zm9v:00000000"] = "VERSION",
            ["BJ1:Zm9v:deadbeef"] = "CHECKSUM",
            ["BJ1:Zm9v!:00000000"] = "FORMAT",
            [wrap("return function() PWNED = true end")] = "PARSE",
            [wrap("{s3:abcn1;")] = "PARSE",                -- unterminated table
            [wrap("s99:abc")] = "PARSE",                    -- length beyond end
            [wrap("n0x10;")] = "PARSE",                     -- hex numbers not allowed
            [wrap("ninf;")] = "PARSE",
            [wrap("{s1:aTs1:aF}")] = "PARSE",               -- duplicate key
            [wrap("{Ts1:a}")] = "PARSE",                    -- boolean key
            [wrap("s1:aT")] = "PARSE",                      -- trailing data
            [wrap(string.rep("{n1;", 11) .. "T" .. string.rep("}", 11))] = "PARSE", -- too deep
        }
        for input, expected in pairs(bad) do
            local v, err = S.Decode(input)
            assert.is_nil(v, input)
            assert.equal(expected, err, input)
        end
        assert.is_nil(_G.PWNED)
        local v, err = S.Decode(string.rep("A", S.MAX_INPUT + 1))
        assert.is_nil(v)
        assert.equal("TOO_LONG", err)
        -- too many values
        local huge = { "{" }
        for i = 1, 11000 do
            huge[#huge + 1] = "n" .. i .. ";T"
        end
        huge[#huge + 1] = "}"
        assert.is_nil(S.Decode(wrap(table.concat(huge))))
    end)
end)

describe("ExportImport", function()
    local ns, EI, CL, B
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        EI, CL, B = ns.ExportImport, ns.CustomLists, "SHAMAN_RESTORATION"
        ns.Builds:SetSelection({ B, "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_ELEMENTAL")
    end)

    it("exports and re-imports custom lists", function()
        CL:AddEntry(B, "PRERAID", "HEAD", 900099, "BIS")
        CL:RemoveEntry(B, "PRERAID", "HEAD", 900002)
        CL:Move(B, "PRERAID", "HEAD", 900003, -1)
        local str = EI:Export("CUSTOMLISTS")
        local expected = ids(ns.Builds:GetSlotEntries(B, "PRERAID", "HEAD"))
        CL:ResetAll()
        assert.is_false(CL:IsCustomized(B))
        local log = H.RecordMessages(ns, "BJ_CUSTOMLIST_CHANGED")
        local p = assert(EI:Preview(str))
        assert.equal("CUSTOMLISTS", p.kind)
        assert.same({ builds = 1, slots = 1, entries = 2, selection = 0, pins = 0 }, p.counts)
        assert.same({}, p.skipped)
        assert.is_false(p.dataMismatch)
        assert.equal(0, H.Count(log, "BJ_CUSTOMLIST_CHANGED")) -- preview changes nothing
        assert.is_true(EI:Apply(p))
        assert.equal(1, H.Count(log, "BJ_CUSTOMLIST_CHANGED"))
        assert.same(expected, ids(ns.Builds:GetSlotEntries(B, "PRERAID", "HEAD")))
    end)

    it("exports selection, phase and pins as a profile", function()
        ns.Builds:SetPhase("RAID_P1")
        ns.Planner:TogglePin({ type = "ITEM", id = 900001 })
        local str = EI:Export("PROFILE")
        ns.Builds:SetSelection({ "PALADIN_HOLY" })
        ns.Builds:SetPhase("PRERAID")
        ns.char.pinned = {}
        local p = assert(EI:Preview(str))
        assert.equal(2, p.counts.selection)
        assert.equal(1, p.counts.pins)
        EI:Apply(p)
        assert.is_true(ns.Builds:IsSelected(B))
        assert.is_false(ns.Builds:IsSelected("PALADIN_HOLY"))
        assert.equal("SHAMAN_ELEMENTAL", ns.Builds:GetActive())
        assert.equal("RAID_P1", ns.Builds:GetPhase())
        assert.is_true(ns.Planner:IsPinned({ type = "ITEM", id = 900001 }))
    end)

    it("whitelists keys and reports unknown builds, phases and slots", function()
        local payload = {
            v = 1, kind = "PROFILE", addon = "x", data = "old", evil = function() end,
            customLists = {
                [B] = { PRERAID = {
                    HEAD = { mode = "REPLACE", add = { { item = 900099, rank = "BIS", value = 500, position = 2, script = "x" },
                                                       { item = -1, rank = "BIS" }, { item = 900098, rank = "GODLY" } },
                             remove = { [900001] = true, foo = true }, rank = { [900004] = "EASY", [900003] = "NOPE" },
                             order = { 900004, "x" }, extra = 1 },
                    BOGUS_SLOT = { add = {} },
                }, PHASE_X = {} },
                NOT_A_BUILD = { PRERAID = {} },
            },
            builds = { B, "NOT_A_BUILD" },
            active = "NOT_A_BUILD",
            phase = "PHASE_X",
            pinned = { { type = "ITEM", id = 900001 }, { type = "EVIL", id = 1 }, { type = "STEP", key = "r:1" } },
        }
        local clean, skipped, counts = EI:Sanitize(payload)
        assert.is_nil(clean.evil)
        local head = clean.customLists[B].PRERAID.HEAD
        assert.same({ mode = "REPLACE", add = { { item = 900099, rank = "BIS", position = 2 } },
                      remove = { [900001] = true }, rank = { [900004] = "EASY" }, order = { 900004 } }, head)
        assert.is_nil(clean.customLists[B].PRERAID.BOGUS_SLOT)
        assert.is_nil(clean.customLists.NOT_A_BUILD)
        assert.same({ B }, clean.builds)
        assert.is_nil(clean.active)
        assert.is_nil(clean.phase)
        assert.equal(2, #clean.pinned)
        assert.equal(1, counts.builds)
        assert.truthy(#skipped >= 5)
        -- REPLACE mode: only custom entries remain, in explicit order
        payload.evil = nil -- functions cannot be serialized at all
        local p = assert(EI:Preview(ns.Serializer.Encode(payload)))
        assert.is_true(p.dataMismatch)
        EI:Apply(p)
        assert.same({ 900099 }, ids(ns.Builds:GetSlotEntries(B, "PRERAID", "HEAD")))
    end)

    it("rejects strings with a wrong kind or version", function()
        local S = ns.Serializer
        assert.equal("KIND", select(2, EI:Preview(S.Encode({ v = 1, kind = "MACRO" }))))
        assert.equal("KIND", select(2, EI:Preview(S.Encode({ v = 2, kind = "PROFILE" }))))
        assert.equal("KIND", select(2, EI:Preview(S.Encode("just a string"))))
        assert.is_nil((EI:Export("WHATEVER")))
    end)

    it("export dialog round trip with a controller-only flow", function()
        local UI = ns.ExportUI
        CL:AddEntry(B, "PRERAID", "HEAD", 900099, "BIS")
        UI:ShowExport()
        assert.is_true(UI:IsShown())
        assert.equal("EXPORT", ns.FocusManager:GetContext())
        local f = UI:GetFrame()
        local text = f.box:GetText()
        assert.truthy(text:find("^BJ1:"))
        UI:ShowExport("PROFILE")
        assert.are_not.equal(text, f.box:GetText())
        ns.FocusManager:HandleButton("PAD2")
        assert.is_false(UI:IsShown())

        CL:ResetAll()
        UI:ShowImport()
        assert.is_false(f.apply:IsEnabled())
        f.box:SetText(text)
        f.check:GetScript("OnClick")(f.check)
        assert.is_true(f.apply:IsEnabled())
        assert.truthy(f.preview:GetText():find("1 builds", 1, true))
        f.apply:GetScript("OnClick")(f.apply)
        _G.BisJourneyConfirm.yes:GetScript("OnClick")(_G.BisJourneyConfirm.yes)
        assert.is_false(UI:IsShown())
        assert.is_true(CL:IsCustomized(B))

        UI:ShowImport()
        f.box:SetText("garbage")
        f.check:GetScript("OnClick")(f.check)
        assert.is_false(f.apply:IsEnabled())
        assert.truthy(f.preview:GetText():find(ns.L["IMPORT_ERR_FORMAT"], 1, true))
        UI:Hide()
        assert.equal(0, #WoWMock.errors)
    end)
end)
