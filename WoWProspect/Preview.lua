local _, Prospect = ...
local Preview = {}
Prospect.Preview = Preview

local function trim(text)
    return text:match("^%s*(.-)%s*$")
end

-- Scale decimal digits directly so a value such as 0.29 never loses a cent.
local function decimal(text, places)
    local digits, fraction = text:match("^(%d*)[.,](%d+)$")
    if not digits then digits, fraction = text:match("^(%d+)$"), "" end
    if not digits or #fraction > places then return end
    local n = tonumber(digits .. fraction .. string.rep("0", places - #fraction))
    if n and n < 2^53 then return n end
end

local units = {g=4, s=2, c=0}
local function copper(text, defaultUnit)
    text = text:lower()
    if not text:find("[gsc]") then return decimal(text, units[defaultUnit]) end
    local total, previous = 0, 5
    while text ~= "" do
        local amount, unit, rest = text:match("^([%d.,]+)%s*([gsc])%s*(.*)$")
        if not unit or units[unit] >= previous then return end
        if rest ~= "" and amount:find("[.,]") then return end
        previous = units[unit]
        local value = decimal(amount, previous)
        if not value then return end
        total, text = total + value, rest
    end
    if total < 2^53 then return total end
end

Preview.fields = {
    {"shareBps", "Market share (%)", "1", "Use 0 to 100%, up to two decimals."},
    {"budget", "Gold to spend (g)", "", "Use gold or a coin amount such as 2g 50s."},
    {"minRoiBps", "Minimum ROI (%)", "15", "Use a nonnegative percentage, up to two decimals."},
    {"minProfit", "Min. profit / craft (s)", "1s", "Use silver or a coin amount such as 1s or 0.1g."},
    {"maxCrafts", "Crafts / recipe (max)", "100", "Enter a whole number of crafts above zero."},
    {"maxMs", "Total minutes (max)", "60", "Use minutes with up to two decimals or leave blank."},
    {"days", "Selling days", "2", "Whole days above zero. Try 7 or 14 days for slower sales."},
    {"stockTarget", "Stock crafts / recipe", "1", "Speculative target in whole batches per recipe, subject to all limits."},
    {"stockBps", "Stock budget (%)", "20", "Maximum percentage of total spendable budget for speculative crafts."},
}

function Preview.Parse(values, shared, roundUp, speculative)
    local controls = { sharedFunds = shared, roundUp = roundUp, speculative = speculative }
    for _, field in ipairs(Preview.fields) do
        local key = field[1]
        local text = trim(values[key])
        local value
        if key == "budget" or key == "minProfit" then
            value = copper(text, key == "budget" and "g" or "s")
        elseif key == "maxMs" then
            local minutes = decimal(text, 2)
            value = minutes and minutes * 600
        elseif key == "maxCrafts" or key == "days" or key == "stockTarget" then
            value = decimal(text, 0)
        else
            value = decimal((text:gsub("%s*%%$", "")), 2)
        end
        local optional = (key == "maxMs" and text == "") or
            (not speculative and (key == "stockTarget" or key == "stockBps"))
        if not value and not optional then return nil, key, field[4] end
        if not optional then controls[key] = value end
    end
    local invalid = Prospect.Planner.Validate(controls)
    if invalid then
        for _, field in ipairs(Preview.fields) do
            if field[1] == invalid then return nil, invalid, field[4] end
        end
    end
    return controls
end

-- Validate a preference independently so a typo in one field doesn't lose
-- changes to the others. Use the same units and limits as Calculate.
function Preview.ValidSetting(key, text)
    if type(text) ~= "string" or #text > 24 then return false end
    local values = {}
    for _, field in ipairs(Preview.fields) do values[field[1]] = field[3] end
    values.budget = "0"
    values[key] = text
    return Preview.Parse(values, false, false, true) ~= nil
end

function Preview.Money(amount)
    if not amount then return "—" end
    if amount < 0 then return "-" .. Preview.Money(-amount) end
    local n = math.floor(amount + 0.5)
    local g, s, c = math.floor(n / 10000), math.floor(n / 100) % 100, n % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 or n == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

function Preview.Duration(ms)
    if not ms then return "Unknown" end
    local seconds = math.ceil(ms / 1000)
    return ("%dm %02ds"):format(math.floor(seconds / 60), seconds % 60)
end

-- The public iterator exposes recipe and item strings, not the assigned
-- crafter. Never guess a pending count for variants or inconsistent rows.
local function readQueue(api, targets)
    local rows, signature, unrelated = {}, {}, {}
    for _, recipe, item, count in api.CraftingQueueIterator() do
        local id = tonumber(recipe:match("^r:(%d+)"))
        assert(id and type(item) == "string" and count >= 0 and count < 2^53 and count % 1 == 0)
        if rows[id] or recipe ~= "r:" .. id then
            rows[id] = { ambiguous = true }
        else
            rows[id] = { item = item, count = count }
        end
        signature[#signature + 1] = recipe .. "/" .. item .. "/" .. count
        if targets and not targets[id] then unrelated[#unrelated+1] = signature[#signature] end
    end
    table.sort(signature)
    if targets then table.sort(unrelated) end
    return rows, table.concat(signature, ";"), targets and table.concat(unrelated, ";")
end

function Preview.Queue(api, targets)
    local ok, rows, signature, unrelated = pcall(readQueue, api, targets)
    if ok then return rows, signature, unrelated end
end

function Preview.Compare(plan, api)
    local queue, signature = Preview.Queue(api)
    plan.queueSignature = signature
    plan.queueUnknown = not queue
    plan.coveredPending = 0
    local counted = {}
    for _, choice in ipairs(plan.rows) do
        local row = choice.recipe
        counted[row.id] = true
        choice.pending, choice.add, choice.extra = nil, nil, nil
        local entry = queue and queue[row.id]
        if queue and (not entry or entry.item == "i:" .. row.output) then
            choice.pending = entry and entry.count or 0
            choice.add = math.max(0, choice.batches - choice.pending)
            choice.extra = math.max(0, choice.pending - choice.batches)
        else
            plan.queueUnknown = true
        end
    end
    -- If stock covered the target entirely, the row disappeared from the
    -- plan. Keep existing work visible without counting duplicate owners.
    for _, skipped in ipairs(plan.skipped) do
        skipped.coveredPending = nil
        local r = skipped.recipe
        if r.inventory and skipped.originalUnits and r.inventory.total + r.yield > skipped.originalUnits then
            local entry = queue and queue[r.id]
            if entry and entry.item == "i:" .. r.output and not counted[r.id] then
                plan.coveredPending = plan.coveredPending + entry.count
                skipped.coveredPending = entry.count
                counted[r.id] = true
            end
        end
    end
    local function byOwner(a, b)
        if a.speculative ~= b.speculative then return a.speculative == true end
        local x, y = a.recipe, b.recipe
        if x.guid ~= y.guid then return x.guid < y.guid end
        if x.profession ~= y.profession then return x.profession < y.profession end
        return (x.id or 0) < (y.id or 0)
    end
    table.sort(plan.rows, byOwner)
    table.sort(plan.skipped, byOwner)
end

-- Share aggregate results only. Omit the budget and remainder because the
-- default budget is the active character's entire balance.
function Preview.Report(plan)
    local batches, units, unknown, extra = 0, 0, 0, 0
    local reasons, sources = {}, {}
    for _, row in ipairs(plan.rows) do
        batches, units = batches + row.batches, units + row.units
        if not row.pending then unknown = unknown + 1 end
        extra = extra + (row.extra or 0)
        local key = row.recipe.priceSource
        sources[key] = (sources[key] or 0) + 1
    end
    for _, row in ipairs(plan.skipped) do reasons[row.reason] = (reasons[row.reason] or 0) + 1 end
    local lines = {
        "WoW Prospect   /   Phase 5 queue check   /   Read-only preview",
        ("%d days   •   Round up %s   •   Speculative stock %s"):format(
            plan.hours / 24, plan.roundUp and "on" or "off", plan.speculative and "on" or "off"),
        ("%d recipes   •   %d batches   •   %d units   •   %d skipped"):format(
            #plan.rows, batches, units, #plan.skipped),
        ("TSM inventory covers %d units across %d target items"):format(plan.coveredUnits, plan.affectedOutputs),
        ("Spend %dc   •   Expected profit %.2fc   •   %s"):format(
            plan.spend, plan.profit, Preview.Duration(plan.ms)),
        (plan.roi and ("ROI %.2f%%"):format(plan.roi * 100) or "ROI unavailable")
            .. (plan.approximate and "   •   Approximate" or "   •   Search completed"),
        ("Queue comparison   •   %d unknown   •   %d extra batches   •   %s"):format(unknown, extra,
            plan.check and plan.check.ready and "Checked for private send" or "Sending disabled"),
    }
    if plan.speculative then
        lines[#lines+1] = ("%d speculative recipes   •   %dc stock spend"):format(plan.stockCount, plan.stockSpend)
    end
    if plan.check then lines[#lines+1] = plan.check.summary end
    if plan.coveredPending > 0 then
        lines[#lines+1] = ("Fully stocked items still queued   •   %d batches to review"):format(plan.coveredPending)
    end
    if plan.limits.nodes then lines[#lines+1] = "Search choice limit reached" end
    if plan.limits.units then lines[#lines+1] = "Output unit limit reached" end
    for _, key in ipairs(Prospect.Store.Keys(sources)) do lines[#lines+1] = key .. "   " .. sources[key] end
    for _, key in ipairs(Prospect.Store.Keys(reasons)) do lines[#lines+1] = key .. "   " .. reasons[key] end
    return table.concat(lines, "\n")
end
