local _, Prospect = ...
local Store = {}
Prospect.Store = Store

function Store.Open(db, scope, guid, name)
    if db == nil then db = { version = 1, markets = {} } end
    if type(db) ~= "table" or db.version ~= 1 or type(db.markets) ~= "table" then
        return nil, "Unsupported snapshot data. Existing data left untouched."
    end
    local roster = db.markets[scope] or {}
    db.markets[scope] = roster
    local player = roster[guid] or { professions = {}, status = "unscanned" }
    roster[guid], player.name = player, name
    return { db = db, roster = roster, player = player, scope = scope, guid = guid }
end

function Store.Money(session, copper, now)
    if type(copper) == "number" and copper >= 0 then
        session.player.copper, session.player.moneyAt = copper, now
        session.player.moneyConfirmed = true
    end
end

-- An incomplete profession book can update known skills but cannot remove a profession.
-- Confirm a shrinking roster twice within this session before accepting it.
function Store.Skills(session, skills, readable, now)
    local player, missing = session.player, {}
    for id, skill in pairs(skills) do
        local p = player.professions[id] or { id = id, recipes = {}, status = "unscanned" }
        p.name, p.level, p.max, p.skillAt = skill.name, skill.level, skill.max, now
        player.professions[id] = p
    end
    for id in pairs(player.professions) do
        if not skills[id] then missing[#missing + 1] = id end
    end
    table.sort(missing)
    if not readable then
        session.pending, player.status = nil, "incomplete"
        return
    end
    -- Login can return the same incomplete book repeatedly. A removal also
    -- requires a skill-change event after seeing the old book in this session.
    if #missing > 0 and not session.changeObserved then
        player.status = "incomplete"
        return
    end
    if #missing > 0 or not next(skills) then
        local key = table.concat(missing, ",")
        if session.pending ~= key then
            session.pending, player.status = key, "incomplete"
            return
        end
    end
    for _, id in ipairs(missing) do player.professions[id] = nil end
    session.pending, session.bookSeen, session.changeObserved = nil, true, false
    if not next(skills) then session.pending = "" end
    player.status, player.skillsAt = next(skills) and "known" or "empty", now
end

function Store.Recipes(profession, records, complete, now)
    if complete then
        profession.recipes, profession.completeAt = records, now
        profession.status = next(records) and "complete" or "empty"
    else
        for id, recipe in pairs(records) do
            local old = profession.recipes[id]
            if not old or recipe.details or not old.details then profession.recipes[id] = recipe end
        end
        profession.status = "incomplete"
    end
    profession.checkedAt = now
end

function Store.Keys(records)
    local keys = {}
    for key in pairs(records) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end
