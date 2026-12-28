local _, Prospect = ...
local Preview, Market, Store = Prospect.Preview, Prospect.Market, Prospect.Store
local money, duration = Preview.Money, Preview.Duration
local ui, plan, job, recheck, elapsed, queueCheck
local selection, rosterPage, planPage, skipped, shared = {}, 1, 1, false, false
local roundUp, speculative = false, false
local rosterSize, pageSize = 7, 4
local gold, mint, muted, red = "|cffffd37e", "|cff56dec0", "|cff9eb4c2", "|cffff917c"

-- Settings belong to the account, outside the per-market character rosters.
local function restoreSettings()
    local db = Prospect.session and Prospect.session.db
    if not db then return end
    local saved = type(db.plannerSettings) == "table" and db.plannerSettings or {}
    ui.settingsDB = db
    shared = saved.sharedFunds == true
    roundUp = saved.roundUp == true
    speculative = saved.speculative == true
    for _, field in ipairs(Preview.fields) do
        local key = field[1]
        local valid = Preview.ValidSetting(key, saved[key])
        ui.fields[key]:SetText(valid and saved[key] or field[3])
        if key == "budget" then ui.editedBudget = valid end
    end
end

local function saveSettings()
    local db = ui.settingsDB
    if not db then return end
    local saved = type(db.plannerSettings) == "table" and db.plannerSettings or {}
    saved.sharedFunds, saved.roundUp, saved.speculative = shared, roundUp, speculative
    for key, box in pairs(ui.fields) do
        local text = box:GetText()
        if key == "budget" and (not ui.editedBudget or text:match("^%s*$")) then
            saved.budget = nil
        elseif Preview.ValidSetting(key, text) then
            saved[key] = text
        end
    end
    db.plannerSettings = saved
end

local function stamp(t)
    return t and date("%d %b %H:%M", t) or "never"
end

local function stale(t)
    return not t or time() - t >= 86400
end

local function label(parent, x, y, width, font, align)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    f:SetPoint("TOPLEFT", x, -y)
    f:SetWidth(width)
    f:SetJustifyH(align or "LEFT")
    f:SetWordWrap(false)
    return f
end

local function fill(parent, x, y, w, h, r, g, b, a)
    local t = parent:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

local function button(text, x, y, width, click)
    local b = CreateFrame("Button", nil, ui, "UIPanelButtonTemplate")
    b:SetSize(width, 25)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetText(text)
    if click then b:SetScript("OnClick", click) else b:Disable() end
    return b
end

