local _, Prospect = ...

-- A sample can prove visibility, never the completeness of a character's recipes.
local function sampleRecipes(trade)
    if not trade or not trade.GetAllRecipeIDs or not trade.GetRecipeInfo then
        return "recipe API unavailable"
    end
    if (trade.IsTradeSkillLinked and trade.IsTradeSkillLinked())
        or (trade.IsTradeSkillGuild and trade.IsTradeSkillGuild())
        or (trade.IsNPCCrafting and trade.IsNPCCrafting()) then
        return "skipped another profession source"
    end
    local ids = trade.GetAllRecipeIDs()
    if not ids or #ids == 0 then
        return "no IDs visible (inconclusive)"
    end
    local limit, learned, example = math.min(#ids, 100), 0
    for i = 1, limit do
        local info = trade.GetRecipeInfo(ids[i])
        if info and info.learned and not info.isDummyRecipe and not info.isRecraft then
            learned = learned + 1
            example = example or ids[i]
        end
    end
    local summary = ("%d visible IDs, %d learned in first %d"):format(#ids, learned, limit)
    return example and (summary .. " (example #" .. example .. ")") or summary
end

function Prospect.ProbeRecipes(trade)
    local ok, result = pcall(sampleRecipes, trade)
    return ok and result or "recipe data unavailable (retry after login)"
end

local function readQueue(api)
    -- TSM's iterator uses an opaque control value, not a row number.
    for _, recipe, item, count in api.CraftingQueueIterator() do
        assert(type(recipe) == "string" and type(item) == "string" and type(count) == "number")
        return { recipe = recipe, item = item, count = count }
    end
end

local function readMaterials(api, recipe)
    local materials, rows = {}, {}
    api.GetCraftingQueueItemMaterials(recipe, materials)
    for item, amount in pairs(materials) do
        rows[#rows + 1] = ("%s x%d"):format(item, amount)
    end
    table.sort(rows)
    return #rows > 0 and table.concat(rows, ", ") or "none returned"
end

local function reportQueue(api, emit)
    local ok, row = pcall(readQueue, api)
    if not ok then
        emit("Queue read unavailable. Check TSM initialization and version.")
    elseif not row then
        emit("Queue empty. Use an existing TSM row to check materials.")
    else
        emit(("Queue sample: %s -> %s x%d batches"):format(row.recipe, row.item, row.count))
        local success, materials = pcall(readMaterials, api, row.recipe)
        emit("Materials per batch: " .. (success and materials or "read unavailable"))
        return row.item
    end
end

local function readValue(api, item, expression, divisor)
    if not api.IsCustomPriceValid(expression) then return "invalid expression" end
    local value = api.GetCustomPriceValue(expression, item)
    if type(value) ~= "number" or value < 0 or value ~= value or value == math.huge then
        return "no value"
    end
    if divisor then return ("%.3f"):format(value / divisor) end
    return ("%dc"):format(value)
end

local function reportPrices(api, item, emit)
    local function quote(expression, divisor)
        local ok, result = pcall(readValue, api, item, expression, divisor)
        return ok and result or "API unavailable"
    end
    emit(("Item %s, Crafting %s, MatPrice %s"):format(item, quote("Crafting"), quote("MatPrice")))
    emit(("Realm: DBMinBuyout %s, DBMarket %s"):format(quote("DBMinBuyout"), quote("DBMarket")))
    -- Match the precision of the TSM Region Avg Daily Sold tooltip.
    local volume = quote("DBRegionSoldPerDay * 1000", 1000)
    emit("Regional daily sold per house: " .. volume .. " (source age unknown)")
    if not tonumber(volume) then
        emit("Check the Desktop App sync and item coverage. Missing data is not zero.")
    end
end

function Prospect.ReportTSM(api, helperLoaded, itemID, emit)
    if type(api) ~= "table" then
        emit("TSM API unavailable. Enable TradeSkillMaster and reload.")
        return
    end
    -- Surface any additional queue methods for manual review. Never invoke them.
    for key, value in pairs(api) do
        if type(key) == "string" and type(value) == "function" and key:lower():find("queue")
            and key ~= "CraftingQueueIterator" and key ~= "GetCraftingQueueItemMaterials" then
            emit("Unverified TSM queue API: " .. key)
        end
    end
    local item = reportQueue(api, emit)
    if not helperLoaded then
        emit("Enable TradeSkillMaster_AppHelper, sync the Desktop App and reload for prices.")
        return
    end
    if itemID then item = "i:" .. itemID end
    reportPrices(api, item or "i:6338", emit)
end
