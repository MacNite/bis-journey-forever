--[[
    BiS Journey – Logic/Currency.lua
    Currency amounts (gold, real currencies, currency items such as "Reals" once their kind is known) and the
    amount still needed for missing vendor items of the selected builds/phase.

      Currency:Get(currencyKey) → number | nil (unknown kind / missing id)
      Currency:GetNeeded(currencyKey, charKey?) → total cost of missing vendor items, items list

    Spec: docs/claude/SPEC_LOGIC.md §10.3
]]
local _, ns = ...
local Compat = ns.Compat

local Currency = ns:NewModule("Currency")
ns.Currency = Currency

function Currency:Get(currencyKey)
    local rec = ns.DataAPI:GetCurrency(currencyKey)
    if not rec then
        return nil
    end
    return Compat.GetCurrencyAmount(rec)
end

--- Cheapest vendor cost of an item in this currency (nil if no vendor source uses it).
local function vendorCost(itemId, currencyKey)
    local best
    for _, src in ipairs(ns.DataAPI:GetSources(itemId)) do
        if src.type == "vendor" then
            for _, cost in ipairs(src.raw.cost or {}) do
                if cost.currency == currencyKey and (not best or cost.amount < best) then
                    best = cost.amount
                end
            end
        end
    end
    return best
end
Currency.VendorCost = vendorCost

--- Sum of costs of missing (not obtained) vendor items in the selected builds and phase.
function Currency:GetNeeded(currencyKey, charKey)
    local total, items, seen = 0, {}, {}
    local phase = ns.Builds:GetPhase(charKey)
    for _, build in ipairs(ns.Builds:GetSelected(charKey)) do
        local r = ns.Builds:Resolve(build)
        local p = r and r.phases[phase]
        for _, list in pairs(p and p.slots or {}) do
            for _, e in ipairs(list) do
                if not seen[e.item] and not ns.Inventory:IsObtained(e.item, charKey) then
                    seen[e.item] = true
                    local cost = vendorCost(e.item, currencyKey)
                    if cost then
                        total = total + cost
                        items[#items + 1] = e.item
                    end
                end
            end
        end
    end
    table.sort(items)
    return total, items
end

--- Currency keys used by vendor sources of the selected builds (for the tracker).
function Currency:GetRelevantKeys(charKey)
    local keys, seen = {}, {}
    local phase = ns.Builds:GetPhase(charKey)
    for _, build in ipairs(ns.Builds:GetSelected(charKey)) do
        local r = ns.Builds:Resolve(build)
        local p = r and r.phases[phase]
        for _, list in pairs(p and p.slots or {}) do
            for _, e in ipairs(list) do
                for _, src in ipairs(ns.DataAPI:GetSources(e.item)) do
                    for _, cost in ipairs(src.type == "vendor" and src.raw.cost or {}) do
                        if not seen[cost.currency] then
                            seen[cost.currency] = true
                            keys[#keys + 1] = cost.currency
                        end
                    end
                end
            end
        end
    end
    table.sort(keys)
    return keys
end

function Currency:OnEnable()
    local fire = Compat.Debounce(0.5, function() ns:Fire("BJ_CURRENCY_CHANGED") end)
    ns:RegisterEvent("PLAYER_MONEY", self, fire)
    ns:RegisterEvent("CURRENCY_DISPLAY_UPDATE", self, fire)
end
