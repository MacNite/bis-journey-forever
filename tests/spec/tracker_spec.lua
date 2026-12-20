local H = require("tests.spec.helpers")

describe("Weekly", function()
    local ns, W
    before_each(function()
        ns = H.Load()
        W = ns.Weekly
    end)

    local function entry(key)
        for _, e in ipairs(W:GetEntries()) do
            if e.key == key then return e end
        end
    end

    it("sets the reset time on login and clears manual ticks after the reset", function()
        assert.is_true(ns.char.weekly.resetAt > 0)
        W:Toggle("W_TASK")
        assert.equal("DONE", entry("W_TASK").status)
        local log = H.RecordMessages(ns, "BJ_WEEKLY_CHANGED")
        WoWMock.now = WoWMock.now + 3 * 86400 + 1
        assert.is_true(W:CheckReset())
        assert.equal("MANUAL", entry("W_TASK").status)
        assert.equal(1, H.Count(log, "BJ_WEEKLY_CHANGED"))
        assert.is_true(ns.char.weekly.resetAt > ns.Compat.GetServerTime())
    end)

    it("raid lockout x/y from saved instances (matched by instanceId or name)", function()
        assert.equal(0, entry("W_RAID").killed)
        assert.equal(2, entry("W_RAID").total)
        WoWMock.state.savedInstances = { { name = "Fake Summit", instanceId = 990002, encounters = {
            { name = "Raid One", killed = true }, { name = "Raid Two", killed = false } } } }
        W:SnapshotRaids()
        assert.equal(1, entry("W_RAID").killed)
        assert.equal("PARTIAL", entry("W_RAID").status)
        WoWMock.state.savedInstances = { { name = "Fake Summit", encounters = {
            { name = "Raid One", killed = true }, { name = "Raid Two", killed = true } } } }
        W:SnapshotRaids()
        assert.equal("DONE", entry("W_RAID").status)
    end)

    it("weekly quest: open, active, done", function()
        assert.equal("OPEN", entry("W_QUEST").status)
        WoWMock.state.questsActive[990406] = true
        assert.equal("ACTIVE", entry("W_QUEST").status)
        WoWMock.state.questsDone[990406] = true
        assert.equal("DONE", entry("W_QUEST").status)
    end)
end)

describe("Shopping list and relevant reputation", function()
    local ns
    before_each(function()
        ns = H.Load({ state = { professions = { { name = "Leatherworking", rank = 300, skillLine = 165 } },
            itemCounts = { [900092] = { bags = 1, bank = 2 } } } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.Effort:Invalidate()
    end)

    it("aggregates reagents of missing crafted items incl. bank counts", function()
        local list = ns.Professions:GetShoppingList(false)
        local byItem = {}
        for _, e in ipairs(list) do byItem[e.item] = e end
        -- leather: 4 for the BoP gloves (own profession) + 2 for the BoE gloves (mats for a crafter)
        assert.equal(6, byItem[900092].need)
        assert.equal(3, byItem[900092].have)
        assert.equal(3, byItem[900092].missing)
        assert.equal(2, byItem[900093].need)
        ns.Inventory:SetManual(900020, true)
        ns.Inventory:SetManual(900021, true)
        assert.equal(0, #ns.Professions:GetShoppingList(false))
    end)

    it("only pinned goals", function()
        assert.equal(0, #ns.Professions:GetShoppingList(true))
        ns.Planner:TogglePin({ type = "ITEM", id = 900020 })
        assert.equal(2, #ns.Professions:GetShoppingList(true))
    end)

    it("relevant factions with target standing", function()
        local reps = ns.Reputation:GetRelevant()
        assert.equal(1, #reps)
        assert.equal("FAKE_FACTION", reps[1].faction)
        assert.equal("REVERED", reps[1].target)
        assert.is_nil(reps[1].met)
        WoWMock.state.factions[990701] = { reaction = 7, current = 0 }
        assert.is_true(ns.Reputation:GetRelevant()[1].met)
    end)
end)

describe("Tracker view", function()
    it("renders all sections and ticks weekly tasks", function()
        local ns = H.Load({ char = { onboarded = true } })
        ns.Builds:SetSelection({ "SHAMAN_RESTORATION" })
        ns.UI:Show("TRACKER")
        WoWMock.Advance(0.5)
        local V = ns.UI:GetView("TRACKER")
        local task
        for _, b in ipairs(V.rb:Widgets()) do if b:IsShown() and b.bjWeekly == "W_TASK" then task = b end end
        assert.is_table(task)
        task:RunScript("OnClick", "LeftButton")
        assert.is_true(ns.char.weekly.done.W_TASK)
        assert.equal("2d 23h", V.FormatCountdown(2 * 86400 + 23 * 3600 + 5))
        assert.equal(0, #WoWMock.errors)
    end)
end)
