local _, Prospect = ...
local Store = Prospect.Store
local revision, open = 0, false

local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

-- A zero during login or logout can be a transient client value. Preserve the
-- last confirmed amount while waiting, including its original timestamp.
local moneyDelays = {1, 2, 4, 8, 15}
local function refreshMoney()
    local session = Prospect.session
    session.moneyRevision = (session.moneyRevision or 0) + 1
    local ticket = session.moneyRevision
    local function read(attempt)
        if ticket ~= session.moneyRevision or session.closing then return end
        local copper = safe(GetMoney)
        local valid = type(copper) == "number" and copper >= 0
        local delay = moneyDelays[attempt]
        if session.moneyReady then
            -- After a positive reading, confirm a newly empty purse once.
            if attempt > 1 then delay = nil end
        end
        if delay and (not valid or copper == 0) then
            session.moneyPending = true
            C_Timer.After(delay, function() read(attempt + 1) end)
        else
            session.moneyPending = false
            if valid then
                Store.Money(session, copper, time())
                session.moneyReady = true
            end
        end
        Prospect.RefreshViewer()
    end
    read(1)
end

local function readSkills()
    local skills, valid = {}, true
    -- Secondary professions can appear after empty positions.
    for _, slot in pairs({ GetProfessions() }) do
        local name, _, level, maximum, _, _, id = GetProfessionInfo(slot)
        if type(id) == "number" and id > 0 and name and level and maximum then
            skills[id] = { name = name, level = level, max = maximum }
        else
            valid = false
        end
    end
    return skills, valid
end

local function identify(info, skills)
    if not info then return end
    if skills[info.parentProfessionID] then return info.parentProfessionID end
    if skills[info.professionID] then return info.professionID end
    local name = info.parentProfessionName or info.professionName
    for id, skill in pairs(skills) do
        if skill.name == name then return id end
    end
end

local function source(trade, skills)
    if not trade or not trade.GetAllRecipeIDs or not trade.GetRecipeInfo then return false end
    for _, query in ipairs({"IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting", "IsDataSourceChanging"}) do
        if trade[query] and safe(trade[query]) ~= false then return false end
    end
    local base = identify(safe(trade.GetBaseProfessionInfo), skills)
    return true, base, open and base and safe(trade.IsTradeSkillReady) == true
end

