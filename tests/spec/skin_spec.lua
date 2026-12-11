local H = require("tests.spec.helpers")

describe("Window skins (ui.skin)", function()
    local ns
    before_each(function()
        ns = H.Load({ char = { onboarded = true } })
    end)

    it("defaults to the classic skin", function()
        assert.equal("CLASSIC", ns.db.global.ui.skin)
        assert.equal("CLASSIC", ns.Theme.GetSkin())
    end)

    it("falls back to the default for unknown values", function()
        ns.db.global.ui.skin = "NEON"
        assert.equal("CLASSIC", ns.Theme.GetSkin())
    end)

    it("every skin defines every chrome role with colours", function()
        for _, key in ipairs(ns.Theme.SKINS) do
            for _, role in ipairs({ "WINDOW", "PANEL", "POPUP", "BUTTON", "TAB", "TAB_ACTIVE" }) do
                local spec = ns.Theme.RoleSpec(role, key)
                assert.is_table(spec.bgColor, key .. " " .. role)
                assert.is_table(spec.border, key .. " " .. role)
                assert.is_string(spec.bgFile)
                assert.is_string(spec.edgeFile)
            end
        end
    end)

    it("classic uses the dialog frame for the window, modern the flat backdrop", function()
        assert.truthy(ns.Theme.RoleSpec("WINDOW", "CLASSIC").edgeFile:find("DialogBox", 1, true))
        assert.equal(ns.Theme.textures.WHITE, ns.Theme.RoleSpec("WINDOW", "MODERN").bgFile)
    end)

    it("switching in Settings restyles the open window live", function()
        ns.UI:Show("SETTINGS")
        local f = ns.UI:GetFrame()
        assert.is_true(f.header.strip:IsShown())
        assert.is_true(f.header.iconFrame:IsShown())
        local fired
        ns:On("BJ_SKIN_CHANGED", {}, function(_, _, key) fired = key end)
        ns.SettingsView.Set("ui.skin", "MODERN")
        assert.equal("MODERN", fired)
        assert.is_false(f.header.strip:IsShown())
        assert.is_false(f.header.iconFrame:IsShown())
        assert.equal(8, select(4, f.header:GetPoint(1)))
        ns.Theme.SetSkin("CLASSIC")
        assert.equal(12, select(4, f.header:GetPoint(1)))
        assert.equal(0, #WoWMock.errors)
    end)

    it("the skin choice is in the settings tab and survives a reload", function()
        ns.UI:Show("SETTINGS")
        local found
        for _, c in ipairs(ns.SettingsView.controls) do
            if c.def.path == "ui.skin" then found = c end
        end
        assert.is_table(found)
        ns.SettingsView.Set("ui.skin", "MODERN")
        local ns2 = H.Load({ db = BisJourneyDB })
        assert.equal("MODERN", ns2.Theme.GetSkin())
    end)

    it("rejects unknown skins", function()
        assert.is_false(ns.Theme.SetSkin("NEON"))
        assert.equal("CLASSIC", ns.db.global.ui.skin)
    end)
end)
