-- Use TSM's public, four-value GetPlayerTotals convention. No game files.
local ns = {}
for _, name in ipairs({"Snapshots","Planner","Market","Preview"}) do
    assert(loadfile("WoWProspect/" .. name .. ".lua"))("WoWProspect", ns)
end
local controls = {shareBps=10000, budget=300, minRoiBps=0, minProfit=0, maxCrafts=100, maxMs=3000}
local s = ns.Store.Open(nil, "market", "active", "Active")
ns.Store.Money(s, 100000, 1)
s.moneyReady = true
local function recipe(id, output, yield)
    return {id=id, output=output, min=yield, max=yield, castMs=1000, details=true,
        reagents={{required=true,quantity=1,options={{item=42}}}}}
end
local axe, other = recipe(1,11,1), recipe(2,12,1)
local selection = {}
local function add(guid, recipes)
    local owner=ns.Store.Open(s.db, "market", guid, guid)
    ns.Store.Skills(owner,{[7]={name="skill"}},true,1)
    ns.Store.Recipes(owner.player.professions[7], recipes, true,1)
    selection[guid]={[7]=true}
end
add("one",{[1]=axe,[2]=other})
add("two",{[1]=axe,[3]=recipe(3,11,1)})
local reads, stock, daily, pending = {}, {0,0,0,0}, 1000000, 0
local api = {
    GetPlayerTotals=function(item)
        reads[item]=(reads[item] or 0)+1
        if item=="i:11" then return unpack(stock) end
        assert(item=="i:12")
        return 0,0,0,0
    end,
    IsCustomPriceValid=function() return true end,
    GetCustomPriceValue=function(expr,item)
        if expr=="MatPrice" then return 100 end
        if expr=="DBMinBuyout" then return item=="i:11" and 1000 or 500 end
        if expr=="DBRegionSoldPerDay * 1000" then return daily end
    end,
    CraftingQueueIterator=function()
        return function(_, i)
            if i==0 and pending>0 then return 3,"r:1","i:11",pending end
        end, {}, 0
    end,
}
local source = {api=api,tradable=function() return true end}
local function run()
    reads={}
    local plan=assert(ns.Market.Plan(s,selection,controls,source))
    ns.Preview.Compare(plan,api)
    assert(reads["i:11"]==1 and reads["i:12"]==1 and not reads["i:42"])
    local byItem={}
    for _, opt in ipairs(plan.rows) do
        assert(not byItem[opt.recipe.output])
        byItem[opt.recipe.output]=opt
    end
    return plan,byItem[11],byItem[12]
end
local base, a, b=run()
assert(a.batches==3 and not b and base.spend==300 and base.ms==3000)
stock={1,0,1,0}
local plan,a,b=run()
assert(a.batches==1 and b.batches==2 and a.originalUnits==3)
assert(a.add==1 and plan.spend==300 and plan.ms==3000 and plan.affectedOutputs==1)
assert(plan.coveredUnits==2 and a.recipe.inventory.listed==1 and a.recipe.inventory.stored==1)
assert(plan.profit==850+375*2)
local recheck=ns.Market.CheckQuotes(api,plan.checks)
assert(recheck(999)==true)
stock={0,1,0,1}
pending=1
local altPlan,a,b=run()
assert(a.batches==1 and a.pending==1 and a.add==0 and b.batches==2 and altPlan.spend==300)
stock={1,1,0,1}
local same,reason=ns.Market.CheckQuotes(api,altPlan.checks)(999)
assert(same==false and reason:find("Inventory changed"))
local covered,a,b=run()
assert(not a and b.batches==3 and covered.coveredPending==1 and covered.coveredUnits==3)
assert(ns.Preview.Report(covered):find("Fully stocked",1,true))
stock={3,4,5,6}
local surplus,a,b=run()
assert(not a and b.batches==3 and surplus.coveredUnits==3)
for _, invalid in ipairs({{}, {1,2,3}, {1,0,-1,0}, {0,0,0,0.5}}) do
    stock=invalid
    local p, first, second=run()
    assert(not first and second and p.skipped[1].reason=="TSM inventory unavailable")
end
local totals=api.GetPlayerTotals
api.GetPlayerTotals=function() error("tracking offline") end
local unknown=ns.Market.Plan(s, selection, controls, source)
assert(unknown.empty and unknown.skipped[1].reason=="TSM inventory unavailable")
api.GetPlayerTotals=totals
stock={0,0,0,0}
assert(ns.Market.CheckQuotes(api,unknown.checks)(999)==false)

-- Full batches only. A six-unit target with three owned leaves room for
-- one two-unit batch, even when both crafts have alternate owners.
selection.two=nil
axe.min, axe.max=2,2
stock={2,0,1,0}
local multi,a,b=run()
assert(a.originalUnits==6 and a.units==2 and a.batches==1 and b.batches==2)
assert(multi.spend==300 and multi.ms==3000)
axe.min, axe.max=1,1
-- Leave headroom for the other output so the third axe fits the original plan.
controls.budget,controls.maxMs,controls.maxCrafts=500,5000,3
stock={1,0,0,0}
daily=1000
local strict,a=run()
assert(a and a.batches==2)
-- Mean two. Only the second and third units can earn new receipts.
local expectedSales = 2 - 8 * math.exp(-2)
assert(math.abs(a.sold-expectedSales)<1e-8 and math.abs(a.profit-(950*expectedSales-200))<1e-8)
controls.roundUp=true
daily=800
local rounded,a=run()
assert(a.rounded and math.abs(a.sold-(2-(2+3.2+1.28)*math.exp(-1.6)))<1e-8)
controls.roundUp=false
controls.speculative,controls.stockTarget,controls.stockBps=true,2,10000
daily=1
local spec,a,b=run()
assert(a.speculative and a.batches==1 and b.batches==2 and spec.stockSpend==300)
stock={1,0,0,1}
local full,a,b=run()
assert(not a and b.batches==2 and full.stockSpend==200)
assert(pending==1 and not axe.inventory)
print("PASS: three axes less two owned, capacity reused, alt stock, queue overlap, yields, incremental sales and stock limits")
