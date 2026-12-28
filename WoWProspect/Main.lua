--[[
MIT License

Copyright (c) 2026 Fernando Penaherrera

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local _, Prospect = ...
local loginRecipes, startupMessage

local function emit(message)
    print("|cff46c8acWoW Prospect|r " .. message)
end

local function version(name)
    if not C_AddOns.IsAddOnLoaded(name) then return "not loaded" end
    return C_AddOns.GetAddOnMetadata(name, "Version") or "unknown"
end

local function ensureSession()
    if Prospect.session then return true end
    local ok, err = pcall(Prospect.StartSnapshots)
    if ok then startupMessage = err else startupMessage = "Startup error: " .. tostring(err) end
    return Prospect.session ~= nil
end

local function buildInfo()
    return "Version " .. version("WoWProspect") .. " / " ..
        (startupMessage or (Prospect.session and "snapshots ready" or "snapshots pending"))
end

function Prospect.Diagnostics(input, report)
    local client, build, _, interface = GetBuildInfo()
    report(buildInfo())
    report(("Read-only, WoW %s (%s), Interface %s"):format(client, build, interface))
    report(("TSM %s, AppHelper %s"):format(version("TradeSkillMaster"), version("TradeSkillMaster_AppHelper")))
    report("Recipes at login: " .. loginRecipes)
    report("Recipes now: " .. Prospect.ProbeRecipes(C_TradeSkillUI))
    if Prospect.QueueAdapter and Prospect.QueueAdapter(TSM_API, interface, version("TradeSkillMaster")) then
        report("Private adapter detected. Run Check TSM before sending.")
    else
        report("Queue writes BLOCKED: no verified standalone writer.")
    end
    if tonumber(interface) ~= 16001 then
        report("Expected Forever interface 16001. Recheck compatibility before testing.")
        return
    end
    if not C_AddOns.IsAddOnLoaded("TradeSkillMaster") then
        report("Enable TradeSkillMaster and TradeSkillMaster_AppHelper, then reload.")
        return
    end
    Prospect.ReportTSM(TSM_API, C_AddOns.IsAddOnLoaded("TradeSkillMaster_AppHelper"),
        input, report)
end

local function run(message)
    local input = (message or ""):match("^%s*(.-)%s*$")
    if input == "" or input == "snapshots" then
        ensureSession()
        if type(Prospect.TogglePanel) ~= "function" then
            emit("Planning panel missing. Fully exit WoW and restart with the complete addon folder.")
            return
        end
        Prospect.TogglePanel(buildInfo(), input == "snapshots")
    elseif input == "version" then
        emit(buildInfo())
    elseif input == "diag" then
        Prospect.Diagnostics(nil, emit)
    elseif input:match("^[1-9]%d*$") and #input <= 9 then
        Prospect.Diagnostics(input, emit)
    else
        emit("Usage: /wowprospect [snapshots, version, diag or item ID]. Example: /wowprospect 6338")
    end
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
        emit("/prospect is already in use. Type /wowprospect for the planner.")
    else
        SLASH_WOWPROSPECT2 = "/prospect"
    end
    SlashCmdList.WOWPROSPECT = run
    if not ensureSession() and C_Timer then
        for _, seconds in ipairs({1, 3, 8}) do
            C_Timer.After(seconds, ensureSession)
        end
    end
end)