local function tooltip(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
    GameTooltip:Show()
end

local function slot(x, y, width, height)
    local b = CreateFrame("Button", nil, ui)
    b:SetSize(width, height)
    b:SetPoint("TOPLEFT", x, -y)
    b.bg = fill(b, 0, 0, width, height, 0.075, 0.116, 0.155)
    b:SetHighlightTexture("Interface/Buttons/WHITE8X8")
    b:GetHighlightTexture():SetColorTexture(0.35, 0.85, 0.8, 0.09)
    b:SetScript("OnEnter", tooltip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function pager(x, y, change)
    local p = {}
    p.prev = button("<", x, y, 34, function() change(-1) end)
    p.next = button(">", x+114, y, 34, function() change(1) end)
    p.text = label(ui, x+34, y+6, 80, nil, "CENTER")
    function p:update(page, pages)
        self.text:SetText(page .. " / " .. pages)
        self.prev:SetEnabled(page > 1)
        self.next:SetEnabled(page < pages)
    end
    function p:wheel(delta)
        if delta < 0 and self.next:IsEnabled() then change(1) end
        if delta > 0 and self.prev:IsEnabled() then change(-1) end
    end
    return p
end

local function balance(guid, player)
    local s = Prospect.session
    if guid == s.guid and (s.moneyPending or not s.moneyReady) then return "Checking gold" end
    if not player.moneyConfirmed then return "Unverified gold" end
    return (guid == s.guid and "Active   " or "Last known   ") .. money(player.copper)
end

local function roster()
    local s = Prospect.session
    local list, count, old = {}, 0, false
    if s then
        for _, guid in ipairs(Store.Keys(s.roster)) do
            local player = s.roster[guid]
            local selected = selection[guid] or {}
            for id in pairs(selected) do
                local p = player.professions[id]
                if not p or p.status ~= "complete" then selected[id] = nil end
            end
            if not next(player.professions) then list[#list+1] = {guid=guid} end
            for _, id in ipairs(Store.Keys(player.professions)) do
                local p = player.professions[id]
                list[#list+1] = {guid=guid, id=id, selected=selected[id]}
                if selected[id] then
                    count = count + 1
                    old = old or stale(p.completeAt) or (shared and guid ~= s.guid and stale(player.moneyAt))
                end
            end
        end
    end
    ui.entries, ui.selected, ui.stale = list, count, old
    local pages = math.max(1, math.ceil(#list / rosterSize))
    rosterPage = math.min(rosterPage, pages)
    ui.rosterPager:update(rosterPage, pages)
    for i, b in ipairs(ui.owners) do
        local entry = list[(rosterPage-1)*rosterSize+i]
        b.entry = entry
        if entry then
            local player = s.roster[entry.guid]
            local p = player.professions[entry.id]
            local enabled = p and p.status == "complete"
            b.mark:SetText(enabled and (entry.selected and mint .. "[x]" or muted .. "[ ]") or muted .. "—")
            b.bg:SetColorTexture(0.07, entry.selected and 0.22 or 0.116, entry.selected and 0.22 or 0.155, 1)
            local title = player.name .. "   /   " .. (p and p.name or "No professions")
            b.title:SetText((entry.selected and mint or gold) .. title)
            b.funds:SetText(muted .. balance(entry.guid, player))
            if enabled then
                local scan = (stale(p.completeAt) and gold .. "Old  " or "") .. stamp(p.completeAt)
                b.detail:SetText(#Store.Keys(p.recipes) .. " recipes   •   " .. scan)
            else
                b.detail:SetText(muted .. (p and p.status or player.status))
            end
            b.tip = title .. "\n" .. balance(entry.guid, player) .. "   " .. stamp(player.moneyAt)
                .. (p and ("\nSkill " .. p.level .. "/" .. p.max .. "   •   Last full scan " .. stamp(p.completeAt)) or "")
                .. (enabled and "\nClick to include or remove this profession."
                    or "\nOpen this profession on its owner for a full scan.")
            b:Show()
        else
            b:Hide()
        end
    end
    ui.selection:SetText(count .. " selected" .. (old and gold .. "    •    Data over 24h old" or ""))
    ui.shared:SetText((shared and "[x] " or "[ ] ") .. "Include offline gold")
    local available = s and Market.Funds(s, selection, shared)
    ui.funds:SetText(s and (shared and "Shared limit   " or "Active gold   ") .. money(available)
        or "Waiting for character data")
    if available and not ui.editedBudget then
        ui.fields.budget:SetText(money(available))
        ui.fields.budget:SetCursorPosition(0)
    end
end

local function profitText(value)
    return (value < 0 and red or mint) .. money(value)
end

local function drawRow(b, entry)
    local r = entry.recipe
    local owner = Prospect.session.roster[r.guid]
    local skill = owner.professions[r.profession]
    local group = owner.name .. "  /  " .. (skill and skill.name or "Unknown profession")
    local name = r.name or (r.id and "Recipe #" .. r.id) or "Profession"
    b.title:SetText(name)
    local icon = r.output and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(r.output)
    b.icon:SetTexture(icon or 134400)
    b.tip = gold .. name .. "|r   #" .. (r.id or "—") .. "\n" .. group .. "   •   " .. stamp(r.scannedAt)
    local inventory = r.inventory
    local owned = ""
    if inventory then
        b.tip = b.tip .. ("\nTSM owned   %d   •   Bags, bank, mail %d   •   AH %d"):format(
            inventory.total, inventory.stored, inventory.listed)
        if inventory.total > 0 then
            owned = ("Owned %d   •   "):format(inventory.total)
            if entry.originalUnits then
                b.tip = b.tip .. ("\nOriginal target %d units   •   Still needed %d"):format(
                    entry.originalUnits, math.max(0, entry.originalUnits - inventory.total))
            end
        end
    end
    if entry.mean then
        b.tip = b.tip .. ("\nPersonal demand in %d days   %.5f units"):format(plan.hours/24, entry.mean)
            .. (entry.rounded and ("   •   Rounded to " .. math.ceil(entry.mean)) or "")
            .. ("\nChance of at least one sale   %.2f%%"):format(100 * (1 - math.exp(-entry.mean)))
    end
    if entry.reason then
        b.reason:SetText(gold .. entry.reason)
        b.detail:SetText(muted .. owned .. group)
        b.tip = b.tip .. "\n" .. entry.reason
        if entry.coveredPending then
            b.tip = b.tip .. gold .. "\nAlready queued   " .. entry.coveredPending .. " batches. Review in TSM."
        end
        if entry.fullBatch then
            b.tip = b.tip .. "\nOne batch if all units sell   " .. money(entry.fullBatch) .. " profit"
        end
        if entry.reason == "TSM inventory unavailable" then
            b.tip = b.tip .. "\nCheck TSM inventory tracking and recalculate."
        elseif entry.reason == "unknown binding" then
            b.tip = b.tip .. "\nWait for item data to load, then calculate again."
        elseif entry.reason:find("missing") then
            b.tip = b.tip .. "\nCheck the profession scan and TSM Desktop App sync."
        end
        for _, col in ipairs(b.cols) do col:SetText("") end
    else
        b.reason:SetText("")
        b.cols[1]:SetText(entry.batches .. " / " .. entry.units)
        b.cols[2]:SetText(money(entry.spend))
        b.cols[3]:SetText(profitText(entry.profit))
        b.cols[4]:SetText(entry.pending and (entry.pending .. " / +" .. entry.add) or gold .. "? / ?")
        local tag = entry.speculative and "SPECULATIVE" or entry.rounded and "ROUNDED"
        local prefix = tag and (gold .. tag .. "   •   ") or ""
        b.detail:SetText(prefix .. muted .. owned .. ("%s   •   %s   •   %.3f/day   •   %.1f%% ROI   •   %s"):format(
            group, r.priceSource, r.daily, entry.roi * 100, duration(entry.ms)))
        if tag then b.tip = b.tip .. "\n" .. gold .. tag .. "|r" end
        b.tip = b.tip .. ("\nIf all sell   %s profit   •   %.2f%% ROI"):format(
                money(entry.fullProfit), 100 * entry.fullProfit / entry.spend)
        b.tip = b.tip .. ("\n%d crafts produce %d units   •   %.2f expected sales"):format(
            entry.batches, entry.units, entry.sold) .. "\nMaterial cost per craft   " .. money(r.cost)
            .. "\n" .. r.priceSource .. " per unit   " .. money(r.price)
            .. "\nTSM Crafting per unit   " .. money(r.crafting)
            .. ("\nRegional sales per house   %.3f/day\nExpected profit   %.2fc   •   ROI %.2f%%"):format(
                r.daily, entry.profit, entry.roi * 100)
            .. "\nCrafting time   " .. duration(entry.ms)
            .. (entry.pending and ("\nPending " .. entry.pending .. "   •   Proposed addition " .. entry.add
                .. "   •   Extra already queued " .. entry.extra) or "\nQueue comparison unavailable.")
    end
    b:Show()
end

local function results(message)
    ui.report:Hide()
    ui.copy:SetEnabled(plan ~= nil and not queueCheck)
    ui.check:SetEnabled(plan ~= nil and #plan.rows > 0 and not queueCheck)
    local ready = plan and plan.check and plan.check.ready and not queueCheck
    ui.send:SetEnabled(ready and plan.check.additions > 0 or false)
    local data = plan and (skipped and plan.skipped or plan.rows) or {}
    local pages = math.max(1, math.ceil(#data / pageSize))
    planPage = math.min(planPage, pages)
    ui.planPager:update(planPage, pages)
    ui.recipes:SetText("Plan (" .. (plan and #plan.rows or 0) .. ")")
    ui.excluded:SetText("Skipped (" .. (plan and #plan.skipped or 0) .. ")")
    ui.recipes:SetEnabled(plan ~= nil and skipped)
    ui.excluded:SetEnabled(plan ~= nil and not skipped)
    ui.head:SetText(skipped and "SKIPPED RECIPE" or "RECIPE")
    ui.why:SetText(skipped and "REASON" or "")
    for _, h in ipairs(ui.headers) do h:SetShown(not skipped) end
    for i, b in ipairs(ui.lines) do
        local index = (planPage-1)*pageSize+i
        local entry = data[index]
        if entry then
            drawRow(b, entry)
            if not skipped and plan.check then
                b.tip = b.tip .. "\n" .. gold .. "TSM check   " .. plan.check.details[index]
            end
        else
            b:Hide()
        end
    end
    local totals = plan and {money(plan.spend), money(plan.remaining), profitText(plan.profit),
        plan.roi and ("%.2f%%"):format(plan.roi*100) or "—", duration(plan.ms)} or {}
    for i, value in ipairs(ui.metrics) do value:SetText(totals[i] or "—") end
    ui.calculate:SetText(job and "Cancel" or "Calculate")
    ui.calculate:SetEnabled(Prospect.session ~= nil)
    local empty = ""
    if not Prospect.session then
        empty = ui.startup or "Waiting for character data"
    elseif job then
        empty = "Reading TSM prices…"
    elseif plan and #data == 0 then
        if skipped then
            empty = "No recipes were excluded."
        elseif plan.approximate then
            empty = "Search incomplete. Try fewer professions or a lower craft cap."
        else
            empty = "No eligible profitable crafts. See Skipped for reasons."
        end
    elseif not plan then
        empty = "Select saved professions and click Calculate.\nOpen an unscanned profession once on its owner to include it."
    end
    ui.empty:SetText(empty)
    local status = ""
    if plan then
        status = plan.approximate and gold .. "Approximate" or mint .. "Calculated " .. stamp(plan.at)
        if next(plan.limits) then status = status .. "   •   Search limit" end
        if plan.speculative then
            status = status .. gold .. ("   •   %d speculative (%s)"):format(plan.stockCount, money(plan.stockSpend))
        end
        if plan.offlineFunds then status = status .. gold .. "   •   Uses offline gold" end
    end
    ui.status:SetText(message or status)
    local advice = muted .. "TSM inventory included\nBags, bank, mail and auctions"
    if plan then
        advice = mint .. ("TSM stock covers %d units\nacross %d planned items"):format(plan.coveredUnits, plan.affectedOutputs)
        if plan.coveredPending > 0 then
            advice = advice .. gold .. ("\nReview %d covered batches in TSM"):format(plan.coveredPending)
        elseif plan.inventoryMissing > 0 then
            advice = advice .. gold .. ("\nInventory unavailable for %d items"):format(plan.inventoryMissing)
        end
    elseif speculative and roundUp then
        advice = gold .. "Rounded rows bypass the stock cap."
    end
    ui.advice:SetText(advice)
    local hint = "Read only   •   No verified TSM queue writer."
    if ready then
        hint = ("Private adapter   •   Add %d batches   •   Keep higher counts"):format(plan.check.additions)
    elseif queueCheck and queueCheck.sending then
        hint = "Rechecking prices, inventory and recipes before sending…"
    elseif TSM_API and TSM_API.ProspectV1 then
        hint = plan and plan.check and "Sending blocked. Review Check TSM results."
            or "Private adapter   •   Check TSM before sending."
    end
    ui.queue:SetText(hint
        .. (plan and plan.queueUnknown and gold .. "   Some counts unknown." or ""))
end

local function makeReport()
    local frame = CreateFrame("Frame", nil, ui, "BackdropTemplate")
    frame:SetPoint("TOPLEFT", 323, -349)
    frame:SetSize(651, 274)
    frame:SetFrameLevel(ui:GetFrameLevel()+5)
    frame:EnableMouse(true)
    frame:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8"})
    frame:SetBackdropColor(0.045, 0.075, 0.105, 1)
    label(frame, 12, 12, 500, "GameFontNormal"):SetText("Press Ctrl+C to copy. Names and balances are omitted.")
    local back = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    back:SetPoint("TOPRIGHT", -8, -5)
    back:SetSize(95, 25)
    back:SetText("Back")
    back:SetScript("OnClick", function() frame:Hide() end)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -42)
    scroll:SetPoint("BOTTOMRIGHT", -34, 12)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal)
    box:SetSize(595, 1)
    box:SetMaxLetters(0)
    box:SetScript("OnEscapePressed", function() frame:Hide() end)
    box:SetScript("OnTextChanged", function(self, user) if user then self:SetText(self.original) end end)
    scroll:SetScrollChild(box)
    frame:SetScript("OnHide", function() box:ClearFocus() end)
    ui.report = frame
    local function showSummary(text)
        frame:Show()
        box.original = text or Preview.Report(plan)
        box:SetText(box.original)
        box:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
        box:SetFocus()
        box:HighlightText()
    end
    ui.showSummary = showSummary
    ui.copy = button("Copy summary", 598, 353, 139, function() showSummary() end)
end

local function reset(message)
    plan, job, recheck, elapsed, queueCheck = nil, nil, nil, 0, nil
    planPage, skipped = 1, false
    for _, field in pairs(ui.fields) do field.caption:SetText(field.title) end
    ui.roundUp:SetText((roundUp and "[x] " or "[ ] ") .. "Round up demand")
    ui.speculative:SetText((speculative and "[x] " or "[ ] ") .. "Speculative stock")
    for _, key in ipairs({"stockTarget","stockBps"}) do
        local field = ui.fields[key]
        if not speculative then field:ClearFocus() end
        field:EnableMouse(speculative)
        field:SetAlpha(speculative and 1 or 0.45)
        field.caption:SetAlpha(speculative and 1 or 0.45)
    end
    results(message)
end

local function changeSelection()
    roster()
    reset()
end

local function selectAll(include)
    selection = {}
    if include and Prospect.session then
        for _, entry in ipairs(ui.entries) do
            local guid, id = entry.guid, entry.id
            local p = Prospect.session.roster[guid].professions[id]
            if p and p.status == "complete" then
                selection[guid] = selection[guid] or {}
                selection[guid][id] = true
            end
        end
    end
    changeSelection()
end

local function toggleOwner(b)
    local guid, id = b.entry.guid, b.entry.id
    local p = Prospect.session.roster[guid].professions[id]
    if not p or p.status ~= "complete" then
        ui.status:SetText(gold .. "Open this profession on its owner for a complete scan.")
        return
    end
    selection[guid] = selection[guid] or {}
    selection[guid][id] = not selection[guid][id] or nil
    changeSelection()
end

local function fail(message, key)
    reset(red .. message)
    if key then
        local field = ui.fields[key]
        field.caption:SetText(red .. field.title)
        field:SetFocus()
        field:HighlightText()
    end
end

local function calculate()
    if job then reset("Calculation canceled."); return end
    saveSettings()
    reset()
    if ui.selected == 0 then return fail("Select at least one fully scanned profession.") end
    local values = {}
    for key, field in pairs(ui.fields) do
        field:ClearFocus()
        values[key] = field:GetText()
    end
    local controls, key, err = Preview.Parse(values, shared, roundUp, speculative)
    if not controls then return fail(err, key) end
    job, err = Market.Begin(Prospect.session, selection, controls)
    if not job then
        if err == "insufficient confirmed funds" then return fail("Budget exceeds available gold.", "budget") end
        if err == "active funds unconfirmed" then return fail("Wait for active gold to be confirmed.") end
        return fail(err)
    end
    results("Preparing prices…")
end

local function checkQueue(send)
    if not plan or queueCheck then return end
    local _, _, _, interface = GetBuildInfo()
    local version = C_AddOns.GetAddOnMetadata("TradeSkillMaster", "Version")
    local err
    if send then
        queueCheck, err = Prospect.BeginQueueSend(plan, Prospect.session, TSM_API, interface, version)
    else
        queueCheck, err = Prospect.BeginQueueCheck(plan, Prospect.session.guid, TSM_API, interface, version, Prospect.session)
    end
    if not queueCheck then return reset(gold .. err) end
    plan.check = nil
    results(send and "Validating before send…" or "Checking TSM materials…")
end

local function update(_, dt)
    if job then
        local ok, result, err = pcall(job.Step, job, 10)
        if not ok or result == nil then return fail(err or "Market read failed. Check TSM and try again.") end
        if result == false then
            ui.status:SetText(("Pricing %d / %d recipes"):format(job.done, job.total))
            return
        end
        plan, job = result, nil
        plan.at = time()
        Preview.Compare(plan, TSM_API)
        results()
    elseif queueCheck then
        local ok, checked, err = pcall(queueCheck.Step, queueCheck)
        if not ok then return reset(gold .. "TSM check failed. Review queue before retrying.") end
        if checked == nil then return reset(gold .. err) end
        if not checked then
            if queueCheck.sending then return end
            ui.status:SetText(("Checking TSM materials   %d / %d"):format(queueCheck.done, queueCheck.total))
            return
        end
        if checked.sent then
            reset(checked.title)
            ui.showSummary(checked.summary)
            return
        end
        plan.check, queueCheck = checked, nil
        results()
        ui.showSummary()
    elseif plan then
        elapsed = elapsed + dt
        if elapsed >= 10 then
            elapsed = 0
            local _, signature = Preview.Queue(TSM_API)
            if signature ~= plan.queueSignature then return reset(gold .. "Queue changed. Calculate again.") end
            if not recheck then recheck = Market.CheckQuotes(TSM_API, plan.checks) end
        end
        if recheck then
            local same, reason = recheck(20)
            if same == false then return reset(gold .. reason) end
            if same then recheck = nil end
        end
    end
end

local function makeField(i, field)
    local x, y = 327 + ((i-1)%3)*216, 67 + math.floor((i-1)/3)*51
    local key = field[1]
    local width = 188
    if key == "days" then x, width = 327, 99 end
    if key == "stockTarget" then x, width = 650, 144 end
    if key == "stockBps" then x, width = 817, 132 end
    local box = CreateFrame("EditBox", nil, ui, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", x+6, -y-17)
    box:SetSize(width, 24)
    box:SetAutoFocus(false)
    box:SetMaxLetters(24)
    box:SetText(field[3])
    box.caption, box.title = label(ui, x, y, width+15, "GameFontNormal"), field[2]
    box.caption:SetText(box.title)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus(); calculate() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTabPressed", function(self)
        local count = speculative and #Preview.fields or #Preview.fields - 2
        local pos = (i - 1 + (IsShiftKeyDown() and -1 or 1)) % count + 1
        self:ClearFocus()
        local nextBox = ui.fields[Preview.fields[pos][1]]
        nextBox:SetFocus()
        nextBox:HighlightText()
    end)
    box:SetScript("OnTextChanged", function(_, user)
        if not user then return end
        if key == "budget" then ui.editedBudget = true end
        reset()
    end)
    box.tip = field[4]
    box:SetScript("OnEnter", tooltip)
    box:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ui.fields[key] = box
end

local function createPanel()
    ui = CreateFrame("Frame", "WoWProspectPlanner", UIParent, "BackdropTemplate")
    ui:SetSize(1000, 722)
    ui:SetScale(math.min(1, (UIParent:GetWidth()-20)/1000, (UIParent:GetHeight()-20)/722))
    ui:SetPoint("CENTER")
    ui:SetFrameStrata("MEDIUM")
    ui:SetToplevel(true)
    ui:SetClampedToScreen(true)
    ui:SetMovable(true)
    ui:EnableMouse(true)
    ui:RegisterForDrag("LeftButton")
    ui:SetScript("OnDragStart", ui.StartMoving)
    ui:SetScript("OnDragStop", ui.StopMovingOrSizing)
    ui:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8", edgeFile="Interface/Tooltips/UI-Tooltip-Border",
        edgeSize=14, insets={left=3,right=3,top=3,bottom=3}})
    ui:SetBackdropColor(0.03, 0.055, 0.08, 0.99)
    ui:SetBackdropBorderColor(0.38, 0.65, 0.62)
    table.insert(UISpecialFrames, "WoWProspectPlanner")
    local close = CreateFrame("Button", nil, ui, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -7, -9)
    label(ui, 24, 19, 305, "GameFontNormalLarge"):SetText("WoW Prospect   " .. mint .. "Crafting plan")
    label(ui, 327, 22, 425):SetText(muted .. "Forecast uses original demand    •    5% auction cut")
    button("Snapshots & reports", 774, 14, 176, function() Prospect.TogglePanel(ui.startup, true) end)
    fill(ui, 20, 51, 960, 1, 0.2, 0.36, 0.39)
    fill(ui, 305, 66, 1, 580, 0.16, 0.25, 0.29)
    label(ui, 23, 70, 141, "GameFontNormalLarge"):SetText("Professions")
    button("All", 169, 65, 55, function() selectAll(true) end)
    button("Clear", 226, 65, 61, function() selectAll(false) end)
    ui.selection = label(ui, 24, 99, 266)
    ui.owners, ui.fields, ui.lines, ui.headers, ui.metrics = {}, {}, {}, {}, {}
    for i = 1, rosterSize do
        local b = slot(21, 123+(i-1)*60, 267, 57)
        b.mark = label(b, 9, 8, 24)
        b.title = label(b, 35, 7, 225)
        b.detail = label(b, 35, 24, 225, "GameFontHighlightSmall")
        b.funds = label(b, 35, 40, 225, "GameFontHighlightSmall")
        b:SetScript("OnClick", toggleOwner)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel", function(_, delta) ui.rosterPager:wheel(delta) end)
        ui.owners[i] = b
    end
    ui.rosterPager = pager(80, 553, function(delta) rosterPage = rosterPage + delta; roster() end)
    ui.advice = label(ui, 24, 597, 262, "GameFontHighlight", "CENTER")
    ui.advice:SetWordWrap(true)
    for i, field in ipairs(Preview.fields) do makeField(i, field) end
    ui.roundUp = button("", 450, 163, 182, function() roundUp = not roundUp; reset() end)
    ui.roundUp.tip = "Round positive personal demand up before testing expected returns. Rounded rows use the main budget. Forecasts still use actual volume."
    ui.speculative = button("", 450, 190, 182, function() speculative = not speculative; reset() end)
    ui.speculative.tip = "Try slow sellers that pass profit and ROI if all units sell. Expected profit may be negative."
    for _, b in ipairs({ui.roundUp, ui.speculative}) do
        b:SetScript("OnEnter", tooltip)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    ui.shared = button("", 324, 229, 183, function() shared = not shared; changeSelection() end)
    ui.funds = label(ui, 520, 235, 298)
    ui.calculate = button("Calculate", 825, 227, 147, calculate)
    ui.calculate:SetHeight(29)
    ui.status = label(ui, 327, 264, 646)
    for i, title in ipairs({"Spend", "Remaining", "Expected profit", "ROI", "Craft time"}) do
        local x = 325+(i-1)*130
        fill(ui, x, 289, 127, 53, 0.075, 0.145, 0.175)
        label(ui, x+3, 297, 121, "GameFontHighlightSmall", "CENTER"):SetText(muted .. title)
        ui.metrics[i] = label(ui, x+2, 317, 123, "GameFontHighlight", "CENTER")
    end
    ui.recipes = button("Plan", 324, 353, 124, function() skipped, planPage = false, 1; results() end)
    ui.excluded = button("Skipped", 450, 353, 138, function() skipped, planPage = true, 1; results() end)
    ui.planPager = pager(824, 353, function(delta) planPage = planPage + delta; results() end)
    makeReport()
    ui.head = label(ui, 333, 392, 185, "GameFontNormalSmall")
    ui.why = label(ui, 570, 392, 250, "GameFontNormalSmall")
    local columns = {{"Crafts / Units", 204, 92}, {"Cost", 297, 105}, {"Profit", 404, 110}, {"Pending / Add", 516, 123}}
    for j, spec in ipairs(columns) do
        local h = label(ui, 325+spec[2], 392, spec[3], "GameFontNormalSmall", "RIGHT")
        h:SetText(spec[1])
        ui.headers[j] = h
    end
    for i = 1, pageSize do
        local b = slot(325, 411+(i-1)*51, 647, 48)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel", function(_, delta) ui.planPager:wheel(delta) end)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(30, 30)
        b.icon:SetPoint("TOPLEFT", 8, -9)
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.title = label(b, 47, 7, 158)
        b.detail = label(b, 47, 27, 592, "GameFontHighlightSmall")
        b.reason = label(b, 245, 7, 394)
        b.cols = {}
        for j, spec in ipairs(columns) do
            b.cols[j] = label(b, spec[2], 7, spec[3], "GameFontHighlight", "RIGHT")
        end
        ui.lines[i] = b
    end
    ui.empty = label(ui, 334, 483, 635, "GameFontHighlight", "CENTER")
    ui.empty:SetWordWrap(true)
    label(ui, 327, 629, 653, "GameFontHighlightSmall"):SetText(
        muted .. "Sales/day are regional per house. TSM inventory may be stale. Reagent availability is unknown.")
    fill(ui, 20, 659, 960, 1, 0.2, 0.36, 0.39)
    ui.queue = label(ui, 24, 684, 626)
    ui.check = button("Check TSM", 666, 677, 150, function() checkQueue(false) end)
    ui.check.tip = "Read the queue and compare materials per batch. This never sends crafts."
    ui.check:SetScript("OnEnter", tooltip)
    ui.check:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ui.send = button("Send to TSM", 824, 677, 148, function() checkQueue(true) end)
    ui.send:Disable()
    ui:SetScript("OnUpdate", update)
    ui:RegisterEvent("PLAYER_LOGOUT")
    ui:SetScript("OnEvent", saveSettings)
    ui:SetScript("OnHide", function()
        saveSettings()
        for _, box in pairs(ui.fields) do box:ClearFocus() end
        plan, job, recheck, queueCheck = nil, nil, nil, nil
    end)
end

function Prospect.RefreshPanel()
    if not ui or not ui:IsShown() then return end
    if not ui.settingsDB and Prospect.session then
        restoreSettings()
        return changeSelection()
    end
    roster()
    if job or plan then reset(gold .. "Character data refreshed. Calculate again.") else results() end
end

function Prospect.TogglePanel(startup, snapshots)
    if Prospect.ViewerShown() then
        Prospect.ToggleViewer(startup)
        if snapshots then return end
    end
    if ui and ui:IsShown() then
        ui:Hide()
        if not snapshots then return end
    end
    if snapshots then return Prospect.ToggleViewer(startup) end
    if not ui then createPanel() end
    ui.startup = startup
    restoreSettings()
    ui:Show()
    ui:Raise()
    changeSelection()
end
