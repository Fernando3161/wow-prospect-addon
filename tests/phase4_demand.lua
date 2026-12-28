-- Low-volume planning, including the difference between a forecast and a full sale.
local ns = {}
for _, file in ipairs({"Planner", "Preview"}) do
    assert(loadfile("WoWProspect/" .. file .. ".lua"))("WoWProspect", ns)
end
local function recipe(id, daily, cost, price)
    return {guid="a", profession=1, id=id, output=id+10, daily=daily, cost=cost, price=price,
        yield=1, castMs=10000, materials={[42]=1}}
end
local mace = recipe(1,0.8,10000,30000)
local function solve(changes, rows, available, limits)
    local c = {budget=50000, shareBps=1000, minRoiBps=1500, minProfit=100, maxCrafts=100,
        maxMs=60000, speculative=true, stockTarget=1, stockBps=2000}
    for k,v in pairs(changes) do c[k]=v end
    return assert(ns.Planner.Solve(rows or {mace},c,available,limits))
end
local function close(a,b) assert(math.abs(a-b)<1e-7) end
assert(solve({speculative=false}).empty)
local longer = solve({days=7,speculative=false})
assert(#longer.rows==1 and longer.hours==168 and longer.stockSpend==0)
local expected = (1-math.exp(-0.16))*28500-10000
local rounded = solve({roundUp=true,speculative=false})
assert(rounded.rows[1].rounded and not rounded.rows[1].speculative)
close(rounded.profit, expected)
local stocked = solve({})
local choice = stocked.rows[1]
assert(choice.speculative and choice.batches==1 and stocked.stockSpend==10000)
assert(choice.fullProfit==18500 and stocked.remaining==40000 and stocked.approximate)
close(choice.mean,0.16)
close(stocked.profit,expected)
assert(ns.Preview.Money(stocked.profit):find("^-"))
assert(solve({budget=49999}).skipped[1].reason=="speculative budget")
assert(solve({stockBps=0}).empty)
assert(solve({shareBps=0,roundUp=true}).empty)
assert(solve({roundUp=true},{recipe(1,0,10000,30000)}).empty)
assert(solve({minProfit=18500,minRoiBps=18500}).spend==10000)
assert(solve({minProfit=18501}).empty and solve({minRoiBps=18501}).empty)
assert(solve({stockTarget=3,maxCrafts=2,stockBps=10000}).stockSpend==20000)
assert(solve({stockTarget=3,maxMs=10000,stockBps=10000}).stockSpend==10000)
assert(solve({stockTarget=3,maxMs=9999}).empty)
local alt=recipe(1,0.8,10000,30000)
alt.guid="b"
local variant=recipe(2,0.8,11000,30000)
variant.output=mace.output
local one=solve({stockBps=10000},{alt,variant,mace})
assert(#one.rows==1 and one.rows[1].recipe==mace and one.stockSpend==10000)
local regular=recipe(3,100,10000,30000)
local known={[42]=2}
local mix=solve({},{mace,regular},known)
assert(#mix.rows==2 and mix.spend==20000 and mix.ms==20000 and known[42]==2)
local timed=solve({maxMs=10000},{regular,mace})
assert(timed.ms==10000 and timed.spend==10000)
local capped=solve({stockBps=10000,budget=10000},{mace,regular})
assert(capped.remaining==0 and #capped.rows==1)
local fraction=solve({budget=50001,stockTarget=2,stockBps=3999})
assert(fraction.stockSpend==10000)
local twin=recipe(4,0.8,10000,30000)
local diverse=solve({stockTarget=3,stockBps=4000},{mace,twin})
assert(diverse.stockCount==2 and diverse.stockSpend==20000)
local tied = {}
for i=1,100 do tied[i]=recipe(i,0.8,10000,30000) end
local large=solve({stockBps=10000},tied)
assert(large.stockCount==5 and large.rows[1].recipe.id==1 and large.rows[5].recipe.id==5)
local bounded=solve({stockTarget=10,stockBps=10000},{mace},nil,{units=2})
assert(bounded.limits.units and bounded.stockSpend==10000)
local batch=recipe(5,0.8,10000,15000)
batch.yield=2
local multiple=solve({},{batch})
assert(multiple.rows[1].units==2 and multiple.rows[1].fullProfit==18500)
assert(solve({roundUp=true},{mace}).stockCount==0)
assert(solve({roundUp=true},{recipe(6,5,10000,30000)}).rows[1].rounded==false)
print(("PASS: demand modes, budgets, time, ownership and stock. Mace forecast %.2fc, full sale %.2fc"):format(
    stocked.profit,choice.fullProfit))
