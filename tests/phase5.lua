-- Read-only identification checks. No simulated write counts as a live pass.
local ns = {}
for _, name in ipairs({"Snapshots", "Preview", "QueueCheck"}) do
    assert(loadfile("WoWProspect/" .. name .. ".lua"))("WoWProspect", ns)
end
local rows, lookups, writes = {}, 0, 0
local api = {
    CraftingQueueIterator=function()
        return function(_,i)
            local row=rows[i+1]
            if row then return i+1, unpack(row) end
        end, {}, 0
    end,
    GetCraftingQueueItemMaterials=function(key, result)
        lookups=lookups+1
        assert(key=="r:3753")
        result["i:2318"],result["i:2320"]=6,1
    end,
    SetNumQueued=function() writes=writes+1 end,
    AdjustNumQueued=function() writes=writes+1 end,
}
local choice={recipe={id=3753,output=4237,guid="hidden",materials={[2318]=6,[2320]=1}},batches=2}
local plan={rows={choice},skipped={}}
local function begin()
    ns.Preview.Compare(plan,api)
    return ns.BeginQueueCheck(plan,"active",api,16001,"v4.15.15")
end
local function check(text)
    local result=assert(assert(begin()):Step())
    assert(result.summary:find(text,1,true),result.summary)
    assert(not result.summary:find("hidden") and result.summary:find("1 offline",1,true))
    assert(writes==0)
    return result
end
check("Absent, materials match, output unverified")
assert(lookups==1 and choice.pending==0)
rows={{"r:3753","i:4237",1},{"r:123","i:999",7}}
check("Queued output and materials match")
assert(choice.add==1 and rows[2][3]==7)
rows[1][2]="i:111"
check("Output mismatch")
rows[1][1]="r:3753:q2"
check("Ambiguous TSM recipe")
rows[1]={"r:3753","i:4237",2}
choice.batches=10000
check("Target outside")
assert(lookups==2)
choice.batches=9999
check("Queued output and materials match")
local job=begin()
rows[2][3]=8
local result,err=job:Step()
assert(not result and err:find("changed"))
assert(not ns.BeginQueueCheck(plan,"active",api,16001,"v4.15.15"))
assert(not ns.BeginQueueCheck(plan,"active",api,16001,"v4.15.16"))
assert(not ns.BeginQueueCheck(plan,"active",api,16002,"v4.15.15"))
choice.recipe.materials[2318]=7
check("Material mismatch")
choice.recipe.materials[2318]=nil
check("Extra TSM materials")
api.GetCraftingQueueItemMaterials=function() end
check("No TSM materials returned")
api.GetCraftingQueueItemMaterials=function() error("unavailable") end
check("Material lookup failed")
api.CraftingQueueIterator=function() error("unavailable") end
assert(not begin() and writes==0)
print("PASS: queued and absent materials, ambiguous or stale queue, counts, API failures, zero writes")
