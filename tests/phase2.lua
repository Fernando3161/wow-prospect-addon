-- Lua 5.1, from the repository root. Simulate login sessions and delayed game events.
local db, now = nil, 1000000
local function login(guid, slots, faction, options)
    local frames, timers, buttons, ns = {}, {}, {}, {}
    local function noop() end
    local function widget()
        local w = { events = {}, scripts = {} }
        function w:RegisterEvent(e) self.events[e] = true end
        function w:UnregisterEvent(e) self.events[e] = nil end
        function w:SetScript(e, fn) self.scripts[e] = fn end
        function w:SetText(value) self.text = value end
        function w:Show() self.shown = true end
        function w:Raise() self.raised = true end
        function w:Hide() self.shown = false end
        function w:IsShown() return self.shown end
        function w:CreateFontString() return widget() end
        return setmetatable(w, {__index = function(_, k)
            if k:match("^Set") or k:match("^Enable") or k:match("^Register") or
                k:match("^Clear") or k == "HighlightText" then return noop end
        end})
    end
    local game = { slots = slots, money = 123456, recipes = {}, ids = {}, base = 10 }
    local trade = {
        IsTradeSkillLinked = function() return game.linked or false end,
        IsTradeSkillGuild = function() return false end,
        IsNPCCrafting = function() return false end,
        IsDataSourceChanging = function() return false end,
        IsTradeSkillReady = function() return true end,
        GetBaseProfessionInfo = function() return { professionID = game.base } end,
        GetAllRecipeIDs = function() return game.ids end,
        GetRecipeInfo = function(id) return game.recipes[id] end,
        GetProfessionInfoByRecipeID = function(id) return { professionID = game.recipes[id].owner } end,
        GetRecipeSchematic = function(id)
            if game.incomplete then return end
            return { outputItemID = id + 900, quantityMin = 2, quantityMax = 4,
                reagentSlotSchematics = {{ required = true, quantityRequired = 6,
                    reagents = {{itemID = 81}, {itemID = 82}} }} }
        end,
    }
    local env = setmetatable({
        WoWProspectDB = db, SlashCmdList = {}, UISpecialFrames = {},
        GetBuildInfo = function() return "1.60.1", "71619", "", 16001 end,
        GetCurrentRegion = function() return 3 end, GetRealmName = function() return "Test" end,
        UnitGUID = function() return guid end, UnitName = function() return "Private" .. guid end,
        UnitFactionGroup = function() return faction or "TestFaction" end,
        GetMoney = function() return game.money end, time = function() return now end, date = os.date,
        GetProfessions = function() return unpack(game.slots, 1, 6) end,
        GetProfessionInfo = function(id)
            if id ~= 99 then return "Skill" .. id, nil, 50, 300, nil, nil, id end
        end,
        C_Spell = {GetSpellInfo = function() return {castTime = 1200} end},
        C_TradeSkillUI = trade, C_AddOns = {IsAddOnLoaded = function() return false end},
        C_Timer = {After = function(delay, fn) timers[#timers + 1] = {now + delay, fn} end},
        CreateFrame = function(kind)
            local w = widget()
            frames[#frames + 1] = w
            if kind == "EditBox" then game.box = w end
            if kind == "Button" then buttons[#buttons + 1] = w end
            return w
        end,
    }, {__index = _G})
    env._G = env
    function game.fire(event)
        for _, f in ipairs(frames) do
            if f.events[event] then f.scripts.OnEvent(f, event) end
        end
    end
    function game.drain(once)
        local n = 0
        while #timers > 0 do
            table.sort(timers, function(a,b) return a[1] < b[1] end)
            local t = table.remove(timers, 1)
            now = t[1]
            t[2]()
            n = n + 1
            assert(n < 200, "unbounded timer loop")
            if once then return end
        end
    end
    function game.learn(id, owner)
        game.ids[#game.ids + 1] = id
        game.recipes[id] = { learned = true, name = "Test" .. id, owner = owner }
    end
    for path in io.lines("WoWProspect/WoWProspect.toc") do
        path = path:gsub("\r$", "")
        if path:match("%.lua$") then
            setfenv(assert(loadfile("WoWProspect/" .. path)), env)("WoWProspect", ns)
        end
    end
    game.chat = {}
    env.print = function(s) game.chat[#game.chat + 1] = s end
    for k,v in pairs(options or {}) do env[k] = v end
    game.fire("PLAYER_LOGIN")
    db = env.WoWProspectDB
    game.ns, game.buttons, game.run = ns, buttons, env.SlashCmdList.WOWPROSPECT
    game.player = ns.session and ns.session.player
    return game
end

local a = login("A", {[1]=10, [5]=20})
for id = 1, 508 do a.learn(id, 10) end
a.drain()
local p = a.player.professions[10]
assert(p.status == "incomplete" and #a.ns.Store.Keys(p.recipes) == 508)
assert(a.player.professions[20].status == "unscanned")
a.fire("TRADE_SKILL_SHOW")
a.drain()
assert(p.status == "complete" and p.recipes[508].castMs == 1200)
assert(p.recipes[1].reagents[1].options[2].item == 82 and p.recipes[1].max == 4)
local stamp = p.completeAt
a.money = 777777
a.fire("PLAYER_MONEY")
assert(a.player.copper == 777777 and p.completeAt == stamp)
a.ids = {1}
a.incomplete = true
a.fire("TRADE_SKILL_LIST_UPDATE")
a.drain()
assert(p.status == "incomplete" and p.completeAt == stamp and p.recipes[508] and p.recipes[1].details)
a.incomplete = false
a.learn(999, 10)
a.fire("NEW_RECIPE_LEARNED")
a.drain()
assert(p.recipes[999] and p.recipes[508])
a.linked = true
a.learn(1000, 10)
a.fire("TRADE_SKILL_SHOW")
a.drain()
assert(not p.recipes[1000])
a.linked = false
a.fire("TRADE_SKILL_LIST_UPDATE")
for id = 1001, 1100 do a.learn(id, 10) end
a.drain(true)
a.base, a.ids = 20, {2000}
a.recipes[2000] = { learned = false, owner = 20 }
a.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
a.drain()
assert(not p.recipes[1000] and a.player.professions[20].status == "empty")
a.slots = {10,99}
a.fire("SKILL_LINES_CHANGED")
a.drain()
assert(a.player.professions[20] and a.player.status == "incomplete")

local b = login("B", {10})
b.learn(1, 10)
b.drain()
assert(b.player.professions[10].recipes[1] ~= p.recipes[1])
assert(b.player.copper == 123456 and a.player.copper == 777777)
b.run("snapshots")
assert(b.box.text:find("Test1", 1, true))
b.buttons[3].scripts.OnClick()
assert(b.box.text:find("Test508", 1, true))
b.buttons[6].scripts.OnClick()
assert(b.box.text:find("Saved recipe IDs:", 1, true) and not b.box.text:find("Private"))
assert(not b.box.text:find("777777") and not b.box.text:find("123456"))
b.buttons[6].scripts.OnClick()
b.buttons[5].scripts.OnClick()
assert(b.box.text:find("No learned recipes", 1, true))
local c = login("C", {})
c.drain()
assert(c.player.status == "empty" and #c.ns.Store.Keys(c.ns.session.roster) == 3)
c.slots = {10,20}
c.fire("SKILL_LINES_CHANGED")
c.drain()
assert(c.player.professions[20])
c.slots = {10}
c.fire("SKILL_LINES_CHANGED")
c.drain()
assert(not c.player.professions[20] and c.player.professions[10])
local again = login("A", {})
again.drain()
assert(again.player.professions[10].recipes[508] and again.player.status == "incomplete")
local other = login("A", {}, "OtherFaction")
other.drain()
assert(#other.ns.Store.Keys(other.ns.session.roster) == 1 and not next(other.player.professions))
assert(not other.ns.Store.Open({version = 2}, "scope", "D", "Name"))
local realm = ""
local delayed = login("D", {}, nil, {GetRealmName = function() return realm end})
assert(not delayed.ns.session)
delayed.run("snapshots")
assert(delayed.box.text:find("refresh") and #delayed.chat == 0)
delayed.run("version")
assert(delayed.chat[1]:find("Waiting for realm", 1, true))
realm = "Test"
delayed.drain()
assert(delayed.ns.session and delayed.box.text:find("no professions", 1, true))
local fallback = login("E", {}, nil, {
    GetRealmName = function() return "" end,
    Enum = {GameRule = {HardcoreRuleset=1, RPRuleset=2, PvPRuleset=3}},
    C_GameRules = {IsGameRuleActive = function(rule) return rule == 3 end},
})
fallback.drain()
assert(fallback.ns.session.scope == "Forever / 3 / PvP / TestFaction")
fallback.run("snapshots")
assert(fallback.box.text:find("no professions", 1, true) and #fallback.chat == 0)
local late = login("F", {}, nil, {GetRealmName = function() return "" end})
late.drain()
assert(not late.ns.session)
late.run("snapshots")
assert(late.box and #late.chat == 0)
-- A transient zero must not replace the previous session's gold on login,
-- a short session ending before the first retry, or a stale timer callback.
local previous = a.player.copper
local previousAt = a.player.moneyAt
local amount = 0
local function purse() return amount end
local delayedGold = login("A", {10,20}, nil, {GetMoney=purse})
assert(delayedGold.player.copper == previous and delayedGold.player.moneyAt == previousAt)
assert(delayedGold.ns.session.moneyPending)
delayedGold.fire("PLAYER_LOGOUT")
delayedGold.drain()
assert(delayedGold.player.copper == previous and delayedGold.player.moneyAt == previousAt)
local retry = login("A", {10,20}, nil, {GetMoney=purse})
retry.fire("PLAYER_ENTERING_WORLD")
amount = 43210
retry.drain()
assert(retry.player.copper == 43210 and retry.player.moneyConfirmed)
assert(not retry.ns.session.moneyPending)
amount = 0
retry.fire("PLAYER_MONEY")
assert(retry.player.copper == 43210)
amount = 76543
retry.fire("PLAYER_MONEY")
retry.drain()
assert(retry.player.copper == 76543)
amount = 0
retry.fire("PLAYER_LOGOUT")
assert(retry.player.copper == 76543)
local empty = login("A", {10,20}, nil, {GetMoney=purse})
assert(empty.player.copper == 76543)
empty.drain()
assert(empty.player.copper == 0 and empty.player.moneyConfirmed and not empty.ns.session.moneyPending)
assert(b.player.copper == 123456)
amount = 100
empty.fire("PLAYER_MONEY")
amount = 0
empty.fire("PLAYER_MONEY")
empty.drain()
assert(empty.player.copper == 0)
print("PASS: delayed gold, short login, logout, stale timers, confirmed empty purse and alt isolation")
print("PASS: delayed login, blank realm, Forever ruleset, panel without recipes or session")
print("PASS: 508 recipes, ownership, empty and partial scans, cancellation, money, reload, roster and viewer")
