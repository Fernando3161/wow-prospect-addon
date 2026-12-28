local _, Prospect = ...
local Market, Planner, keys = {}, Prospect.Planner, Prospect.Store.Keys
Prospect.Market = Market

local function whole(value, minimum)
    return type(value) == "number" and value >= minimum and value < 2^53 and value % 1 == 0
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

local function tradable(id)
    local name, _, _, _, _, _, _, _, _, _, _, _, _, binding = C_Item.GetItemInfo(id)
    if not name or not binding then return end
    -- Unbound, binds on equip and binds on use.
    return binding == 0 or binding == 2 or binding == 3
end

function Market.Live()
    if not C_AddOns or not read(C_AddOns.IsAddOnLoaded, "TradeSkillMaster")
        or not read(C_AddOns.IsAddOnLoaded, "TradeSkillMaster_AppHelper") then
        return nil, "Enable TSM and AppHelper and sync the Desktop App."
    end
    return { api = TSM_API, tradable = tradable }
end

-- Cache misses too. All variants of an item must use the same quotes
-- within a calculation. Recalculate from scratch on each new request.
local function quotes(api)
    local cache = {}
    return function(expression, item)
        if not cache[expression] then
            cache[expression] = { valid = read(api.IsCustomPriceValid, expression) }
        end
        local values = cache[expression]
        if not values.valid then return end
        if values[item] == nil then
            local value = read(api.GetCustomPriceValue, expression, "i:" .. item)
            values[item] = whole(value, 0) and value or false
        end
        if values[item] then return values[item] end
    end
end

local function normalize(recipe, row, quote, source)
    if not recipe.details or not whole(recipe.output, 1) or not recipe.reagents then
        return "missing recipe details"
    end
    if recipe.unavailable or (recipe.cooldown and recipe.cooldown ~= 0) then
        return "restricted or on cooldown"
    end
    if not whole(recipe.min, 1) or recipe.min ~= recipe.max then return "uncertain yield" end
    local sellable = read(source.tradable, recipe.output)
    if sellable == nil then return "unknown binding" end
    if not sellable then return "bound output" end
    row.output, row.yield, row.name = recipe.output, recipe.min, recipe.name
    if whole(recipe.castMs, 0) then row.castMs = recipe.castMs end
    row.materials, row.cost = {}, 0
    for _, slot in ipairs(recipe.reagents) do
        if slot.required == nil then return "unknown reagent requirement" end
        if slot.required then
            local options = slot.options or {}
            local mat = options[1]
            if #options ~= 1 or not whole(mat.item, 1) or (mat.currency and mat.currency ~= 0)
                or not whole(slot.quantity, 1) then return "unresolved reagent" end
            row.materials[mat.item] = (row.materials[mat.item] or 0) + slot.quantity
        end
    end
    for item, amount in pairs(row.materials) do
        local cost = quote("MatPrice", item)
        if not cost or cost == 0 then return "missing MatPrice" end
        row.cost = row.cost + cost * amount
        if not source.stock or source.stock[item] == nil then row.unknownStock = true end
    end
    if not whole(row.cost, 1) then return "invalid batch cost" end
    row.priceSource = "DBMinBuyout"
    row.price = quote(row.priceSource, row.output)
    if not row.price or row.price == 0 then
        row.priceSource = "DBMarket"
        row.price = quote(row.priceSource, row.output)
    end
    if not row.price or row.price == 0 then return "missing sale price" end
    local scaled = quote("DBRegionSoldPerDay * 1000", row.output)
    if not scaled then return "missing regional volume" end
    row.daily = scaled / 1000
    row.crafting = quote("Crafting", row.output)
    if row.crafting then
        row.unitCostDifference = math.floor(row.cost / row.yield + 0.5) - row.crafting
    end
end

local function funds(session, selection, shared)
    local player = session.player
    if not session.moneyReady or session.moneyPending or not player.moneyConfirmed
        or not whole(player.copper, 0) then return end
    local total = player.copper
    if shared then
        for guid, professions in pairs(selection) do
            local alt = session.roster[guid]
            if guid ~= session.guid and alt and alt.moneyConfirmed and whole(alt.copper, 0) then
                for id, enabled in pairs(professions) do
                    if enabled and alt.professions[id] then total = total + alt.copper; break end
                end
            end
        end
    end
    return total
end

-- Selection maps character GUIDs to sets of profession IDs in this market.
-- No iteration over other markets, scans, writes or queue calls.
function Market.Plan(session, selection, controls, source, limits)
    local invalid = Planner.Validate(controls)
    if invalid then return nil, invalid end
    local available = funds(session, selection, controls.sharedFunds == true)
    if not available then return nil, "active funds unconfirmed" end
    if controls.budget > available then return nil, "insufficient confirmed funds" end
    if not source then
        local err
        source, err = Market.Live()
        if not source then return nil, err end
    end
    local api = source.api
    if not api or not api.IsCustomPriceValid or not api.GetCustomPriceValue then
        return nil, "TSM price API unavailable"
    end
    local quote, rows, skipped, outputs = quotes(api), {}, {}, {}
    for _, guid in ipairs(keys(selection)) do
        local player = session.roster[guid]
        for _, skill in ipairs(keys(selection[guid])) do
            if selection[guid][skill] then
                local p = player and player.professions[skill]
                if not p or p.status ~= "complete" then
                    skipped[#skipped + 1] = {
                        recipe = { guid = guid, profession = skill },
                        reason = p and p.status or "missing profession",
                    }
                else
                    for _, id in ipairs(keys(p.recipes)) do
                        local row = { guid = guid, profession = skill, id = id, scannedAt = p.completeAt }
                        local reason = normalize(p.recipes[id], row, quote, source)
                        if reason then
                            skipped[#skipped + 1] = { recipe = row, reason = reason }
                        else
                            -- Stale alts may disagree on the output of one spell.
                            local old = outputs[id]
                            if old == nil then outputs[id] = row.output
                            elseif old ~= row.output then outputs[id] = false end
                            rows[#rows + 1] = row
                        end
                    end
                end
            end
        end
    end
    local candidates = {}
    for _, row in ipairs(rows) do
        if outputs[row.id] then
            candidates[#candidates + 1] = row
        else
            skipped[#skipped + 1] = { recipe = row, reason = "conflicting recipe outputs" }
        end
    end
    local result, err = Planner.Solve(candidates, controls, source.stock, limits)
    if not result then return nil, err end
    for _, entry in ipairs(skipped) do result.skipped[#result.skipped + 1] = entry end
    result.offlineFunds = controls.budget > session.player.copper
    result.volumeSource = "DBRegionSoldPerDay (regional daily units per house)"
    result.sourceAge = "unknown"
    return result
end
