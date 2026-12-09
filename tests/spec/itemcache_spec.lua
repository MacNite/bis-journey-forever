local H = require("tests.spec.helpers")

describe("ItemCache", function()
    local ns, IC
    before_each(function()
        ns = H.Load()
        IC = ns.ItemCache
        IC:_Reset()
    end)

    it("calls back immediately for cached items", function()
        WoWMock.state.itemInfo[900001] = { name = "Helm", loaded = true }
        local got
        IC:Request(900001, function(id, ok) got = { id, ok } end)
        assert.same({ 900001, true }, got)
    end)

    it("loads asynchronously and fires one BJ_ITEMS_LOADED per frame", function()
        local log = H.RecordMessages(ns, "BJ_ITEMS_LOADED")
        local calls = 0
        IC:Request({ 900001, 900002, 900001 }, function() calls = calls + 1 end)
        assert.equal(0, calls)
        WoWMock.RunTimers()
        assert.equal(3, calls) -- two callbacks for 900001 (deduplicated request)
        assert.equal(1, H.Count(log, "BJ_ITEMS_LOADED"))
        assert.equal(2, #log[1].args[1])
        assert.equal("Item 900001", IC:GetClientName(900001))
    end)

    it("batches at most 50 requests per frame", function()
        local requested = 0
        local orig = Item.CreateFromItemID
        Item.CreateFromItemID = function(self, id) requested = requested + 1; return orig(self, id) end
        local ids = {}
        for i = 1, 120 do ids[i] = 900100 + i end
        IC:Request(ids)
        WoWMock.timers[1].fn() -- first pump only
        assert.equal(50, requested)
        WoWMock.RunTimers()
        assert.equal(120, requested)
    end)

    it("marks ids the client does not know as invalid", function()
        WoWMock.state.invalidItems[900999] = true
        local result
        IC:Request(900999, function(_, ok) result = ok end)
        WoWMock.RunTimers()
        assert.is_false(result)
        assert.is_true(IC:IsInvalid(900999))
        assert.same({ 900999 }, IC:GetInvalidIds())
        local again
        IC:Request(900999, function(_, ok) again = ok end)
        assert.is_false(again)
    end)

    it("falls back to RequestLoadItemDataByID + GET_ITEM_INFO_RECEIVED without ItemMixin", function()
        _G.Item = nil
        local result
        IC:Request(900002, function(_, ok) result = ok end)
        WoWMock.RunTimers()
        assert.is_true(result)
    end)

    it("getters use data fallbacks while loading", function()
        assert.equal("Helm of Alpha", IC:GetName(900001))
        assert.equal(3, IC:GetQuality(900001)) -- RARE in fixture
        assert.equal(134400, IC:GetIcon(900001))
        assert.matches("Helm of Alpha", IC:GetLink(900001), 1, true)
        assert.equal("INVTYPE_HEAD", IC:GetEquipLoc(900001))
        assert.equal("item:42", IC:GetName(42))
    end)
end)
