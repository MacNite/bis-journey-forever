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
        for _, b in ipairs(builder.buttons) do
            if b:IsShown() and b.label:GetText() and b.label:GetText():find(text, 1, true) then return b end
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
        for _, b in ipairs(V.rb.buttons) do
            if b:IsShown() and b.bjRouteEntry and b.bjRouteEntry.key == "DO" then row = b end
        end
        assert.is_table(row)
        row:RunScript("OnClick", "LeftButton")
        WoWMock.Advance(0.5)
        local st = ns.Routes:GetStatus(row.bjRouteEntry)
        assert.equal("DONE", st)
        local count = 0
        for _, b in ipairs(V.rb.buttons) do if b:IsShown() then count = count + 1 end end
        V.collapsed.ATT = true
        V:Refresh()
        local after = 0
        for _, b in ipairs(V.rb.buttons) do if b:IsShown() then after = after + 1 end end
        assert.equal(count - 2, after)
    end)

    it("/bis next prints the next step and opens the journey tab", function()
        ns.UI:Show("PAPERDOLL")
        SlashCmdList.BISJOURNEY("next")
        assert.truthy(WoWMock.printed[#WoWMock.printed]:find("Next step", 1, true))
        assert.equal("JOURNEY", ns.UI:GetFrame().currentTab)
    end)

    it("shows preparation and progress for every selected build", function()
        local prog = 0
        for _, fs in ipairs(V.lb.texts) do
            if fs:IsShown() and fs:GetText() and fs:GetText():find("Elemental", 1, true) then prog = prog + 1 end
        end
        assert.is_true(prog >= 1)
    end)
end)
