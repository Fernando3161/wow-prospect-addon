local _, Prospect = ...
local Planner = {}
Prospect.Planner = Planner

local function whole(value, minimum)
    return type(value) == "number" and value >= minimum and value < 2^53 and value % 1 == 0
end

function Planner.Validate(c)
    if not whole(c.shareBps, 0) or c.shareBps > 10000 then return "shareBps" end
    if not whole(c.budget, 0) then return "budget" end
    if not whole(c.minRoiBps, 0) then return "minRoiBps" end
    if not whole(c.minProfit, 0) then return "minProfit" end
    if not whole(c.maxCrafts, 1) then return "maxCrafts" end
    if c.maxMs ~= nil and not whole(c.maxMs, 0) then return "maxMs" end
    if c.feeBps ~= nil and (not whole(c.feeBps, 0) or c.feeBps > 10000) then return "feeBps" end
    if c.days ~= nil and not whole(c.days, 1) then return "days" end
    if c.speculative then
        if not whole(c.stockTarget, 1) then return "stockTarget" end
        if not whole(c.stockBps, 0) or c.stockBps > 10000 then return "stockBps" end
    end
end

local function limit(value, ceiling)
    return whole(value, 0) and math.min(value, ceiling) or ceiling
end

-- TSM volume has three decimal places. Multiply before dividing to
-- avoid rounding a mathematically whole forecast into the next unit.
local function demand(row, c)
    return math.floor(row.daily * 1000 + 0.5) * c.shareBps * (c.days or 2) / 10000000
end

-- Sum P(D >= k) for each unit in the next batch. Keep log P(D = k)
-- so that a large mean can recover from underflow at k = 0.
local function sales(mean)
    local logP, logMean, survival, k = -mean, math.log(mean), 1, 0
    return function(units)
        local additional = 0
        for i = 1, units do
            k = k + 1
            survival = math.max(0, survival - math.exp(logP))
            additional = additional + survival
            logP = logP + logMean - math.log(k)
        end
        return additional
    end
end

-- The first pass establishes the original plan in output units. The
-- second pass can spend released resources on other outputs, including
-- those that did not fit the first plan. Never round a partial gap up.
local function room(row, targets, batchLimit)
    if not targets or not row.inventory or row.inventory.total == 0 then return batchLimit, 0 end
    local owned = row.inventory.total
    local target = math.min(targets[row.output] or math.huge, batchLimit * row.yield)
    return math.max(0, math.floor((target-owned) / row.yield)), owned
end

local function choices(row, c, stock, result, options, targets)
    local mean = demand(row, c)
    if mean == 0 then return "no demand" end
    if c.maxMs and not row.castMs then return "unknown duration" end
    local maximum, owned = room(row, targets, c.maxCrafts)
    if maximum == 0 then
        if targets[row.output] and targets[row.output] > owned then return "less than one batch needed" end
        return "inventory covers target"
    end
    maximum = math.min(maximum, math.floor(c.budget / row.cost))
    if maximum == 0 then return "budget" end
    if c.maxMs and row.castMs > 0 then
        maximum = math.min(maximum, math.floor(c.maxMs / row.castMs))
        if maximum == 0 then return "time" end
    end
    for item, amount in pairs(row.materials) do
        if stock[item] then maximum = math.min(maximum, math.floor(stock[item] / amount)) end
    end
    if maximum == 0 then return "material stock" end

    local net = row.price * (10000 - result.feeBps) / 10000
    local nextSales, sold = sales(c.roundUp and math.ceil(mean) or mean), 0
    -- Existing units sell first. Their revenue is not earned by this plan.
    if owned > result.unitsLeft then
        result.limits.units = true
        return "unit limit"
    end
    nextSales(owned)
    result.unitsLeft = result.unitsLeft - owned
    for n = 1, maximum do
        if result.unitsLeft < row.yield then
            result.limits.units = true
            return "unit limit"
        end
        result.unitsLeft = result.unitsLeft - row.yield
        local additional = nextSales(row.yield)
        sold = sold + additional
        local spend, marginal = n * row.cost, additional * net - row.cost
        local profit = sold * net - spend
        -- Marginal sales and cumulative ROI can only decrease.
        if profit <= 0 or marginal <= 0 then return "no additional profit" end
        if marginal < c.minProfit then return "minimum profit" end
        if profit * 10000 < c.minRoiBps * spend then return "minimum ROI" end
        options[#options + 1] = {
            recipe = row, batches = n, units = n * row.yield, sold = sold,
            spend = spend, profit = profit, marginal = marginal, roi = profit / spend,
            ms = row.castMs and n * row.castMs,
        }
    end
