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

-- TSM v4.15.15 separates storage (bags, bank and mail) from auctions.
-- Its alt totals already include characters outside the selected crafters.
local function readInventory(api, item)
    if not api or type(api.GetPlayerTotals) ~= "function" then return false end
    local ok, player, alts, auctions, altAuctions = pcall(api.GetPlayerTotals, "i:" .. item)
    if not ok or not whole(player, 0) or not whole(alts, 0)
        or not whole(auctions, 0) or not whole(altAuctions, 0) then return false end
    local stored, listed = player + alts, auctions + altAuctions
    if not whole(stored + listed, 0) then return false end
    return {stored=stored, listed=listed, total=stored+listed}
end

-- Cache misses too. All variants of an item must use the same quotes
-- within a calculation. Recalculate from scratch on each new request.
local function quotes(api, checks)
    local cache = {}
    return function(expression, item)
        if not cache[expression] then
            cache[expression] = { valid = read(api.IsCustomPriceValid, expression) }
        end
        local values = cache[expression]
        if values[item] == nil then
            local value = values.valid and read(api.GetCustomPriceValue, expression, "i:" .. item)
            values[item] = whole(value, 0) and value or false
            if checks then
                checks[#checks + 1] = {expression, item, values[item]}
            end
        end
        if values[item] then return values[item] end
    end
end

local function normalize(recipe, row, quote, source, inventory)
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
    row.inventory = inventory(row.output)
    if not row.inventory then return "TSM inventory unavailable" end
end

function Market.Funds(session, selection, shared)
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
function Market.Begin(session, selection, controls, source, limits)
    local invalid = Planner.Validate(controls)
    if invalid then return nil, invalid end
    local available = Market.Funds(session, selection, controls.sharedFunds == true)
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
    local pending, skipped = {}, {}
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
                        pending[#pending + 1] = { guid = guid, profession = skill, id = id,
                            scannedAt = p.completeAt, name = p.recipes[id].name, record = p.recipes[id] }
                    end
                end
            end
        end
    end
    local checks, rows, outputs, owned = {}, {}, {}, {}
    local inventoryMissing = 0
    local quote = quotes(api, checks)
    local function inventory(item)
        if owned[item] == nil then
            owned[item] = readInventory(api, item)
            if not owned[item] then inventoryMissing = inventoryMissing + 1 end
            checks[#checks+1] = {inventory=true, item=item, before=owned[item]}
        end
        return owned[item]
    end
    local job = { done = 0, total = #pending }
    -- The preview advances a small batch on each frame. Discarding the job
    -- cancels it without leaving a timer or a partial result in the session.
    function job:Step(size)
        for i = self.done + 1, math.min(self.done + size, self.total) do
            local row = pending[i]
            local reason = normalize(row.record, row, quote, source, inventory)
            row.record = nil
            if reason then
                skipped[#skipped + 1] = { recipe = row, reason = reason }
            else
                -- Stale alts may disagree on the output of one spell.
                local old = outputs[row.id]
                if old == nil then outputs[row.id] = row.output
                elseif old ~= row.output then outputs[row.id] = false end
                rows[#rows + 1] = row
            end
            self.done = i
        end
        if self.done < self.total then return false end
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
        result.inventoryMissing = inventoryMissing
        result.checks = checks
        return result
    end
    return job
end

function Market.Plan(session, selection, controls, source, limits)
    local job, err = Market.Begin(session, selection, controls, source, limits)
    if not job then return nil, err end
    return job:Step(job.total)
end

function Market.CheckQuotes(api, checks)
    local quote, index = quotes(api), 1
    return function(size)
        for i = index, math.min(index + size - 1, #checks) do
            local check = checks[i]
            if check.inventory then
                local before, now = check.before, readInventory(api, check.item)
                if (before == false) ~= (now == false)
                    or (before and (now.stored ~= before.stored or now.listed ~= before.listed)) then
                    return false, "Inventory changed. Calculate again."
                end
            elseif (quote(check[1], check[2]) or false) ~= check[3] then
                return false, "Prices changed. Calculate again."
            end
            index = i + 1
        end
        if index > #checks then return true end
    end
end
