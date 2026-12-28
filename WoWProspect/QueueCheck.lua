local _, Prospect = ...
local Preview = Prospect.Preview

-- The optional personal adapter is separate from the stock TSM API.
function Prospect.QueueAdapter(api, interface, version)
    local adapter = api and api.ProspectV1
    if tonumber(interface) == 16001 and version == "v4.15.15" and type(adapter) == "table"
        and adapter.build == version and type(adapter.inspect) == "function"
        and type(adapter.topUp) == "function" then return adapter end
end

local function inspect(choice, queue, api, adapter, session)
    local r = choice.recipe
    local entry = queue[r.id]
    if choice.batches < 1 or choice.batches > 9999 or choice.batches % 1 ~= 0 then
        return "Target outside 1–9999 batches"
    end
    if entry then
        if entry.ambiguous then return "Ambiguous TSM recipe" end
        if entry.item ~= "i:" .. r.output then return "Output mismatch" end
        if entry.count > 9999 then return "Unsupported queue count" end
    end
    local actual = {}
    if not pcall(api.GetCraftingQueueItemMaterials, "r:" .. r.id, actual) then
        return "Material lookup failed"
    end
    if not next(actual) then return "No TSM materials returned" end
    for id, quantity in pairs(r.materials) do
        local item = "i:" .. id
        if actual[item] ~= quantity then return "Material mismatch" end
        actual[item] = nil
    end
    if next(actual) then return "Extra TSM materials" end
    if adapter then
        local player = session and session.roster[r.guid]
        local profession = player and player.professions[r.profession]
        if not profession or profession.status ~= "complete" or profession.completeAt ~= r.scannedAt
            or not profession.recipes[r.id] then return "Snapshot changed" end
        if choice.pending ~= (entry and entry.count or 0) then return "Pending count changed" end
        local ok, match, reason = pcall(adapter.inspect, r.id, player.name, r.output, r.yield)
        if not ok then return "TSM cache lookup failed" end
        if match ~= true then return reason or "Unverified craft" end
        return "Crafter, recipe, output, yield and materials match", player.name
    end
    if entry then return "Queued output and materials match" end
    return "Absent, materials match, output unverified"
end

