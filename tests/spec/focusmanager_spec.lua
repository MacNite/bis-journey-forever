local H = require("tests.spec.helpers")

describe("FocusManager.PickNeighbor", function()
    local PN
    setup(function()
        local ns = H.Load()
        PN = ns.FocusManager.PickNeighbor
    end)
    -- grid:  1(0,100) 2(100,100) 3(200,100)
    --        4(0,0)   5(100,0)   6(200,0)
    local grid = { { x = 0, y = 100 }, { x = 100, y = 100 }, { x = 200, y = 100 }, { x = 0, y = 0 }, { x = 100, y = 0 }, { x = 200, y = 0 } }

    it("moves in all four directions on a grid", function()
        assert.equal(3, PN(grid, 2, "right"))
        assert.equal(1, PN(grid, 2, "left"))
        assert.equal(5, PN(grid, 2, "down"))
        assert.equal(2, PN(grid, 5, "up"))
    end)
    it("does not wrap around at edges", function()
        assert.is_nil(PN(grid, 3, "right"))
        assert.is_nil(PN(grid, 1, "up"))
        assert.is_nil(PN(grid, 4, "down"))
    end)
    it("penalizes the secondary axis twice", function()
        -- from (0,0) going right: (100,60) score 100+120=220 vs (180,0) score 180 → second wins
        local rects = { { x = 0, y = 0 }, { x = 100, y = 60 }, { x = 180, y = 0 } }
        assert.equal(3, PN(rects, 1, "right"))
    end)
    it("ignores invalid input", function()
        assert.is_nil(PN(grid, 99, "up"))
        assert.is_nil(PN(grid, 1, "diagonal"))
    end)
end)

describe("FocusManager", function()
    local ns, FM
    local function widget(x, y, opts)
        local w = CreateFrame("Button", nil, UIParent)
        w.x, w.y, w.width, w.height = x, y, 10, 10
        FM:Register(w, opts or { context = "T" })
        return w
    end

    before_each(function()
        ns = H.Load()
        FM = ns.FocusManager
        FM:_Reset()
        FM.forceActive = true
    end)

    it("focuses the default and navigates spatially", function()
        local a = widget(0, 100)
        local b = widget(100, 100)
        local c = widget(0, 0)
        FM:PushContext("T", { defaultFocus = function() return b end })
        assert.equal(b, FM:GetFocus())
        FM:HandleButton("PADDLEFT")
        assert.equal(a, FM:GetFocus())
        FM:HandleButton("PADDDOWN")
        assert.equal(c, FM:GetFocus())
    end)

    it("skips hidden, disabled and other-context widgets", function()
        local a = widget(0, 0)
        local hidden = widget(100, 0)
        hidden:Hide()
        local disabled = widget(200, 0)
        disabled:Disable()
        widget(300, 0, { context = "OTHER" })
        local d = widget(400, 0)
        FM:PushContext("T", { defaultFocus = a })
        FM:Move("right")
        assert.equal(d, FM:GetFocus())
    end)

    it("explicit neighbors override spatial navigation", function()
        local a = widget(0, 0)
        local b = widget(100, 0)
        local far = widget(500, 500)
        FM:GetOptions(a).neighbors = { right = far }
        FM:PushContext("T", { defaultFocus = a })
        FM:Move("right")
        assert.equal(far, FM:GetFocus())
        assert.is_not_nil(b)
    end)

    it("activates primary/secondary/tertiary actions", function()
        local log = {}
        local a = widget(0, 0, { context = "T", onActivate = function() log[#log + 1] = "A" end,
            onSecondary = function() log[#log + 1] = "X" end, onTertiary = function() log[#log + 1] = "Y" end })
        FM:PushContext("T", { defaultFocus = a })
        FM:HandleButton("PAD1")
        FM:HandleButton("PAD3")
        FM:HandleButton("PAD4")
        assert.same({ "A", "X", "Y" }, log)
    end)

    it("left/right on a selector cycles instead of moving", function()
        local n = 0
        local a = widget(0, 0, { context = "T", onRight = function() n = n + 1 end })
        widget(100, 0)
        FM:PushContext("T", { defaultFocus = a })
        FM:HandleButton("PADDRIGHT")
        assert.equal(1, n)
        assert.equal(a, FM:GetFocus())
    end)

    it("context stack: B pops via onBack and restores the previous focus", function()
        local a = widget(0, 0)
        local b = widget(100, 0)
        local p = widget(0, 0, { context = "POPUP" })
        FM:PushContext("T", { defaultFocus = a })
        FM:SetFocus(b)
        FM:PushContext("POPUP", { onBack = function() FM:PopContext("POPUP") end })
        assert.equal(p, FM:GetFocus())
        FM:HandleButton("PAD2")
        assert.equal("T", FM:GetContext())
        assert.equal(b, FM:GetFocus())
    end)

    it("context buttons (LB/RB) are dispatched; system buttons never consumed", function()
        local n = 0
        widget(0, 0)
        FM:PushContext("T", { buttons = { PADRSHOULDER = function() n = n + 1 end } })
        assert.is_true(FM:HandleButton("PADRSHOULDER"))
        assert.equal(1, n)
        assert.is_false(FM:HandleButton("PADSYSTEM"))
        assert.is_false(FM:HandleButton("PADSOCIAL"))
    end)

    it("keyboard keys map to pad buttons", function()
        local a = widget(0, 100)
        local b = widget(0, 0)
        FM:PushContext("T", { defaultFocus = a })
        assert.is_true(FM:HandleKey("DOWN"))
        assert.equal(b, FM:GetFocus())
        assert.is_false(FM:HandleKey("F"))
    end)

    it("scroll list hook keeps focus and scrolls", function()
        local scrolled = 0
        local list = { HandleFocusMove = function(_, _, dir) if dir == "down" then scrolled = scrolled + 1; return true end end }
        local a = widget(0, 0, { context = "T", scrollList = list })
        FM:PushContext("T", { defaultFocus = a })
        FM:Move("down")
        assert.equal(1, scrolled)
        assert.equal(a, FM:GetFocus())
    end)

    it("no visuals without controller mode", function()
        FM.forceActive = false
        local a = widget(0, 0)
        FM:PushContext("T", {})
        assert.is_nil(FM:GetFocus()) -- not auto-focused while inactive
        FM:SetFocus(a)
        assert.equal(a, FM:GetFocus())
    end)
end)
