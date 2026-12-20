local H = require("tests.spec.helpers")

local function shownTexts(builder)
    local out = {}
    for i = 1, builder.nt or 0 do
        local fs = builder.texts[i]
        if fs:IsShown() then
            out[#out + 1] = fs:GetText() or ""
        end
    end
    return table.concat(out, "\n")
end

local function shownItems(builder)
    local ids = {}
    for _, it in ipairs(builder.items) do
        if it:IsShown() and it.itemId then
            ids[#ids + 1] = it.itemId
        end
    end
    return ids
end

describe("Alternatives view", function()
    local ns, v
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.UI:Show("ALTS")
        WoWMock.Advance(0.6)
        v = ns.UI:GetView("ALTS")
    end)

    it("lists ALT and EASY entries with sources, never the BiS itself", function()
        local ids = shownItems(v.b)
        assert.truthy(#ids > 0)
        local seen = {}
        for _, id in ipairs(ids) do seen[id] = true end
        assert.is_true(seen[900004]) -- ALT vendor hood
        assert.is_true(seen[900002]) -- EASY solo cap
        assert.is_nil(seen[900001]) -- BiS helm is only in the slot header
        local text = shownTexts(v.b)
        assert.truthy(text:find("Gold Vendor", 1, true)) -- where to get it
        assert.truthy(text:find("Solo Quest", 1, true))
        assert.equal(0, #WoWMock.errors)
    end)

    it("filters by rank and hides owned entries", function()
        v:CycleFilter() -- ALT only
        local seen = {}
        for _, id in ipairs(shownItems(v.b)) do seen[id] = true end
        assert.is_true(seen[900004])
        assert.is_nil(seen[900002])
        v:CycleFilter() -- EASY only
        seen = {}
        for _, id in ipairs(shownItems(v.b)) do seen[id] = true end
        assert.is_true(seen[900002])
        assert.is_nil(seen[900004])
        v:CycleFilter() -- back to all
        ns.Inventory:SetManual(900004, true)
        ns.AlternativesView.hideOwned = true
        v:Refresh()
        seen = {}
        for _, id in ipairs(shownItems(v.b)) do seen[id] = true end
        assert.is_nil(seen[900004])
        ns.AlternativesView.hideOwned = false
    end)

    it("ScrollToSlot resets the filter and focuses the slot's first entry with a controller", function()
        ns.AlternativesView.filter = "EASY"
        ns.FocusManager.forceActive = true
        v:ScrollToSlot("HEAD")
        assert.equal("ALL", ns.AlternativesView.filter)
        local focus = ns.FocusManager:GetFocus()
        assert.equal("HEAD", focus and focus.bjSlot)
        ns.FocusManager.forceActive = nil
    end)
end)

describe("Dungeon sets view", function()
    local ns, v
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.SetsView.classKey, ns.SetsView.side = nil, nil
        ns.SetsView.expanded, ns.SetsView.lastNext, ns.SetsView.details = {}, {}, {}
        ns.SetsView.allVersions, ns.SetsView.showBonuses = false, false
        ns.UI:Show("SETS")
        WoWMock.Advance(0.6)
        v = ns.UI:GetView("SETS")
    end)

    local function stepRows()
        local out = {}
        for _, r in ipairs(v.rb:Widgets()) do
            if r.bjSetStep then out[#out + 1] = r end
        end
        return out
    end
    local function stepTitles()
        local t = {}
        for _, r in ipairs(stepRows()) do t[#t + 1] = r.title:GetText() .. " | " .. (r.sub:GetText() or "") end
        return table.concat(t, "\n")
    end
    local function stage(key) return v.rb:FindKey("stage:" .. key) end

    it("shows the class sets and opens only the current stage of the questline", function()
        assert.equal("SHAMAN", v:CurrentClass())
        assert.equal("ALLIANCE", v:CurrentSide())
        local left = shownTexts(v.lb)
        assert.truthy(left:find("Base Set", 1, true))
        assert.truthy(left:find("Upgraded Set", 1, true))
        assert.truthy(left:find("Caster", 1, true))
        assert.equal(6, #shownItems(v.lb)) -- 2 Tier 0 pieces + 2 slots × 2 variants
        assert.is_nil(left:find("All Resistances", 1, true)) -- bonuses on demand
        v.lb:FindKey("bonuses"):RunScript("OnClick", "LeftButton")
        assert.truthy(shownTexts(v.lb):find("All Resistances", 1, true))
        assert.truthy(stage("BRACERS").title:GetText():find("Stage 1/2", 1, true))
        assert.is_table(stage("HEAD_CHEST")) -- reachable while collapsed
        local titles = stepTitles()
        assert.truthy(titles:find(ns.L["SETS_NEXT_TAG"] .. ".-Set Bracers A"))
        assert.is_nil(titles:find("Shared Step A", 1, true)) -- stage 2 collapsed
        assert.truthy(shownTexts(v.rb):find(ns.L["SETS_MISSING_HAND_IN"], 1, true))
        assert.truthy(shownTexts(v.rb):find("Base Bracers", 1, true))
        assert.truthy(v.summary:GetText():find("Next:", 1, true))
        stage("HEAD_CHEST"):RunScript("OnClick", "LeftButton")
        titles = stepTitles()
        assert.truthy(titles:find("Shared Step A", 1, true))
        assert.is_nil(titles:find("Shared Step H", 1, true))
        assert.equal(0, #WoWMock.errors)
    end)

    it("keeps expansion choices across refreshes and opens the new stage when the chain advances", function()
        stage("BRACERS"):RunScript("OnClick", "LeftButton") -- collapse the current stage
        v:Refresh()
        assert.is_false(v.expanded["SHAMAN|ALLIANCE|BRACERS"])
        assert.equal("", stepTitles())
        WoWMock.state.questsDone[990410] = true
        v:Refresh()
        assert.is_true(v.expanded["SHAMAN|ALLIANCE|HEAD_CHEST"])
        assert.truthy(stepTitles():find(ns.L["SETS_NEXT_TAG"] .. ".-Shared Step A"))
        assert.is_false(v.expanded["SHAMAN|ALLIANCE|BRACERS"]) -- user choice kept
    end)

    it("shows an undetectable next step as Next and Unknown, without telling the user to tick it", function()
        v:ToggleSide()
        WoWMock.state.questsDone[990415] = true -- Shared Step H
        WoWMock.state.questsDone[990416] = true -- one of the summons
        v:Refresh()
        local rows = stepRows()
        local nextRow
        for _, r in ipairs(rows) do
            if r.title:GetText():find(ns.L["SETS_NEXT_TAG"], 1, true) then nextRow = r end
        end
        assert.is_table(nextRow)
        assert.truthy(nextRow.title:GetText():find("[?]", 1, true))
        assert.truthy(nextRow.sub:GetText():find(ns.L["SETS_UNAVAILABLE"], 1, true))
        nextRow:RunScript("OnEnter")
        local tip = table.concat(GameTooltip.lines or {}, "\n")
        assert.truthy(tip:find(ns.L["SETS_TIP_UNAVAILABLE"], 1, true))
        assert.is_nil(tip:find(ns.L["ROUTE_TIP_NO_QUEST_ID"], 1, true))
        assert.equal(ns.L["HINT_DETAIL"], v:GetHints(nextRow)[1].label)
    end)

    it("counts an alternate quest ID and a one-of choice; a finished chain says so", function()
        WoWMock.state.questsDone[990411] = true -- alternate ID of the bracers turn-in
        v:Refresh()
        local chain = ns.Sets:GetChain("SHAMAN", "ALLIANCE")
        assert.is_true(chain.stages[1].done)
        WoWMock.state.questsDone[990417] = true -- the other summon of the one-of step
        v:Refresh()
        assert.truthy(stepTitles():find("[x]|r One of: Summon One", 1, true))
        WoWMock.state.questsDone[990414] = true -- final turn-in
        v:Refresh()
        assert.truthy(shownTexts(v.rb):find(ns.L["SETS_CHAIN_COMPLETE"], 1, true))
        assert.is_nil(stepTitles():find(ns.L["SETS_NEXT_TAG"], 1, true))
    end)

    it("faction toggle switches quests and filters sources once by the selected faction", function()
        assert.truthy(shownTexts(v.lb):find("Shared Step A", 1, true)) -- T0 source for the Alliance
        v:ToggleSide()
        assert.equal("HORDE", v:CurrentSide())
        assert.truthy(shownTexts(v.lb):find(ns.L["ALTS_OTHER_FACTION_ONLY"], 1, true))
        stage("HEAD_CHEST"):RunScript("OnClick", "LeftButton")
        assert.truthy(stepTitles():find("Shared Step H", 1, true))
        ns.SetsView.side = nil
        ns.Inventory:SetManual(900104, true)
        WoWMock.Advance(0.6)
        assert.truthy(v.summary:GetText():find("Tier 0.5: 1/2", 1, true))
    end)

    it("clicking a step shows its quest details; the Journey link opens the current stage", function()
        local first = stepRows()[1]
        first:RunScript("OnClick", "LeftButton")
        assert.truthy(shownTexts(v.rb):find("Starts at: Quest Giver", 1, true))
        ns.FocusManager.forceActive = true
        ns.UI:Show("JOURNEY")
        v:ShowCurrent("SHAMAN", "HORDE")
        assert.equal("SETS", ns.UI:GetFrame().currentTab)
        assert.equal("HORDE", v:CurrentSide())
        assert.equal("stage:BRACERS", ns.FocusManager:GetFocus().bjKey)
        ns.FocusManager.forceActive = nil
    end)

    it("class selector lists only classes with sets and shows an empty state otherwise", function()
        ns.SetsView.classKey = "DRUID"
        v:Refresh()
        assert.truthy(shownTexts(v.lb):find("No dungeon set data", 1, true))
        ns.SetsView.classKey = nil
    end)
end)