-- Explicit, read-only check. Stage results separately until the queue has
-- been read again. A change to any row invalidates the entire comparison.
function Prospect.BeginQueueCheck(plan, guid, api, interface, version, session)
    if tonumber(interface) ~= 16001 or version ~= "v4.15.15" then
        return nil, "Check requires Forever 16001 and TSM v4.15.15."
    end
    if not api or type(api.GetCraftingQueueItemMaterials) ~= "function" then
        return nil, "TSM material lookup unavailable."
    end
    local queue, signature = Preview.Queue(api)
    if not queue then return nil, "TSM queue unavailable. Calculate again." end
    if signature ~= plan.queueSignature then return nil, "Queue changed. Calculate again." end
    local adapter = Prospect.QueueAdapter(api, interface, version)
    local job = {done=0, total=#plan.rows}
    local details, counts, samples = {}, {}, {}
    local owners, seen, blocked, additions = {}, {}, 0, 0
    local offline, absent = 0, 0
    function job:Step()
        for i = self.done+1, math.min(self.done+8, self.total) do
            local choice = plan.rows[i]
            local r = choice.recipe
            local status, name = inspect(choice, queue, api, adapter, session)
            if seen[r.id] then status, name = "Duplicate recipe", nil end
            seen[r.id] = true
            if name then
                owners[i] = name
                additions = additions + math.max(0, choice.batches - choice.pending)
            else
                blocked = blocked + 1
            end
            details[i] = status
            counts[status] = (counts[status] or 0) + 1
            samples[status] = samples[status] or r.id
            if r.guid ~= guid then offline = offline + 1 end
            if not queue[r.id] then absent = absent + 1 end
            self.done = i
        end
        if self.done < self.total then return false end
        local current, after = Preview.Queue(api)
        if not current then return nil, "TSM queue unavailable. Calculate again." end
        if signature ~= after then return nil, "Queue changed. Calculate again." end
        local lines = {
            "TSM v4.15.15   •   Read-only queue check",
            ("%d planned recipes   •   %d offline   •   %d absent"):format(self.total, offline, absent),
        }
        for _, status in ipairs(Prospect.Store.Keys(counts)) do
            lines[#lines+1] = ("%d   %s   (r:%d)"):format(counts[status], status, samples[status])
        end
        local ready = adapter and blocked == 0 and self.total > 0
        lines[#lines+1] = not adapter and "Same queue before and after. No verified standalone writer."
            or ready and ("Private adapter verified %d rows. %d batches to add."):format(self.total, additions)
            or ("%d unverified rows. Sending disabled for this plan."):format(blocked)
        return {summary=table.concat(lines, "\n"), details=details, adapter=adapter,
            ready=ready, additions=additions, owners=owners}
    end
    return job
end

-- Only the Send button starts this job. No mutations during price checks or
-- validation. Finish in one pass so hiding the panel cannot pause a write.
local function apply(plan, checked, api)
    local targets, lines = {}, {}
    for _, row in ipairs(plan.rows) do targets[row.recipe.id] = true end
    local _, before, unrelated = Preview.Queue(api, targets)
    if not before or before ~= plan.queueSignature then return nil, "Queue changed. Calculate again." end
    local stopped
    for i, row in ipairs(plan.rows) do
        if row.batches > row.pending then
            local r = row.recipe
            local ok, count = pcall(checked.adapter.topUp, r.id, checked.owners[i],
                r.output, r.yield, row.pending, row.batches)
            if not ok or count ~= row.batches then stopped = r.id; break end
        end
    end
    local current, _, remaining = Preview.Queue(api, targets)
    local verified, added = 0, 0
    for _, row in ipairs(plan.rows) do
        local r = row.recipe
        local entry = current and current[r.id]
        local count = entry and entry.item == "i:" .. r.output and entry.count
        local target = math.max(row.pending, row.batches)
        local matched = count == target
        if matched then verified = verified + 1; added = added + count - row.pending end
        lines[#lines+1] = ("r:%d   %d → %s   target %d   %s"):format(r.id, row.pending,
            count or (current and not entry and "absent" or "unknown"), target, matched and "OK" or "UNRESOLVED")
    end
    if stopped then lines[#lines+1] = "Stopped at r:" .. stopped .. ". Review TSM before retrying." end
    if unrelated ~= remaining then lines[#lines+1] = "Could not verify unchanged unrelated rows." end
    local success = not stopped and verified == #plan.rows and unrelated == remaining
    local title = ("%s   %d/%d verified   •   %d added on verified rows"):format(
        success and "TSM queue updated" or "Check TSM", verified, #plan.rows, added)
    return {sent=true, title=title, summary=title .. "\n" .. table.concat(lines, "\n")}
end

function Prospect.BeginQueueSend(plan, session, api, interface, version)
    local adapter = Prospect.QueueAdapter(api, interface, version)
    if not adapter or not plan.check or not plan.check.ready or plan.check.adapter ~= adapter then
        return nil, "Run Check TSM before sending."
    end
    local check, err = Prospect.BeginQueueCheck(plan, session.guid, api, interface, version, session)
    if not check then return nil, err end
    local quotes = Prospect.Market.CheckQuotes(api, plan.checks)
    local job = {sending=true}
    function job:Step()
        if self.finished then return nil, "Send already finished." end
        if quotes then
            local same, reason = quotes(20)
            if same == false then return nil, reason end
            if not same then return false end
            quotes = nil
        end
        local checked, reason = check:Step()
        if not checked then return checked, reason end
        self.finished = true
        if not checked.ready or adapter ~= api.ProspectV1 then return nil, "Craft changed. Run Check TSM again." end
        return apply(plan, checked, api)
    end
    return job
end
