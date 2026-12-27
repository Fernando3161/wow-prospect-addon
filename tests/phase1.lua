-- Run from the repository root with Lua 5.1. No game files required.
local log, writes, reads = {}, 0, 0
local loaded = { TradeSkillMaster = "v4.15.15", TradeSkillMaster_AppHelper = "v4.15.1" }
local interface = 16001
local frame = {}
function frame:RegisterEvent(event) assert(event == "PLAYER_LOGIN") end
function frame:UnregisterEvent(event) assert(event == "PLAYER_LOGIN") end
function frame:SetScript(name, handler) assert(name == "OnEvent"); self.login = handler end

local function login(conflict)
    local env = setmetatable({
        SlashCmdList = {},
        SLASH_FLENPROSPECTOR1 = conflict and "/prospect" or nil,
        CreateFrame = function() return frame end,
        GetBuildInfo = function() return "1.60.1", "71619", "", interface end,
        C_AddOns = {
            IsAddOnLoaded = function(name) return loaded[name] ~= nil end,
            GetAddOnMetadata = function(name, key) assert(key == "Version"); return loaded[name] end,
        },
        C_TradeSkillUI = { GetAllRecipeIDs = function() return {} end, GetRecipeInfo = function() end },
        print = function(line) log[#log + 1] = line end,
    }, { __index = _G })
    env._G = env
    local namespace = {}
    for path in io.lines("WoWProspect/WoWProspect.toc") do
        path = path:gsub("\r$", "")
        if path:match("%.lua$") then
            setfenv(assert(loadfile("WoWProspect/" .. path)), env)("WoWProspect", namespace)
        end
    end
    frame:login("PLAYER_LOGIN")
    assert(env.SLASH_WOWPROSPECT1 == "/wowprospect")
    return env
end

local function check(env, input, ...)
    log = {}
    env.SlashCmdList.WOWPROSPECT(input)
    local actual = table.concat(log, "\n")
    for _, expected in ipairs({...}) do
        assert(actual:find(expected, 1, true), "Missing '" .. expected .. "' in:\n" .. actual)
    end
    assert(writes == 0, "A read-only check changed the queue")
end

local other = login(true)
assert(not other.SLASH_WOWPROSPECT2 and other.SLASH_FLENPROSPECTOR1 == "/prospect")
assert(log[1]:find("/wowprospect", 1, true))
local env = login(false)
assert(env.SLASH_WOWPROSPECT2 == "/prospect")
check(env, "diag", "TSM API unavailable")
local api = {
    SetNumQueued = function() writes = writes + 1 end,
    CraftingQueueIterator = function()
        return function(_, index)
            if index == 0 then return 3, "r:42", "i:123", 5 end
        end, {}, 0
    end,
    GetCraftingQueueItemMaterials = function(recipe, out)
        assert(recipe == "r:42")
        out["i:11"], out["i:10"] = 2, 1
    end,
    IsCustomPriceValid = function() return true end,
    GetCustomPriceValue = function(key, item)
        reads = reads + 1
        local prices = { Crafting = 220, MatPrice = 240, DBMinBuyout = 500, DBMarket = 520,
            ["DBRegionSoldPerDay * 1000"] = 375 }
        if item == "i:123" then return prices[key] end
    end,
}
env.TSM_API = api
env.C_TradeSkillUI.GetAllRecipeIDs = function() return {42, 43} end
env.C_TradeSkillUI.GetRecipeInfo = function(id) return { learned = id == 42 } end
check(env, "diag", "Interface 16001", "v4.15.15", "v4.15.1", "at login: no IDs", "1 learned in first 2",
    "Queue writes BLOCKED", "Unverified TSM queue API: SetNumQueued", "r:42 -> i:123 x5 batches",
    "per batch: i:10 x1, i:11 x2", "Crafting 220c", "DBMinBuyout 500c", "per house: 0.375")
assert(reads == 5)
check(env, " 456 ", "Item i:456", "no value", "Check the Desktop App")
check(env, "send", "Usage:")
check(env, "0", "Usage:")
assert(reads == 10)
env.C_TradeSkillUI.IsTradeSkillLinked = function() return true end
api.CraftingQueueIterator = function() return function() end end
check(env, "diag", "skipped another profession source", "Queue empty", "Item i:6338")
env.C_TradeSkillUI.IsTradeSkillLinked = nil
env.C_TradeSkillUI.GetAllRecipeIDs = function() error("not ready") end
api.CraftingQueueIterator = function() error("unavailable") end
api.GetCustomPriceValue = function() error("unavailable") end
check(env, "diag", "recipe data unavailable", "Queue read unavailable", "Crafting API unavailable")
loaded.TradeSkillMaster_AppHelper = nil
check(env, "diag", "Enable TradeSkillMaster_AppHelper")
loaded.TradeSkillMaster = nil
check(env, "diag", "Enable TradeSkillMaster and TradeSkillMaster_AppHelper")
interface = 1
check(env, "diag", "Expected Forever interface 16001")
print("PASS: login, slash aliases, recipe visibility, TSM prices, queue reads, failures and zero writes")
