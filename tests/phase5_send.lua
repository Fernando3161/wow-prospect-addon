-- Synthetic adapter. No installed TSM or saved data.
local ns = {}
for _, name in ipairs({"Snapshots","Market","Preview","QueueCheck"}) do
    assert(loadfile("WoWProspect/"..name..".lua"))("WoWProspect",ns)
end
local session = {guid="active", roster={}}
local rows = {}
for id=1,3 do
    local guid = id < 3 and "A" or "B"
    local player = session.roster[guid] or {name="Test"..guid, professions={}}
    session.roster[guid] = player
    player.professions[id] = {status="complete",completeAt=10, recipes={[id]={}}}
    rows[id] = {recipe={id=id,output=100+id,yield=id,materials={[10]=2},guid=guid,
        profession=id,scannedAt=10}, batches=5}
end
local plan = {rows=rows,skipped={},checks={{inventory=true,item=101,before={stored=1,listed=0}},
    {"MatPrice",10,70}}}
local counts = {[2]=2,[3]=7,[99]=9}
local writes, stock, price, fail, lost = 0,1,70
local adapter = {build="v4.15.15"}
local api = {ProspectV1=adapter,
    GetPlayerTotals=function() return stock,0,0,0 end,
    IsCustomPriceValid=function() return true end,
    GetCustomPriceValue=function() return price end,
    CraftingQueueIterator=function()
        if lost then error("unavailable") end
        local id
        return function()
            id=next(counts,id)
            if id then return id,"r:"..id,"i:"..(id+100),counts[id] end
        end
    end,
    GetCraftingQueueItemMaterials=function(_,out) out["i:10"]=2 end,
}
function adapter.inspect(id,name,output,yield)
    if name~=(id==3 and "TestB" or "TestA") or output~=100+id or yield~=id then return nil,"Mismatch" end
    return true
end
function adapter.topUp(id,name,output,yield,pending,target)
    assert(adapter.inspect(id,name,output,yield) and pending==(counts[id] or 0) and target>pending)
    if fail==id then error("simulated failure") end
    counts[id],writes=target,writes+1
    if fail=="readback" then lost=true end
    if fail=="unrelated" then counts[99]=1 end
    return target
end
local function check()
    ns.Preview.Compare(plan,api)
    plan.check=assert(assert(ns.BeginQueueCheck(plan,session.guid,api,16001,"v4.15.15",session)):Step())
    return plan.check.ready
end
local function send()
    return ns.BeginQueueSend(plan,session,api,16001,"v4.15.15")
end
assert(not send() and check() and plan.check.additions==8 and writes==0)
assert(not ns.BeginQueueSend(plan,session,api,16001,"v4.15.16"))
api.ProspectV1=nil
assert(not send())
api.ProspectV1=adapter
rows[1].recipe.output=333
assert(not check() and not send())
rows[1].recipe.output=101
rows[2].recipe.yield=4
assert(not check() and not send())
rows[2].recipe.yield=2
session.roster.A.name="Other"
assert(not check() and not send())
session.roster.A.name="TestA"
assert(check())
stock=2
assert(not send():Step())
stock,price=1,80
assert(not send():Step())
price=70
local job=send()
counts[99]=10
assert(not job:Step() and writes==0)
counts[99]=9
assert(check())
fail=2
local result=assert(send():Step())
assert(result.summary:find("Stopped at r:2") and result.summary:find("UNRESOLVED"))
assert(writes==1 and counts[1]==5 and counts[2]==2 and counts[3]==7 and counts[99]==9)
fail=nil
assert(not send() and check() and plan.check.additions==3)
local retry=send()
result=assert(retry:Step())
assert(result.title:find("3/3 verified") and not retry:Step())
assert(counts[2]==5 and counts[3]==7 and counts[99]==9 and writes==2)
assert(check() and plan.check.additions==0 and send():Step() and writes==2)
counts[2],fail=1,"unrelated"
assert(check() and send():Step().summary:find("unrelated"))
counts[2],fail=1,"readback"
assert(check() and send():Step().summary:find("UNRESOLVED"))
print("PASS: offline multi-profession top-ups, repeat, higher counts, stale plan, partial failure and readback")
