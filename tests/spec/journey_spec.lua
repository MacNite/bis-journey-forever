local H = require("tests.spec.helpers")

describe("Journey view", function()
    local ns, V
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.UI:Show("JOURNEY")
        WoWMock.Advance(0.5)
        V = ns.UI:GetView("JOURNEY")
    end)

    local function buttonWith(builder, text)
        for _, b in ipairs(builder:Widgets()) do
            if b:IsShown() and b.label and b.label:GetText() and b.label:GetText():find(text, 1, true) then return b end
        end
    end

    it("renders the next-step card with the planner's first step", function()
        local step = ns.Planner:GetNextSteps(1)[1]
        local found = false
        for _, fs in ipairs(V.lb.texts) do
            if fs:IsShown() and fs:GetText() == step.title then found = true end
        end
        assert.is_true(found)
        assert.equal(0, #WoWMock.errors)
    end)

    it("pin button pins the card's step and it stays first", function()
        local step = ns.Planner:GetNextSteps(1)[1]
        buttonWith(V.lb, ns.L["BTN_PIN"]):RunScript("OnClick", "LeftButton")
        assert.is_true(ns.Planner:IsPinned(V.PinFor(step)))
        WoWMock.Advance(0.5)
        assert.is_table(buttonWith(V.lb, ns.L["BTN_UNPIN"]))
    end)

    it("route checklist ticks manual steps and collapses shared routes", function()
        local row
        for _, b in ipairs(V.rb:Widgets()) do
            if b:IsShown() and b.bjRouteEntry and b.bjRouteEntry.key == "DO" then row = b end
        end
        assert.is_table(row)
        row:RunScript("OnClick", "LeftButton")
        WoWMock.Advance(0.5)
        local st = ns.Routes:GetStatus(row.bjRouteEntry)
        assert.equal("DONE", st)
        local count = 0
        for _, b in ipairs(V.rb:Widgets()) do if b:IsShown() then count = count + 1 end end
        V.collapsed.ATT = true
        V:Refresh()
        local after = 0
        for _, b in ipairs(V.rb:Widgets()) do if b:IsShown() then after = after + 1 end end
        assert.equal(count - 2, after)
    end)

    it("/bis next prints the next step and opens the journey tab", function()
        ns.UI:Show("PAPERDOLL")
        SlashCmdList.BISJOURNEY("next")
        assert.truthy(WoWMock.printed[#WoWMock.printed]:find("Next step", 1, true))
        assert.equal("JOURNEY", ns.UI:GetFrame().currentTab)
    end)

    it("folds easy wins, preparation and other builds; the active build is in the header only", function()
        local function texts()
            local out = {}
            for _, fs in ipairs(V.lb.texts) do if fs:IsShown() then out[#out + 1] = fs:GetText() or "" end end
            return table.concat(out, "\n")
        end
        assert.is_nil(texts():find("Elemental", 1, true))
        local other = V.lb:FindKey("section:OTHER")
        assert.is_table(other)
        assert.is_true(other.bjExpand)
        other:RunScript("OnClick", "LeftButton")
        assert.truthy(texts():find("Elemental", 1, true))
        assert.is_nil(texts():find("Restoration Shaman", 1, true)) -- active build: window header
        local prep = V.lb:FindKey("section:PREP")
        prep:RunScript("OnClick", "LeftButton")
        assert.truthy(texts():find("+8 Fake", 1, true))
        V.state.open = {}
    end)
end)

-- helpers shared by the gear-goal / route specs
local function texts(builder)
    local out = {}
    for _, fs in ipairs(builder.texts) do if fs:IsShown() then out[#out + 1] = fs:GetText() or "" end end
    return table.concat(out, "\n")
end

local function goal(V, slot)
    for _, it in ipairs(V.rb.items) do
        if it:IsShown() and it.bjGoal == slot then return it end
    end
end

describe("Journey gear goals (route-free build)", function()
    local ns, V
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_ELEMENTAL", "SHAMAN_RESTORATION" })
        ns.Builds:SetActive("SHAMAN_ELEMENTAL")
        ns.UI:Show("JOURNEY")
        WoWMock.Advance(0.5)
        V = ns.UI:GetView("JOURNEY")
        V.state.rightMode, V.state.undo, V.state.hideDone = nil, nil, false
    end)

    it("shows gear goals instead of an empty route, one next upgrade per slot with its rank and source", function()
        assert.is_nil(V.rb:FindKey("mode:ROUTE")) -- no route: no route/goals switch
        assert.truthy(texts(V.rb):find(ns.L["JOURNEY_GOALS_NO_ROUTE"], 1, true))
        assert.is_nil(texts(V.rb):find(ns.L["JOURNEY_NO_ROUTE"], 1, true))
        local head = goal(V, "HEAD")
        assert.is_table(head)
        local s = ns.Progress:GetSlotState("SHAMAN_ELEMENTAL", "PRERAID", "HEAD")
        assert.equal(s.nextUpgrade.item, head.itemId)
        assert.equal(s.nextUpgrade.rank, head.info.rank)
        assert.truthy(texts(V.rb):find("Head", 1, true))
        assert.equal(0, #WoWMock.errors)
    end)

    it("a looted item clears its slot; a done phase says so instead of looking empty", function()
        WoWMock.state.bags[0] = { [1] = 900003 }
        ns.Inventory:Scan()
        WoWMock.Advance(0.5)
        assert.is_nil(goal(V, "HEAD"))
        assert.truthy(texts(V.rb):find(ns.L["JOURNEY_GOALS_DONE"], 1, true))
    end)

    it("offers Undo for a manual ownership change even though the row disappears", function()
        local head = goal(V, "HEAD")
        local id = head.itemId
        head:RunScript("OnClick", "RightButton") -- ItemButton: toggle obtained
        assert.is_true(ns.Inventory:IsObtained(id))
        WoWMock.Advance(0.5)
        assert.is_true(goal(V, "HEAD") == nil or goal(V, "HEAD").itemId ~= id)
        local undo = V.rb:FindKey("goals:undo")
        assert.is_table(undo)
        undo:RunScript("OnClick", "LeftButton")
        WoWMock.Advance(0.5)
        assert.is_false(ns.Inventory:IsObtained(id))
        assert.is_nil(ns.char.manual[id]) -- previous state restored, no second flag kept
        assert.equal(id, goal(V, "HEAD").itemId)
        assert.is_nil(V.rb:FindKey("goals:undo"))
    end)

    it("tells missing phase data apart from completed gear", function()
        ns.Builds:SetPhase("RAID_P1")
        WoWMock.Advance(0.5)
        assert.truthy(texts(V.rb):find(ns.L["JOURNEY_GOALS_NO_PHASE"], 1, true))
        assert.is_nil(texts(V.rb):find(ns.L["JOURNEY_GOALS_DONE"], 1, true))
        ns.Builds:SetPhase("PRERAID")
    end)
end)

describe("Journey route (routed build)", function()
    local ns, V
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION", "SHAMAN_ELEMENTAL" })
        ns.Builds:SetActive("SHAMAN_RESTORATION")
        ns.UI:Show("JOURNEY")
        WoWMock.Advance(0.5)
        V = ns.UI:GetView("JOURNEY")
        V.state.rightMode, V.state.hideDone, V.state.revealKey = nil, false, nil
        for k in pairs(V.collapsed) do V.collapsed[k] = nil end
        V:Refresh()
    end)

    local function row(key) return V.rb:FindKey("route:" .. key) end

    it("defaults to the route and offers gear goals beside it", function()
        assert.is_table(row("DO"))
        assert.truthy(V.rb.bars[1].text:GetText():find("Required steps", 1, true))
        V.rb:FindKey("mode:GOALS"):RunScript("OnClick", "LeftButton")
        assert.is_nil(row("DO"))
        assert.is_table(goal(V, "HEAD"))
        V.rb:FindKey("mode:ROUTE"):RunScript("OnClick", "LeftButton")
        assert.is_table(row("DO"))
    end)

    it("hide done keeps ancestors of open steps, hides finished groups, and never changes the totals", function()
        local d0, t0 = ns.Routes:GetProgress("SHAMAN_RESTORATION")
        ns.Routes:SetManual("SHARED_ATTUNE/T1", true)
        V.rb:FindKey("route:filter"):RunScript("OnClick", "LeftButton")
        assert.is_true(V.state.hideDone)
        assert.is_table(row("ATT")) -- group stays: it still has an open step
        assert.is_table(row("SHARED_ATTUNE/Q1"))
        assert.is_nil(row("SHARED_ATTUNE/T1"))
        ns.Routes:SetManual("SHARED_ATTUNE/Q1", true)
        V:Refresh()
        assert.is_nil(row("ATT")) -- empty group hidden
        local d1, t1 = ns.Routes:GetProgress("SHAMAN_RESTORATION")
        assert.equal(t0, t1)
        assert.equal(d0 + 2, d1)
        V.collapsed.ATT = true
        V:Refresh()
        local d2, t2 = ns.Routes:GetProgress("SHAMAN_RESTORATION")
        assert.equal(d1, d2)
        assert.equal(t1, t2)
        V.rb:FindKey("route:filter"):RunScript("OnClick", "LeftButton") -- Show all
        assert.is_table(row("ATT"))
        assert.is_nil(row("SHARED_ATTUNE/T1")) -- collapsed group: children folded
        V.collapsed.ATT = nil
        V:Refresh()
        assert.is_table(row("SHARED_ATTUNE/T1"))
    end)

    it("a pinned step opens the route, reveals and focuses it without ticking", function()
        ns.FocusManager.forceActive = true
        ns.Planner:TogglePin({ type = "STEP", key = "SHARED_ATTUNE/T1" })
        V.state.rightMode = "GOALS"
        V.collapsed.ATT = true
        WoWMock.Advance(0.5)
        local entry
        for _, e in ipairs(ns.Routes:Expand("SHAMAN_RESTORATION")) do
            if e.key == "SHARED_ATTUNE/T1" then entry = e end
        end
        local before = ns.Routes:GetStatus(entry)
        local pinRow = V.lb:FindKey("pin:STEP:SHARED_ATTUNE/T1")
        assert.is_table(pinRow)
        pinRow:RunScript("OnClick", "LeftButton")
        assert.equal("ROUTE", V.state.rightMode)
        assert.is_nil(V.collapsed.ATT)
        local target = row("SHARED_ATTUNE/T1")
        assert.is_table(target)
        assert.equal(target, ns.FocusManager:GetFocus())
        assert.equal(before, ns.Routes:GetStatus(target.bjRouteEntry))
        assert.is_nil(ns.char.routeDone and ns.char.routeDone["SHARED_ATTUNE/T1"])
        ns.FocusManager.forceActive = nil
    end)

    it("right-click without a waypoint does nothing", function()
        local r = row("DO")
        assert.is_nil(r.bjSecondary)
        r:RunScript("OnClick", "RightButton")
        assert.is_nil(ns.char.routeDone and ns.char.routeDone.DO)
        local nextRow
        for _, w in ipairs(V.lb:Widgets()) do
            if w.bjKey and w.bjKey:find("^next:") and w.bjKey ~= "next:more" then nextRow = w end
        end
        assert.is_table(nextRow)
        nextRow:RunScript("OnClick", "RightButton")
        assert.equal("JOURNEY", ns.UI:GetFrame().currentTab)
    end)

    it("marks manual overrides and restores automatic detection", function()
        row("DO"):RunScript("OnClick", "LeftButton")
        WoWMock.Advance(0.5)
        assert.is_true(ns.char.routeDone.DO)
        local auto = V.rb:FindKey("route:DO:auto")
        assert.is_table(auto)
        assert.truthy(row("DO").sub:GetText():find(ns.L["ROUTE_OVERRIDE"], 1, true))
        auto:RunScript("OnClick", "LeftButton")
        WoWMock.Advance(0.5)
        assert.is_nil(ns.char.routeDone.DO)
        assert.is_nil(V.rb:FindKey("route:DO:auto"))
    end)

    it("up next shows two steps with show more, and pins are managed behind Manage pins", function()
        local steps = ns.Planner:GetNextSteps(6)
        local function count()
            local n = 0
            for _, w in ipairs(V.lb:Widgets()) do
                if w.bjKey and w.bjKey:find("^next:") and w.bjKey ~= "next:more" then n = n + 1 end
            end
            return n
        end
        assert.equal(math.min(2, #steps - 1), count())
        if #steps > 3 then
            V.lb:FindKey("next:more"):RunScript("OnClick", "LeftButton")
            assert.equal(#steps - 1, count())
            V.state.showMore = false
        end
        ns.Planner:TogglePin({ type = "STEP", key = "DO" })
        WoWMock.Advance(0.5)
        assert.is_nil(V.lb:FindKey("pin:STEP:DO:remove"))
        V.lb:FindKey("pins:manage"):RunScript("OnClick", "LeftButton")
        local remove = V.lb:FindKey("pin:STEP:DO:remove")
        assert.is_table(remove)
        remove:RunScript("OnClick", "LeftButton")
        assert.is_false(ns.Planner:IsPinned({ type = "STEP", key = "DO" }))
        V.state.managePins = false
    end)

    it("links the Tier 0.5 route group to the current stage in the Sets tab", function()
        ns.Data.Routes.TIER_05_QUESTLINE = { key = "TIER_05_QUESTLINE", name = { enUS = "Tier 0.5" },
            steps = { { key = "T05_WRIST", type = "TASK", text = { enUS = "Bracers" } } } }
        table.insert(ns.Data.Builds.SHAMAN_RESTORATION.route, { key = "T05", type = "ROUTE", route = "TIER_05_QUESTLINE" })
        ns.Builds:Invalidate()
        ns.Routes:Invalidate()
        V:Refresh()
        local link = V.rb:FindKey("route:T05:sets")
        assert.is_table(link)
        link:RunScript("OnClick", "LeftButton")
        assert.equal("SETS", ns.UI:GetFrame().currentTab)
        local sets = ns.UI:GetView("SETS")
        assert.equal("SHAMAN", sets:CurrentClass())
        assert.is_true(sets.expanded["SHAMAN|ALLIANCE|BRACERS"])
        table.remove(ns.Data.Builds.SHAMAN_RESTORATION.route)
        ns.Data.Routes.TIER_05_QUESTLINE = nil
        ns.Builds:Invalidate()
        ns.Routes:Invalidate()
    end)

    it("pooled rows carry no state from their previous use and focus follows its key", function()
        ns.FocusManager.forceActive = true
        V.state.rightMode = "GOALS"
        V:Refresh()
        for _, w in ipairs(V.rb:Widgets()) do
            assert.is_nil(w.bjRouteEntry)
            assert.is_nil(w.bjMapFor)
        end
        V.state.rightMode = "ROUTE"
        V:Refresh()
        local q = row("SHARED_ATTUNE/Q1")
        ns.FocusManager:SetFocus(q)
        V:Refresh()
        assert.equal("route:SHARED_ATTUNE/Q1", ns.FocusManager:GetFocus().bjKey)
        ns.Routes:SetManual("SHARED_ATTUNE/Q1", true)
        V.state.hideDone = true
        V:Refresh() -- the focused row disappears: focus moves to the nearest visible widget
        local f = ns.FocusManager:GetFocus()
        assert.is_table(f)
        assert.is_true(f:IsShown())
        assert.are_not.equal("route:SHARED_ATTUNE/Q1", f.bjKey)
        ns.FocusManager.forceActive = nil
    end)
end)
