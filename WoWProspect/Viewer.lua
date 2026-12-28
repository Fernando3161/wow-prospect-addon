local _, Prospect = ...
local Store = Prospect.Store
local panel, character, profession, copying

local function stamp(value)
    return value and date("%d %b %H:%M", value) or "never"
end

local function money(value)
    if not value then return "Unknown" end
    return ("%dg %ds %dc"):format(math.floor(value / 10000), math.floor(value / 100) % 100, value % 100)
end

local function summary(p)
    local count = #Store.Keys(p.recipes)
    return ("%s   %s/%s   •   %d %s   •   %s"):format(
        p.name, p.level, p.max, count, count == 1 and "recipe" or "recipes", p.status)
end

local function balanceState(player)
    local session = Prospect.session
    if player == session.player and session.moneyPending then return "Checking gold" end
    if not player.moneyConfirmed then return "Unverified gold" end
    if player == session.player and session.moneyReady then return "Gold updated" end
    return "Last known gold"
end

local function recipeList(p)
    local lines = {}
    if p.status == "unscanned" or p.status == "incomplete" then
        lines[#lines + 1] = "For a full scan, open this profession on its owner and let it load."
    end
    if p.status == "empty" then lines[#lines + 1] = "No learned recipes in the last full scan." end
    for _, id in ipairs(Store.Keys(p.recipes)) do
        local r = p.recipes[id]
        local output = r.output and ("item " .. r.output) or "no item ID"
        local yield = r.min and (" x" .. r.min) or ""
        if r.min and r.max and r.max ~= r.min then yield = yield .. "-" .. r.max end
        lines[#lines + 1] = ("#%d   %s   •   %s%s"):format(id, r.name or "Unknown recipe", output, yield)
    end
    return table.concat(lines, "\n")
end

-- Keep character names, GUIDs and funds out of the report intended for sharing.
function Prospect.CopyText(player, selected)
    local lines = {}
    Prospect.Diagnostics(nil, function(s) lines[#lines + 1] = s end)
    lines[#lines + 1] = "Active scan: " .. (Prospect.session.scan or "pending")
    local target = player == Prospect.session.player and "active" or "offline"
    lines[#lines + 1] = "Selected snapshot (" .. target .. ") - profession book: " .. player.status
    lines[#lines + 1] = balanceState(player) .. " - last read: " .. stamp(player.moneyAt)
    for _, id in ipairs(Store.Keys(player.professions)) do
        local p = player.professions[id]
        lines[#lines + 1] = summary(p) .. "  Last full scan: " .. stamp(p.completeAt)
        if id == selected then
            lines[#lines + 1] = "Saved recipe IDs: " .. table.concat(Store.Keys(p.recipes), ", ")
        end
    end
    return table.concat(lines, "\n")
end

local function advance(keys, current, delta)
    for i, key in ipairs(keys) do
        if key == current then
            local position = (i - 1 + delta) % #keys + 1
            return keys[position], position
        end
    end
    return keys[1], 1
end

local function display(text)
    local box = panel.box
    box.original = text
    box:SetText(text)
    box:SetCursorPosition(0)
    panel.scroll:SetVerticalScroll(0)
    if copying then
        box:SetFocus()
        box:HighlightText()
    else
        box:ClearFocus()
        box:HighlightText(0, 0)
    end
end

local function render()
    local session = Prospect.session
    if not session then
        panel.character:SetText("Waiting for character data")
        panel.funds:SetText(panel.startup)
        panel.profession:SetText("Snapshot storage has not started yet.")
        panel.last:SetText("No saved records have been changed.")
        panel.hint:SetText("Use /wowprospect version to check the loaded build.")
        panel.copy:Hide()
        display("The panel will refresh if the client supplies the missing data.\n" ..
            "If this persists, reopen the panel or run /wowprospect diag.")
        return
    end
    panel.copy:Show()
    local roster = session.roster
    local characters = Store.Keys(roster)
    local position
    character, position = advance(characters, character or session.guid, 0)
    local player = roster[character]
    local skills = Store.Keys(player.professions)
    profession = advance(skills, profession, 0)
    local p = player.professions[profession]
    local state = character == session.guid and "Active" or "Last seen"
    panel.character:SetText(("%s   •   %s   (%d/%d)"):format(player.name, state, position, #characters))
    panel.funds:SetText(balanceState(player) .. "   " .. money(player.copper) .. "   •   "
        .. stamp(player.moneyAt) .. "   •   " .. session.scope)
    panel.profession:SetText(p and summary(p) or "No recorded professions")
    panel.last:SetText(p and ("Skill " .. stamp(p.skillAt) .. "   •   Full scan " .. stamp(p.completeAt)
        .. (player.status == "incomplete" and "   •   Book incomplete" or ""))
        or ("Profession book: " .. player.status))
    panel.copy:SetText(copying and "Back to recipes" or "Copy diagnostics")
    panel.hint:SetText(copying and "Press Ctrl+C to copy the selected report." or "Browse saved recipes with profession windows closed.")
    if copying then
        display(Prospect.CopyText(player, profession))
    elseif p then
        display(recipeList(p))
    else
        display(player.status == "empty" and "This character has no professions."
            or "Profession data is not available yet. Check again after login.")
    end
end

function Prospect.RefreshViewer()
    if panel and panel:IsShown() and not copying then render() end
    if Prospect.RefreshPanel then Prospect.RefreshPanel() end
end

function Prospect.ViewerShown()
    return panel and panel:IsShown()
end

local function navigate(byCharacter, delta)
    if not Prospect.session then return end
    local roster = Prospect.session.roster
    if byCharacter then
        character = advance(Store.Keys(roster), character, delta)
        profession = nil
    else
        profession = advance(Store.Keys(roster[character].professions), profession, delta)
    end
    copying = false
    render()
end

local function createPanel()
    panel = CreateFrame("Frame", "WoWProspectViewer", UIParent, "BackdropTemplate")
    panel:SetSize(610, 470)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("MEDIUM")
    panel:SetToplevel(true)
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({ bgFile = "Interface/Buttons/WHITE8X8", edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    panel:SetBackdropColor(0.035, 0.06, 0.085, 0.98)
    panel:SetBackdropBorderColor(0.42, 0.66, 0.62)
    table.insert(UISpecialFrames, "WoWProspectViewer")
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    local function label(font, top)
        local text = panel:CreateFontString(nil, "OVERLAY", font)
        text:SetPoint("TOPLEFT", 25, -top)
        text:SetJustifyH("LEFT")
        text:SetWidth(452)
        return text
    end
    local function button(text, x, y, width, click)
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(width, 25)
        b:SetPoint("TOPLEFT", x, -y)
        b:SetText(text)
        b:SetScript("OnClick", click)
        return b
    end
    label("GameFontNormalLarge", 20):SetText("WoW Prospect   |cff52dbc2Profession snapshots|r")
    panel.character = label("GameFontHighlightLarge", 58)
    panel.funds = label("GameFontHighlightSmall", 82)
    panel.profession = label("GameFontNormal", 115)
    panel.last = label("GameFontHighlightSmall", 137)
    panel.hint = label("GameFontHighlightSmall", 432)
    for row = 1, 2 do
        local byCharacter = row == 1
        local y = byCharacter and 58 or 112
        button("<", 493, y, 42, function() navigate(byCharacter, -1) end)
        button(">", 540, y, 42, function() navigate(byCharacter, 1) end)
    end
    panel.copy = button("Copy diagnostics", 428, 425, 155, function()
        copying = not copying
        render()
    end)
    button("Planner", 467, 15, 96, function() Prospect.TogglePanel(panel.startup, false) end)
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 25, -170)
    scroll:SetPoint("BOTTOMRIGHT", -48, 62)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal)
    box:SetSize(530, 1)
    box:SetMaxLetters(0)
    box:SetTextInsets(0, 4, 4, 4)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged", function(self, user)
        if user then self:SetText(self.original or "") end
    end)
    scroll:SetScrollChild(box)
    panel.scroll, panel.box = scroll, box
end

function Prospect.ToggleViewer(startup)
    if panel and panel:IsShown() then panel:Hide(); return end
    if not panel then createPanel() end
    panel.startup = startup
    copying = false
    panel:Show()
    panel:Raise()
    render()
end
