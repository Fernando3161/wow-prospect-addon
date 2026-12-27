local _, Prospect = ...
local loginRecipes

local function emit(message)
    print("|cff46c8acWoW Prospect|r " .. message)
end

local function version(name)
    if not C_AddOns.IsAddOnLoaded(name) then return "not loaded" end
    return C_AddOns.GetAddOnMetadata(name, "Version") or "unknown"
end

local function run(message)
    local input = (message or ""):match("^%s*(.-)%s*$")
    if input ~= "" and (not input:match("^[1-9]%d*$") or #input > 9) then
        emit("Usage: /wowprospect [item ID]. Example: /wowprospect 6338")
        return
    end
    local client, build, _, interface = GetBuildInfo()
    emit(("Read-only, WoW %s (%s), Interface %s"):format(client, build, interface))
    emit(("TSM %s, AppHelper %s"):format(version("TradeSkillMaster"), version("TradeSkillMaster_AppHelper")))
    emit("Recipes at login: " .. loginRecipes)
    emit("Recipes now: " .. Prospect.ProbeRecipes(C_TradeSkillUI))
    emit("Queue writes BLOCKED: no verified standalone writer.")
    if interface ~= 16001 then
        emit("Expected Forever interface 16001. Recheck compatibility before testing.")
        return
    end
    if not C_AddOns.IsAddOnLoaded("TradeSkillMaster") then
        emit("Enable TradeSkillMaster and TradeSkillMaster_AppHelper, then reload.")
        return
    end
    Prospect.ReportTSM(TSM_API, C_AddOns.IsAddOnLoaded("TradeSkillMaster_AppHelper"),
        input ~= "" and input or nil, emit)
end

local function commandTaken(command)
    for key, value in pairs(_G) do
        if type(key) == "string" and key:match("^SLASH_.+%d+$")
            and type(value) == "string" and value:lower() == command then
            return true
        end
    end
    return false
end

-- Wait until ordinary addons (including FlenTools) have registered their aliases.
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    loginRecipes = Prospect.ProbeRecipes(C_TradeSkillUI)
    SLASH_WOWPROSPECT1 = "/wowprospect"
    if commandTaken("/prospect") then
        emit("/prospect is already in use. Type /wowprospect for diagnostics.")
    else
        SLASH_WOWPROSPECT2 = "/prospect"
    end
    SlashCmdList.WOWPROSPECT = run
end)