local function recipeRecord(trade, id, info)
    local spell = C_Spell and safe(C_Spell.GetSpellInfo, id)
    local recipe = { id = id, name = info.name, castMs = spell and spell.castTime,
        unavailable = info.disabled, cooldown = safe(trade.GetRecipeCooldown, id) }
    local schema = safe(trade.GetRecipeSchematic, id, false)
    if not schema then return recipe end
    recipe.output, recipe.min, recipe.max = schema.outputItemID, schema.quantityMin, schema.quantityMax
    recipe.reagents = {}
    for _, slot in ipairs(schema.reagentSlotSchematics or {}) do
        local options = {}
        for _, reagent in ipairs(slot.reagents or {}) do
            options[#options + 1] = { item = reagent.itemID, currency = reagent.currencyID }
        end
        recipe.reagents[#recipe.reagents + 1] = {
            required = slot.required, kind = slot.reagentType, quantity = slot.quantityRequired, options = options,
        }
    end
    recipe.details = schema.reagentSlotSchematics ~= nil
    return recipe
end

-- Stage each scan off the saved tables. Abandon it if the profession source changes.
local function scan(ticket)
    if ticket ~= revision then return end
    local session, trade = Prospect.session, C_TradeSkillUI
    local ok, skills, valid = pcall(readSkills)
    if not ok then skills, valid = {}, false end
    Store.Skills(session, skills, valid, time())
    Prospect.RefreshViewer()
    local usable, base, ready = source(trade, skills)
    if not usable or not next(skills) then
        session.scan = usable and "No readable professions" or "Profession source unavailable or external"
        return
    end
    local ids = safe(trade.GetAllRecipeIDs)
    if type(ids) ~= "table" or #ids == 0 then
        session.scan = "No recipe IDs available"
        return
    end
    local staged, unlearned, index, complete = {}, {}, 1, ready and valid
    local learned, unresolved, unreadable = 0, 0, 0
    session.scan = "Scanning " .. #ids .. " recipe IDs"
    if base then staged[base] = {} end
    local function step()
        if ticket ~= revision then return end
        local active, current, stillReady = source(trade, skills)
        if not active or base ~= current or (ready and not stillReady) then return end
        for _ = 1, 32 do
            local id = ids[index]
            if not id then
                if index <= #ids then complete, index = false, #ids + 1 end
                break
            end
            index = index + 1
            local info = safe(trade.GetRecipeInfo, id)
            if not info or info.learned == nil then
                unreadable = unreadable + 1
                complete = false
            elseif info.learned == false then
                unlearned[id] = true
            elseif info.learned and not info.isDummyRecipe and not info.isRecraft then
                learned = learned + 1
                local owner = safe(trade.GetProfessionInfoByRecipeID, id)
                local skill = identify(owner, skills)
                if not owner and ready then skill = base end
                if skill ~= base then complete = false end
                if skill then
                    local record = recipeRecord(trade, id, info)
                    staged[skill] = staged[skill] or {}
                    staged[skill][id] = record
                    if not record.details then complete = false end
                else
                    unresolved = unresolved + 1
                end
            end
        end
        if index <= #ids then
            C_Timer.After(0, step)
            return
        end
        for skill, records in pairs(staged) do
            local p = session.player.professions[skill]
            local replace = complete and skill == base
            for id in pairs(p.recipes) do
                if not records[id] and not unlearned[id] then replace = false end
            end
            -- A post-close refresh may still expose the previous list. Keep
            -- its verification status unless new learned IDs are discovered.
            local changed = false
            for id in pairs(records) do
                if not p.recipes[id] then changed = true; break end
            end
            if open or changed or not p.completeAt then
                Store.Recipes(p, records, replace, time())
            end
        end
        session.scan = ("%d visible, %d learned, %d unmapped, %d unreadable, profession window %s"):format(
            #ids, learned, unresolved, unreadable, open and "open" or "closed")
        Prospect.RefreshViewer()
    end
    step()
end

local function schedule(delay)
    revision = revision + 1
    local ticket = revision
    C_Timer.After(delay, function() scan(ticket) end)
end

local function onEvent(_, event)
    if event == "PLAYER_LOGOUT" then
        Prospect.session.closing = true
        revision = revision + 1
        return
    end
    if event == "PLAYER_ENTERING_WORLD" and Prospect.session.moneyReady then return end
    if event == "PLAYER_MONEY" or event == "PLAYER_ENTERING_WORLD" then
        refreshMoney()
        return
    end
    if event == "SKILL_LINES_CHANGED" then
        local session = Prospect.session
        session.changeObserved = session.bookSeen
        C_Timer.After(1.5, function()
            if session.pending ~= nil and session.player.status == "incomplete" then schedule(0) end
        end)
    end
    if event == "TRADE_SKILL_DATA_SOURCE_CHANGING" then
        revision = revision + 1
        return
    end
    if event == "TRADE_SKILL_SHOW" then open = true end
    if event == "TRADE_SKILL_CLOSE" then open = false end
    schedule(0.35)
end

-- Forever sometimes reports an empty realm at login. A market can also be
-- identified by the client's ruleset, but never guess Normal on missing data.
local function marketName()
    local realm = safe(GetRealmName)
    if realm and realm ~= "" then return realm end
    local normalized = safe(GetNormalizedRealmName)
    if normalized and normalized ~= "" then return normalized end
    local query = C_GameRules and C_GameRules.IsGameRuleActive
    local rules = Enum and Enum.GameRule
    if not query or not rules then return end
    local hardcore = safe(query, rules.HardcoreRuleset)
    local pvp = safe(query, rules.PvPRuleset)
    local rp = safe(query, rules.RPRuleset)
    if hardcore == true then return "Hardcore" end
    if hardcore ~= false or type(pvp) ~= "boolean" or type(rp) ~= "boolean" then return end
    if rp then return pvp and "Roleplay PvP" or "Roleplay" end
    return pvp and "PvP" or "Normal"
end

function Prospect.StartSnapshots()
    if Prospect.session then return end
    local _, _, _, interface = GetBuildInfo()
    if tonumber(interface) ~= 16001 then return "Unsupported client interface " .. tostring(interface) end
    local guid, faction = safe(UnitGUID, "player"), safe(UnitFactionGroup, "player")
    if not guid or guid == "" then return "Waiting for character ID." end
    if not faction or faction == "" then return "Waiting for faction." end
    local name, surname = UnitName("player")
    if not name or name == "" then return "Waiting for character name." end
    if name and surname and surname ~= "" then name = name .. " " .. surname end
    local region, realm = safe(GetCurrentRegion), marketName()
    if not region or region == 0 then return "Waiting for region." end
    if not realm then return "Waiting for realm or Forever ruleset." end
    local scope = table.concat({"Forever", region, realm, faction}, " / ")
    local session, err = Store.Open(WoWProspectDB, scope, guid, name)
    if not session then return err end
    WoWProspectDB, Prospect.session = session.db, session
    refreshMoney()
    local frame = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_MONEY", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "SKILL_LINES_CHANGED",
            "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_LIST_UPDATE",
            "TRADE_SKILL_DATA_SOURCE_CHANGING", "TRADE_SKILL_DATA_SOURCE_CHANGED", "NEW_RECIPE_LEARNED"}) do
        pcall(frame.RegisterEvent, frame, event)
    end
    frame:SetScript("OnEvent", onEvent)
    schedule(0)
    C_Timer.After(3, function() schedule(0.1) end)
end
