-- Lua 5.1. Drive the real slash command and frame callbacks with synthetic data.
local ns, env, frames, buttons = {}, {}, {}, {}
local function noop() end
local function widget(kind, name)
    local w = {scripts={}, enabled=true, shown=true, text="", kind=kind}
    function w:SetScript(key, fn) self.scripts[key] = fn end
    function w:RegisterEvent(event) self.event=event end
    function w:UnregisterEvent() self.event=nil end
    function w:CreateFontString() return widget("FontString") end
    function w:CreateTexture() return widget("Texture") end
    function w:GetHighlightTexture() return widget("Texture") end
    function w:SetText(value) self.text=value end
    function w:GetText() return self.text end
    function w:GetFrameLevel() return 1 end
    function w:SetFrameStrata(value) self.strata=value end
    function w:SetToplevel(value) self.topLevel=value end
    function w:Raise() self.raised=true end
    function w:IsEnabled() return self.enabled end
    function w:SetEnabled(value) self.enabled=value end
    function w:Disable() self.enabled=false end
    function w:Show() self.shown=true end
    function w:Hide()
        self.shown=false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function w:IsShown() return self.shown end
    function w:Click()
        assert(self.enabled and self.shown and self.scripts.OnClick, self.text)
        self.scripts.OnClick(self)
    end
    function w:edit(value)
        self:SetText(value)
        self.scripts.OnTextChanged(self, true)
    end
    if kind == "Button" then buttons[#buttons+1] = w end
    if name then env[name] = w end
    frames[#frames+1] = w
    return setmetatable(w, {__index=function(_,k)
        if k:match("^Set") or k:match("^Enable") or k:match("^Register") or
            k:match("^Clear") or k:match("^Highlight") then return noop end
    end})
end
local function button(text)
    for _, b in ipairs(buttons) do if b.text == text then return b end end
    error("Missing button " .. text)
end
local calls, writes, reads, pending, price, volume = 0, 0, 0, 1, 1000, 100000
local bag, auction = 0, 0
local api = {
    GetPlayerTotals=function() return bag,0,0,auction end,
    IsCustomPriceValid=function() return true end,
    GetCustomPriceValue=function(key)
        calls = calls + 1
        return ({MatPrice=110, DBMinBuyout=price, Crafting=220, ["DBRegionSoldPerDay * 1000"]=volume})[key]
    end,
    CraftingQueueIterator=function()
        reads = reads + 1
        return function(_, i)
            if i == 0 then return 3, "r:99", "i:101", pending end
            if i == 3 then return 6, "r:222", "i:777", 7 end
        end, {}, 0
    end,
    SetNumQueued=function() writes = writes+1 end,
}
local now = 2000000
setmetatable(env, {__index=_G})
env._G, env.UISpecialFrames, env.SlashCmdList = env, {}, {}
env.UIParent = {GetWidth=function() return 960 end, GetHeight=function() return 640 end}
env.C_AddOns = {IsAddOnLoaded=function() return true end, GetAddOnMetadata=function() return "test" end}
env.TSM_API, env.CreateFrame = api, widget
env.C_Item = {GetItemInfo=function() return unpack({[1]="Output", [14]=2},1,14) end}
env.date, env.time = os.date, function() return now end
env.C_TradeSkillUI = {GetAllRecipeIDs=function() return {} end, GetRecipeInfo=noop}
for file in io.lines("WoWProspect/WoWProspect.toc") do
    file = file:gsub("\r$", "")
    if file:match("%.lua$") then
        setfenv(assert(loadfile("WoWProspect/" .. file)), env)("WoWProspect", ns)
    end
end
local s = ns.Store.Open(nil, "test", "active", "Active")
ns.session, s.moneyReady = s, true
ns.Store.Money(s, 10000, now)
local alt = ns.Store.Open(s.db, "test", "offline", "Offline")
ns.Store.Money(alt, 500, now-90000)
local function addSkill(id, recipe)
    local p = {id=id, name="Skill" .. id, level=30, max=75}
    alt.player.professions[id] = p
    ns.Store.Recipes(p, {[recipe]={name="Example " .. recipe, id=recipe, output=recipe+2, min=1, max=1,
        castMs=20000, details=true, reagents={{required=true, quantity=2, options={{item=42}}}}}}, true, now-90000)
end
addSkill(7,99)
local function dump(t)
    local fields = {}
    for _, k in ipairs(ns.Store.Keys(t)) do
        fields[#fields+1] = tostring(k) .. "=" .. (type(t[k])=="table" and dump(t[k]) or tostring(t[k]))
    end
    return "{" .. table.concat(fields,",") .. "}"
end
local before = dump(s.db.markets)
for _, f in ipairs(frames) do
    if f.event == "PLAYER_LOGIN" then f.scripts.OnEvent(f, "PLAYER_LOGIN") end
end
assert(env.SLASH_WOWPROSPECT2 == "/prospect")
local run = env.SlashCmdList.WOWPROSPECT
run("")
local ui = env.WoWProspectPlanner
local function tick(seconds) ui.scripts.OnUpdate(ui, seconds or 0.02) end
local function calculate() ui.calculate:Click(); tick() end
local function contains(f, text)
    assert(f.text:find(text, 1, true), f.text .. " missing " .. text)
end
assert(ui:IsShown() and ui.fields.budget.text=="1g" and ui.selected==0)
assert(ui.topLevel and ui.raised and ui.strata=="MEDIUM")
assert(calls==0 and reads==0 and not button("Send to TSM").enabled)
calculate()
contains(ui.status, "Select")
ui.owners[2]:Click()
contains(ui.selection, "24h")
contains(ui.owners[2].funds, "Last known")
local fields = ui.fields
for _, item in ipairs(ns.Preview.fields) do fields[item[1]]:edit(item[3]) end
for _, bad in ipairs({"", "-2g", "1.5c", "4sss", "g", "1g1g", "1,23.4", "1e9", "2g"}) do
    fields.budget:edit(bad)
    calculate()
    contains(fields.budget.caption, "|cffff917c")
end
assert(calls==0 and reads==0)
fields.budget:edit("1g")
fields.minProfit:edit("0.01g")
fields.shareBps:edit("1.00%")
calculate()
contains(ui.metrics[1], "4s 40c")
contains(ui.metrics[2], "95s 60c")
contains(ui.metrics[3], "9s 46c")
contains(ui.metrics[4], "214.94%")
contains(ui.metrics[5], "0m 40s")
contains(ui.lines[1].cols[1], "2 / 2")
contains(ui.lines[1].cols[4], "1 / +1")
contains(ui.lines[1].detail, "DBMinBuyout")
assert(ui.lines[1].tip:find("945.73c",1,true))
ui.copy:Click()
assert(ui.report:IsShown())
local copied
for _, f in ipairs(frames) do
    if f.original then copied=f.original end
end
assert(copied and copied:find("945.73c",1,true) and not copied:find("Offline"))
assert(not copied:find("10000") and not copied:find("9560") and not copied:find("Active"))
button("Back"):Click()
assert(not ui.report:IsShown())
-- Checking is separate from preview and from the disabled send action.
local lookups = 0
env.GetBuildInfo = function() return "1.60.1", "71619", "", 16001 end
env.C_AddOns.GetAddOnMetadata = function() return "v4.15.15" end
api.GetCraftingQueueItemMaterials = function(recipe, out)
    lookups = lookups+1
    assert(recipe=="r:99")
    out["i:42"]=2
end
ui.check:Click()
tick()
assert(lookups==1 and ui.report:IsShown() and not button("Send to TSM").enabled)
assert(ui.lines[1].tip:find("Queued output and materials match", 1, true))
button("Back"):Click()
-- A private build needs an explicit check, followed by a separate send.
local applied = 0
api.ProspectV1 = {build="v4.15.15",
    inspect=function(id,owner,item,yield)
        return id==99 and owner=="Offline" and item==101 and yield==1
    end,
    topUp=function(id,owner,item,yield,expected,target)
        assert(id==99 and expected==1 and target==2)
        applied,pending=applied+1,target
        return pending
    end}
ui.check:Click()
tick()
assert(ui.send.enabled and applied==0)
button("Back"):Click()
ui.send:Click()
assert(not ui.send.enabled)
tick()
assert(applied==1 and pending==2 and ui.report:IsShown())
contains(ui.status,"1/1 verified")
button("Back"):Click()
calculate()
ui.check:Click()
tick()
assert(not ui.send.enabled and applied==1)
button("Back"):Click()
assert(lookups==4)
api.ProspectV1,pending=nil,1
calculate()
-- A bag update and an alt auction exhaust this two-unit target.
bag, auction = 1, 1
tick(11)
contains(ui.status, "Inventory changed")
calculate()
contains(ui.advice, "covers 2 units")
contains(ui.advice, "Review 1")
ui.excluded:Click()
contains(ui.lines[1].reason, "inventory covers target")
assert(ui.lines[1].tip:find("Bags, bank, mail 1",1,true) and ui.lines[1].tip:find("AH 1",1,true))
assert(ui.lines[1].tip:find("Already queued",1,true))
auction = 0
calculate()
contains(ui.lines[1].detail, "Owned 1")
contains(ui.lines[1].cols[1], "1 / 1")
contains(ui.lines[1].cols[4], "1 / +0")
bag = 0
fields.shareBps:edit("0,5")
assert(not ui.lines[1]:IsShown())
calculate()
contains(ui.lines[1].cols[1], "1 / 1")
-- Demand and stocking controls use the same pricing path as the strict plan.
volume = 800
fields.days:edit("0")
calculate()
contains(fields.days.caption, "|cffff917c")
fields.days:edit("7")
calculate()
contains(ui.empty, "No eligible")
ui.excluded:Click()
assert(ui.lines[1].tip:find("Chance of at least one sale",1,true))
ui.roundUp:Click()
calculate()
contains(ui.lines[1].detail, "ROUNDED")
contains(ui.metrics[3], "-")
assert(ui.lines[1].tip:find("0.02800 units",1,true))
ui.roundUp:Click()
ui.speculative:Click()
fields.stockBps:edit("101")
calculate()
contains(fields.stockBps.caption, "|cffff917c")
fields.stockBps:edit("20%")
fields.stockTarget:edit("1.2")
calculate()
contains(fields.stockTarget.caption, "|cffff917c")
fields.stockTarget:edit("2")
calculate()
contains(ui.status, "1 speculative")
contains(ui.lines[1].detail, "SPECULATIVE")
contains(ui.lines[1].cols[1], "2 / 2")
contains(ui.lines[1].cols[4], "1 / +1")
assert(ui.lines[1].tip:find("If all sell",1,true))
ui.copy:Click()
for _, f in ipairs(frames) do
    if f.original then
        assert(f.original:find("440c stock spend",1,true) and f.original:find("7 days",1,true))
    end
end
button("Back"):Click()
volume = nil
calculate()
contains(ui.empty, "No eligible")
volume = 100000
ui.speculative:Click()
fields.days:edit("2")
calculate()
pending = 3
tick(11)
contains(ui.status, "Queue changed")
calculate()
contains(ui.lines[1].cols[4], "3 / +0")
price = 1100
tick(11)
contains(ui.status, "Prices changed")
fields.budget:edit("1g 5s")
ui.shared:Click()
calculate()
contains(ui.status, "Uses offline gold")
volume = nil
calculate()
contains(ui.empty, "No eligible")
ui.excluded:Click()
contains(ui.lines[1].reason, "missing regional volume")
volume = 100000
calculate()
assert(ui.lines[1]:IsShown())
ns.RefreshViewer()
assert(not ui.lines[1]:IsShown())
contains(ui.status, "refreshed")
ui.owners[2]:Click()
assert(ui.selected==0 and dump(s.db.markets)==before)
run("")
assert(not ui:IsShown() and writes==0 and pending==3)
print("PASS: offline selection, six fields, stale data, exact totals, shared funds, queue reads and invalidation")

for i=8,25 do addSkill(i,100+i) end
run("")
ui.owners[1].scripts.OnMouseWheel(ui.owners[1],-1)
contains(ui.rosterPager.text, "2 / 3")
button("All"):Click()
assert(ui.selected==19)
calculate()
contains(ui.status, "Pricing 10 / 19")
ui.calculate:Click()
tick()
assert(not ui.lines[1]:IsShown())
calculate()
tick()
assert(ui.lines[1]:IsShown())
assert(lookups==4)
ui.check:Click()
tick()
assert(lookups==12 and not ui.check.enabled)
pending = pending + 1
for _=1,3 do tick() end
contains(ui.status, "Queue changed")
assert(not ui.report:IsShown() and not ui.lines[1]:IsShown())
calculate()
tick()
ui.lines[1].scripts.OnMouseWheel(ui.lines[1],-1)
contains(ui.planPager.text, "2 /")
button("Clear"):Click()
assert(ui.selected==0 and not ui.lines[1]:IsShown())
button("Snapshots & reports"):Click()
assert(ns.ViewerShown() and not ui:IsShown())
local viewer = env.WoWProspectViewer
assert(viewer.topLevel and viewer.raised and viewer.strata=="MEDIUM")
button("Planner"):Click()
assert(ui:IsShown() and not ns.ViewerShown())
button("All"):Click()
calculate()
run("")
local stopped = calls
run("")
tick()
assert(stopped==calls and not ui.lines[1]:IsShown())
local choice = {recipe={id=99,output=101},batches=2}
local plan = {rows={choice},skipped={}}
ns.Preview.Compare(plan, {CraftingQueueIterator=function() error("unavailable") end})
assert(plan.queueUnknown and not choice.pending)
ns.Preview.Compare(plan, {CraftingQueueIterator=function()
    return function(_,i) if i==0 then return 3,"r:99","i:999",3 end end, {}, 0
end})
assert(plan.queueUnknown and not choice.add)
assert(writes==0)
print("PASS: multi-page roster, progress, cancellation, snapshot navigation, unknown queue counts and zero writes")

-- Save on logout without calculating. A fresh panel has no session-local
-- selection or preview and can only recover settings via the shared DB.
local expected = {shareBps="0,75%",budget="50s",minRoiBps="18%",minProfit="2s",
    maxCrafts="47",maxMs="33.5",days="4",stockTarget="3",stockBps="25%"}
for key,text in pairs(expected) do ui.fields[key]:edit(text) end
if not ui.roundUp.text:find("[x]",1,true) then ui.roundUp:Click() end
if not ui.speculative.text:find("[x]",1,true) then ui.speculative:Click() end
if not ui.shared.text:find("[x]",1,true) then ui.shared:Click() end
ui.scripts.OnEvent(ui,"PLAYER_LOGOUT")
local function reopen(db,guid,copper)
    ns.session=assert(ns.Store.Open(db,"other market",guid,guid))
    ns.session.moneyReady=true
    ns.Store.Money(ns.session,copper,now)
    setfenv(assert(loadfile("WoWProspect/Panel.lua")),env)("WoWProspect",ns)
    run("")
    ui=env.WoWProspectPlanner
    assert(ui.selected==0 and not ui.send.enabled and not ui.lines[1]:IsShown())
end
reopen(s.db,"Alt",30000)
for key,text in pairs(expected) do assert(ui.fields[key].text==text,key) end
for _,switch in ipairs({ui.roundUp,ui.speculative,ui.shared}) do contains(switch,"[x]") end
ui.fields.shareBps:edit("101%")
ui.fields.maxCrafts:edit("0")
ui.fields.maxMs:edit("")
ui.fields.budget:edit("")
ui.roundUp:Click()
ui.speculative:Click()
ui.shared:Click()
run("")
assert(not s.db.plannerSettings.budget)
reopen(s.db,"Another",40000)
assert(ui.fields.shareBps.text=="0,75%" and ui.fields.maxCrafts.text=="47")
assert(ui.fields.maxMs.text=="" and ui.fields.budget.text=="4g")
for _,switch in ipairs({ui.roundUp,ui.speculative,ui.shared}) do contains(switch,"[ ]") end
run("")
assert(not s.db.plannerSettings.budget)
s.db.plannerSettings.days={}
reopen(s.db,"Alt",30000)
assert(ui.fields.days.text=="2" and ui.fields.budget.text=="3g")
assert(writes==0)
print("PASS: ordinary window stacking flags, account settings, invalid input, automatic and manual budgets")
