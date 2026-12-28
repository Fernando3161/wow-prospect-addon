-- Lua 5.1 from the repository root. No frames, TSM installation or character data.
local ns = {}
for _, name in ipairs({"Snapshots", "Planner", "Market"}) do
    assert(loadfile("WoWProspect/" .. name .. ".lua"))("WoWProspect", ns)
end
local function close(a, b)
    assert(math.abs(a - b) < 1e-7, tostring(a) .. " differs from " .. tostring(b))
end
local function controls(changes)
    local c = {shareBps=100, budget=10000, minRoiBps=1500, minProfit=100, maxCrafts=100, maxMs=3600000}
    for k, v in pairs(changes or {}) do c[k] = v end
    return c
end
local function candidate(id, output, cost, ms, yield, price)
    return {guid="a", profession=id, id=id, output=output, cost=cost, castMs=ms, yield=yield,
        price=price, daily=100, materials={[42]=1}}
end
local a = candidate(1, 11, 220, 20000, 1, 1000)
local function solve(row, changes)
    return assert(ns.Planner.Solve({row}, controls(changes)))
end
local example = solve(a)
assert(#example.rows == 1 and example.rows[1].batches == 2 and not example.approximate)
assert(example.spend == 440 and example.remaining == 9560 and example.ms == 40000)
close(example.profit, 950 * (2 - 4 * math.exp(-2)) - 440)
close(example.roi, example.profit / 440)
assert(solve(a, {budget=439}).spend == 220)
assert(solve(a, {maxCrafts=1}).spend == 220)
assert(solve(a, {minProfit=87}).spend == 660)
assert(solve(a, {minProfit=88}).spend == 440)
assert(solve(a, {maxMs=39999}).spend == 220)
assert(solve(a, {maxMs=40000}).spend == 440)
assert(solve(a, {minRoiBps=22000}).spend == 220)
assert(solve(a, {shareBps=50}).spend == 220)
assert(solve(a, {shareBps=0}).empty)
assert(solve(a, {budget=0}).empty)
assert(solve(a, {maxMs=0}).empty)
for field, value in pairs({shareBps=10001, budget=-1, minRoiBps=-1, minProfit=0.1, maxCrafts=0, maxMs=-2}) do
    local result, err = ns.Planner.Solve({a}, controls({[field]=value}))
    assert(not result and err == field)
end

-- High demand gives exactly one expected sale at machine precision.
local exact = candidate(3, 13, 400, 1, 1, 500)
exact.daily = 50000
assert(solve(exact, {feeBps=0, minRoiBps=2500, budget=400}).profit == 100)
assert(solve(exact, {feeBps=0, minRoiBps=2501}).empty)
assert(solve(exact, {feeBps=0, minProfit=101}).empty)
assert(solve(exact, {minProfit=0, feeBps=3000}).empty)
local b = candidate(2, 12, 300, 10000, 2, 800)
local single = solve(b)
assert(single.rows[1].units == 2 and single.rows[1].batches == 1)
close(single.profit, 760 * (2 - 4 * math.exp(-2)) - 300)

-- Independent enumeration sums min(units, demand) over the Poisson PMF
-- instead of adding survival probabilities. Both outputs have mean two.
local function profit(r, n)
    local expected, p = 0, math.exp(-2)
    for demand = 0, 60 do
        expected = expected + math.min(n * r.yield, demand) * p
        p = p * 2 / (demand + 1)
    end
    return r.price * 0.95 * expected - n * r.cost
end
local function valid(r, n, c)
    if n == 0 then return true end
    if profit(r,n) <= 0 or profit(r,n) / (n * r.cost) < c.minRoiBps / 10000 then return false end
    for i = 1, n do
        if profit(r,i) - profit(r,i-1) < c.minProfit then return false end
    end
    return true
end
local cases = 0
for _, budget in ipairs({219, 300, 440, 520, 740, 1000}) do
    for _, ms in ipairs({10000, 20000, 30000, 50000, 90000}) do
        for _, stock in ipairs({0, 1, 2, 5}) do
            local c = controls({budget=budget, maxMs=ms, maxCrafts=4, minProfit=0})
            local best = 0
            for i = 0, c.maxCrafts do
                for j = 0, c.maxCrafts do
                    if i * a.cost + j * b.cost <= budget and i * a.castMs + j * b.castMs <= ms
                        and i + j <= stock and valid(a,i,c) and valid(b,j,c) then
                        best = math.max(best, profit(a,i) + profit(b,j))
                    end
                end
            end
            local result = assert(ns.Planner.Solve({a,b}, c, {[42]=stock}))
            close(result.profit, best)
            assert(result.ms <= ms and result.spend <= budget and not result.approximate)
            cases = cases + 1
        end
    end
end
local timed = candidate(4, 14, 220, nil, 1, 1000)
assert(solve(timed).skipped[1].reason == "unknown duration")
local uncapped = controls()
uncapped.maxMs = nil
local unknown = ns.Planner.Solve({a,timed}, uncapped)
assert(#unknown.rows == 2 and unknown.ms == nil)
local cut = ns.Planner.Solve({a,b}, controls(), nil, {nodes=1})
assert(cut.approximate and cut.limits.nodes and cut.nodes == 1 and cut.spend > 0)
local unfinished = ns.Planner.Solve({b}, controls(), nil, {units=1})
assert(unfinished.approximate and unfinished.limits.units and unfinished.empty == "search incomplete")
local tie = candidate(5, 15, 400, 1, 1, 500)
tie.daily = exact.daily
local tied = ns.Planner.Solve({tie,exact}, controls({budget=800, feeBps=0}))
assert(#tied.rows == 2 and tied.rows[1].recipe.id == 3)

-- Feed real snapshot shapes to the adapter with an active non-crafter.
local session = ns.Store.Open(nil, "one", "active", "Active")
ns.Store.Money(session, 10000, 1)
session.moneyReady = true
local function add(guid, id, material)
    local s = ns.Store.Open(session.db, "one", guid, guid)
    ns.Store.Money(s, 500, 1)
    ns.Store.Skills(s, {[7]={name="skill"}}, true, 1)
    local r = {id=id, output=11, details=true, min=1, max=1, castMs=20000,
        reagents={{required=true, quantity=2, options={{item=material}}}}}
    ns.Store.Recipes(s.player.professions[7], {[id]=r}, true, 1)
    return r
end
local saved = add("a",1,42)
local other = add("b",1,42)
add("c",2,43)
local selection = {a={[7]=true}, b={[7]=true}, c={[7]=true}}
local calls, volume = {}, "DBRegionSoldPerDay * 1000"
local prices = {DBMarket=1000, [volume]=100000, Crafting=199}
local source = {tradable=function() return true end, api={
    GetPlayerTotals=function() return 0,0,0,0 end,
    IsCustomPriceValid=function() return true end,
    GetCustomPriceValue=function(expr, item)
        calls[expr] = (calls[expr] or 0) + 1
        if expr == "MatPrice" then return item == "i:42" and 110 or 160 end
        assert(item == "i:11")
        return prices[expr]
    end,
}}
local function plan(changes)
    return assert(ns.Market.Plan(session, selection, controls(changes), source))
end
local across = plan()
close(across.profit, example.profit)
local chosen = across.rows[1].recipe
assert(#across.rows == 1 and chosen.guid == "a" and chosen.cost == 220 and chosen.unknownStock)
assert(chosen.unitCostDifference == 21 and chosen.priceSource == "DBMarket" and chosen.daily == 100)
assert(calls.MatPrice == 2 and calls[volume] == 1 and calls.DBMinBuyout == 1 and not calls.DBNumAuctions)
assert(plan({maxCrafts=1}).spend == 220)
other.output = 12
local original = source.api.GetCustomPriceValue
source.api.GetCustomPriceValue = function(expr, item)
    return original(expr, item == "i:12" and "i:11" or item)
end
local conflict = plan()
assert(conflict.rows[1].recipe.guid == "c" and conflict.skipped[1].reason == "conflicting recipe outputs")
other.output = 11
source.api.GetCustomPriceValue = original
assert(not ns.Market.Plan(session, selection, controls({budget=10001}), source))
assert(plan({budget=11500,sharedFunds=true}).offlineFunds)
assert(not ns.Market.Plan(session, selection, controls({budget=11501,sharedFunds=true}), source))
session.moneyPending = true
assert(not ns.Market.Plan(session, selection, controls(), source))
session.moneyPending = false
prices.DBMinBuyout = 1100
assert(plan().rows[1].recipe.priceSource == "DBMinBuyout")
prices[volume] = 9416
assert(plan({shareBps=1000}).rows[1].recipe.daily == 9.416)
prices[volume] = 0
assert(plan().skipped[1].reason == "no demand")
prices[volume] = nil
assert(plan().skipped[1].reason == "missing regional volume")
prices[volume] = 100000
source.stock = {[42]=0}
assert(plan().rows[1].recipe.guid == "c")
selection = {a={[7]=true}}
assert(plan().empty)
source.stock = nil
local skill = session.roster.a.professions[7]
skill.status = "incomplete"
assert(plan().skipped[1].reason == "incomplete" and skill.recipes[1] == saved)
skill.status = "complete"
prices.DBMinBuyout, prices.DBMarket = nil, nil
assert(plan().skipped[1].reason == "missing sale price")
prices.DBMarket = 1000
saved.max = 2
assert(plan().skipped[1].reason == "uncertain yield")
saved.min = 2
assert(plan().rows[1].recipe.unitCostDifference == -89)
saved.cooldown = 120
assert(plan().skipped[1].reason == "restricted or on cooldown")
saved.cooldown = nil
source.tradable = function() return false end
assert(plan().skipped[1].reason == "bound output")
source.tradable = function() error("unknown") end
assert(plan().skipped[1].reason == "unknown binding")
source.tradable = function() return true end
source.api.GetCustomPriceValue = function() error("not ready") end
assert(plan().skipped[1].reason == "missing MatPrice")
assert(session.roster.a.professions[7].recipes[1] == saved and saved.cost == nil and saved.details)
assert(not ns.Market.Plan(session, selection, controls()))

-- Exercise the default adapter in a sandbox without accessing the client.
local binding = 2
local env = setmetatable({
    C_AddOns = {IsAddOnLoaded = function() return true end},
    C_Item = {GetItemInfo = function() return unpack({[1]="Item", [14]=binding}, 1, 14) end},
    TSM_API = {IsCustomPriceValid=source.api.IsCustomPriceValid, GetCustomPriceValue=original,
        GetPlayerTotals=source.api.GetPlayerTotals},
}, {__index=_G})
setfenv(assert(loadfile("WoWProspect/Market.lua")), env)("WoWProspect", ns)
assert(ns.Market.Plan(session, selection, controls()).rows[1].recipe.id == 1)
binding = 1
assert(ns.Market.Plan(session, selection, controls()).skipped[1].reason == "bound output")
print(("Phase 3 passed. %d exhaustive comparisons, example %.6fc, %dms"):format(cases, example.profit, example.ms))