end

local function fits(row, stock, used, batches)
    for item, amount in pairs(row.materials) do
        if stock[item] and (used[item] or 0) + amount * batches > stock[item] then
            return false
        end
    end
    return true
end

local function reserve(option, used, batches)
    for item, amount in pairs(option.recipe.materials) do
        used[item] = (used[item] or 0) + batches * amount
    end
end

local function prefer(a, b)
    if a.profit ~= b.profit then return a.profit > b.profit end
    local x, y = a.recipe, b.recipe
    if x.id ~= y.id then return x.id < y.id end
    if x.guid ~= y.guid then return x.guid < y.guid end
    if x.profession ~= y.profession then return x.profession < y.profession end
    return a.batches < b.batches
end

-- A large roster can exhaust the search before it revisits the first
-- output. Seed it with a feasible plan ranked by profit per additional
-- fraction of the available money and time, one marginal batch at a time.
local function seed(groups, c, stock, result)
    local ranked, used, chosen, ms = {}, {}, {}, 0
    for _, group in ipairs(groups) do
        for _, option in ipairs(group) do
            local row = option.recipe
            local weight = row.cost / c.budget
            if c.maxMs and c.maxMs > 0 then weight = weight + row.castMs / c.maxMs end
            option.score = option.marginal / weight
            ranked[#ranked + 1] = option
        end
    end
    table.sort(ranked, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.batches ~= b.batches then return a.batches < b.batches end
        return prefer(a, b)
    end)
    for _, option in ipairs(ranked) do
        local row = option.recipe
        local prior = chosen[row.output]
        if ((not prior and option.batches == 1) or
            (prior and prior.recipe == row and prior.batches + 1 == option.batches))
            and result.spend + row.cost <= c.budget
            and (not c.maxMs or ms + row.castMs <= c.maxMs)
            and fits(row, stock, used, 1) then
            chosen[row.output] = option
            reserve(option, used, 1)
            result.spend = result.spend + row.cost
            ms = ms + (row.castMs or 0)
        end
    end
    for _, group in ipairs(groups) do
        local option = chosen[group[1].recipe.output]
        if option then
            result.rows[#result.rows + 1] = option
            result.profit = result.profit + option.profit
        end
    end
end

-- Each level chooses one recipe and batch count for an output, or skips
-- it. Use an explicit stack so a large roster cannot overflow the Lua stack.
local function search(groups, c, stock, result, maxNodes)
    if #groups > 1 and maxNodes > 0 then seed(groups, c, stock, result) end
    local bound = { [#groups + 1] = 0 }
    for i = #groups, 1, -1 do bound[i] = bound[i + 1] + groups[i][1].profit end
    local used, best, count = {}, nil, #result.rows
    local stack = {{ index = 0, spend = 0, ms = 0, profit = 0, count = 0 }}
    while #stack > 0 do
        local depth = #stack
        local state, group = stack[depth], groups[depth]
        state.index = state.index + 1
        -- Allow for roundoff from summing the suffix in reverse order.
        if not group or state.index > #group + 1 or state.profit + bound[depth] < result.profit * (1 - 1e-11) then
            if state.choice then
                reserve(state.choice, used, -state.choice.batches)
            end
            stack[depth] = nil
        else
            if result.nodes >= maxNodes then result.limits.nodes = true; break end
            result.nodes = result.nodes + 1
            local option = group[state.index]
            local spend = state.spend + (option and option.spend or 0)
            local ms = state.ms + (option and option.ms or 0)
            local profit = state.profit + (option and option.profit or 0)
            if spend <= c.budget and (not c.maxMs or ms <= c.maxMs)
                and (not option or fits(option.recipe, stock, used, option.batches)) then
                local child = { index = 0, spend = spend, ms = ms, profit = profit, choice = option,
                    count = state.count, parent = state }
                if option then
                    reserve(option, used, option.batches)
                    child.count = child.count + 1
                    -- Every prefix is feasible if we skip all remaining outputs.
                    if profit > result.profit or (profit == result.profit and child.count > count) then
                        result.profit, result.spend, best, count = profit, spend, child, child.count
                    end
                end
                stack[depth + 1] = child
            end
        end
    end
    if best then
        result.rows = {}
        while best do
            if best.choice then result.rows[best.count] = best.choice end
            best = best.parent
        end
    end
end

-- Only consider outputs with no qualifying regular option. Rank by
-- full-sale ROI weighted by the chance of at least one sale. Allocate
-- one batch per output before trying to reach a larger target.
local function stockPlan(rows, c, stock, result, outputs, reasons, targets)
    local ranked, picked, ordered = {}, {}, {}
    local cap = math.floor(c.budget / 10000) * c.stockBps
        + math.floor((c.budget % 10000) * c.stockBps / 10000)
    for _, row in ipairs(rows) do
        local reason = reasons[row]
        if not outputs[row.output] and (reason == "no additional profit" or reason == "minimum profit"
            or reason == "minimum ROI") then
            local gain = row.price * row.yield * (10000 - result.feeBps) / 10000 - row.cost
            if gain > 0 and gain >= c.minProfit and gain * 10000 >= c.minRoiBps * row.cost then
                local chance = 1 - math.exp(-demand(row, c))
                ranked[#ranked+1] = {recipe=row, batches=1, profit=gain * chance / row.cost}
                reasons[row] = "speculative budget"
            end
        end
    end
    table.sort(ranked, prefer)
    local ms, used = 0, {}
    local function take(row, choice)
        local capacity = room(row, targets, math.min(c.maxCrafts, c.stockTarget))
        if capacity == 0 then reasons[row] = "inventory covers stock target"; return false end
        if choice and choice.batches >= capacity then return false end
        if result.stockSpend + row.cost > cap then return false end
        if c.maxMs and ms + row.castMs > c.maxMs then reasons[row] = "time"; return false end
        if not fits(row, stock, used, 1) then reasons[row] = "material stock"; return false end
        if result.unitsLeft < row.yield then
            result.limits.units, reasons[row] = true, "unit limit"
            return false
        end
        if not choice then
            choice = {recipe=row, speculative=true, batches=0, spend=0, units=0}
            ordered[#ordered+1], picked[row.output] = choice, choice
        end
        reserve(choice, used, 1)
        choice.batches = choice.batches + 1
        choice.units, choice.spend = choice.units + row.yield, choice.spend + row.cost
        choice.ms = row.castMs and choice.batches * row.castMs
        ms = ms + (row.castMs or 0)
        result.stockSpend = result.stockSpend + row.cost
        result.unitsLeft = result.unitsLeft - row.yield
        return true
    end
    for _, option in ipairs(ranked) do
        local row = option.recipe
        if not picked[row.output] then take(row) end
    end
    local active = ordered
    for n = 2, math.min(c.stockTarget, c.maxCrafts) do
        if #active == 0 then break end
        local more = {}
        for _, choice in ipairs(active) do
            if take(choice.recipe, choice) then more[#more+1] = choice end
        end
        active = more
    end
    result.stockCount = #ordered
    for id, quantity in pairs(used) do
        if stock[id] then stock[id] = stock[id] - quantity end
    end
    return ordered, {budget=c.budget-result.stockSpend, maxMs=c.maxMs and c.maxMs-ms}
end

local function solve(rows, controls, stock, limits, targets)
    local result = {
        rows = {}, skipped = {}, limits = {}, nodes = 0, unitsLeft = limit(limits.units, 25000),
        hours = (controls.days or 2) * 24, feeBps = controls.feeBps or 500, spend = 0, profit = 0, ms = 0,
        roundUp = controls.roundUp, speculative = controls.speculative, stockCount = 0, stockSpend = 0,
    }
    local outputs, groups, reasons = {}, {}, {}
    for _, row in ipairs(rows) do
        local options = outputs[row.output] or {}
        local previous = #options
        local reason = choices(row, controls, stock, result, options, targets)
        if #options == previous then
            reasons[row] = reason
        elseif not outputs[row.output] then
            outputs[row.output] = options
            groups[#groups + 1] = options
        end
    end
    for _, group in ipairs(groups) do table.sort(group, prefer) end
    table.sort(groups, function(a, b) return prefer(a[1], b[1]) end)
    local extra, remaining = {}, controls
    if controls.speculative then
        local available = {}
        for id, count in pairs(stock) do available[id] = count end
        stock = available
        extra, remaining = stockPlan(rows, controls, stock, result, outputs, reasons, targets)
    end
    if remaining.budget > 0 then search(groups, remaining, stock, result, limit(limits.nodes, 30000)) end
    for _, choice in ipairs(extra) do result.rows[#result.rows+1] = choice end
    result.spend, result.profit = result.spend + result.stockSpend, 0
    local selected = {}
    for _, option in ipairs(result.rows) do
        local row = option.recipe
        selected[row.output] = row
        option.originalUnits = targets and targets[row.output]
        -- Rounding and full-sale thresholds affect selection only. Always
        -- report the original demand forecast, including possible losses.
        local net = row.price * (10000 - result.feeBps) / 10000
        option.mean = demand(row, controls)
        option.fullProfit = option.units * net - option.spend
        option.rounded = not option.speculative and controls.roundUp and option.mean ~= math.ceil(option.mean)
        if option.speculative or option.rounded then
            local nextSales = sales(option.mean)
            if targets and row.inventory then nextSales(row.inventory.total) end
            option.sold = nextSales(option.units)
            option.profit = option.sold * net - option.spend
            option.roi = option.profit / option.spend
        end
        result.profit = result.profit + option.profit
        result.ms = result.ms and option.ms and result.ms + option.ms
    end
    for _, row in ipairs(rows) do
        if selected[row.output] ~= row then
            local reason = selected[row.output] and "alternate source" or reasons[row] or "not selected"
            result.skipped[#result.skipped + 1] = {
                recipe = row, reason = reason, mean = demand(row, controls),
                originalUnits = targets and targets[row.output],
                fullBatch = row.price * row.yield * (10000 - result.feeBps) / 10000 - row.cost,
            }
        end
    end
    result.remaining = controls.budget - result.spend
    if result.spend > 0 then result.roi = result.profit / result.spend end
    result.approximate = next(result.limits) ~= nil or result.stockCount > 0
    if #result.rows == 0 then
        result.empty = result.approximate and "search incomplete" or "no eligible profitable batches"
    end
    return result
end

-- Reuse the same prices and inventory snapshot for both bounded searches.
-- Reagent availability is a separate constraint from owned finished items.
function Planner.Solve(rows, controls, stock, limits)
    local invalid = Planner.Validate(controls)
    if invalid then return nil, invalid end
    stock, limits = stock or {}, limits or {}
    for _, count in pairs(stock) do
        if not whole(count, 0) then return nil, "stock" end
    end
    local owned = {}
    for _, row in ipairs(rows) do
        if row.inventory then
            if not whole(row.inventory.total, 0) then return nil, "inventory" end
            if row.inventory.total > 0 then owned[row.output] = row.inventory.total end
        end
    end
    local baseline = solve(rows, controls, stock, limits)
    baseline.coveredUnits, baseline.affectedOutputs = 0, 0
    if not next(owned) then return baseline end

    local targets, covered, affected = {}, 0, 0
    for _, choice in ipairs(baseline.rows) do
        local item = choice.recipe.output
        if owned[item] then
            targets[item] = choice.units
            covered = covered + math.min(owned[item], choice.units)
            affected = affected + 1
        end
    end
    local result = solve(rows, controls, stock, limits, targets)
    result.coveredUnits, result.affectedOutputs = covered, affected
    for key in pairs(baseline.limits) do result.limits[key] = true end
    result.approximate = result.approximate or next(baseline.limits) ~= nil
    if result.approximate and result.empty then result.empty = "search incomplete" end
    return result
end
