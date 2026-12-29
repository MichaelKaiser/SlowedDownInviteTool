-- Editor for adding an unconfirmed guild character assignment.
local addonName, addon = ...

local Editor = {}
Editor.__index = Editor

local WIDTH, HEIGHT = 480, 280
local FIELD_X, FIELD_WIDTH, FIELD_HEIGHT = 150, 280, 24

local function CreateInput(parent, y, width)
    local background = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    background:SetSize(width, FIELD_HEIGHT)
    background:SetPoint("TOPLEFT", parent, "TOPLEFT", FIELD_X, y)
    background:SetBackdrop(addon.Styles.Backdrops.Minimal)
    background:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
    background:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    local input = CreateFrame("EditBox", nil, background)
    input:SetPoint("TOPLEFT", background, "TOPLEFT", 6, -2)
    input:SetPoint("BOTTOMRIGHT", background, "BOTTOMRIGHT", -6, 2)
    input:SetFontObject("ChatFontNormal")
    input:SetAutoFocus(false)
    input:SetTextColor(0.9, 0.9, 0.95, 1)
    input:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
    return input, background
end

local function CreateLabel(parent, text, y)
    local label = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y - 5)
    label:SetText(text)
    addon.Styles.ApplyTextStyle(label, "normal")
end

local function CreateDropdown(parent, y, width)
    local dropdown = addon.Dropdown:new(parent, {})
    dropdown.width = width
    dropdown.maxVisibleItems = 8
    dropdown.emptyText = addon.L("MANUAL_NONE")
    dropdown:CreateFrame()
    dropdown.frame:ClearAllPoints()
    dropdown.frame:SetPoint("TOPLEFT", parent, "TOPLEFT", FIELD_X, y)
    return dropdown
end

function Editor:new()
    local self = setmetatable({}, Editor)
    self.guildAPI = addon.GuildMemberAPI:new()
    self:CreateFrame()
    return self
end

function Editor:CreateFrame()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(120)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetSize(WIDTH - 4, 32)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    header:SetBackdropColor(0.15, 0.15, 0.18, 1)
    header:EnableMouse(true)
    header:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then frame:StartMoving() end
    end)
    header:SetScript("OnMouseUp", function() frame:StopMovingOrSizing() end)

    local title = header:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    title:SetPoint("LEFT", header, "LEFT", 8, 0)
    title:SetText(addon.L("MANUAL_EDITOR_TITLE"))
    local close = addon.Styles.CreateFlatButton(
        header, nil, 24, 24, addon.L("BUTTON_CLOSE"), "danger", "SDIT_FontClose")
    close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() frame:Hide() end)

    CreateLabel(frame, addon.L("MANUAL_CHARACTER"), -52)
    CreateLabel(frame, addon.L("MANUAL_DISCORD_NAME"), -94)
    CreateLabel(frame, addon.L("MANUAL_DISCORD_ID"), -136)

    self.characterDropdown = CreateDropdown(frame, -52, FIELD_WIDTH)
    self.characterDropdown.onBeforeOpen = function()
        self.discordDropdown:Close()
        self:RefreshCharacters()
    end

    self.nameInput, self.nameBackground = CreateInput(frame, -94, FIELD_WIDTH - 28)
    self.searchButton = addon.Styles.CreateFlatButton(frame, nil, 24, 24, "")
    self.searchButton:SetPoint("LEFT", self.nameBackground, "RIGHT", 4, 0)
    local lens = self.searchButton:CreateTexture(nil, "OVERLAY")
    lens:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    lens:SetSize(14, 14)
    lens:SetPoint("CENTER", self.searchButton, "CENTER", 0, 0)
    self.searchButton:SetScript("OnClick", function() self:ShowKnownDiscord() end)

    self.discordDropdown = CreateDropdown(frame, -94, FIELD_WIDTH)
    self.discordDropdown.onBeforeOpen = function()
        self.characterDropdown:Close()
        self:RefreshDiscordNames()
    end
    self.discordDropdown.onSelectionChanged = function(_, option)
        if not option then
            self:ShowManualDiscord()
        else
            self.idInput:SetText(option.id)
            self:SetIdEditable(false)
        end
    end
    self.discordDropdown:Hide()

    self.idInput = CreateInput(frame, -136, FIELD_WIDTH)

    self.status = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -178)
    self.status:SetWidth(WIDTH - 36)
    self.status:SetJustifyH("LEFT")

    self.applyButton = addon.Styles.CreateFlatButton(frame, nil, 110, 26, addon.L("BUTTON_APPLY"))
    self.applyButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.applyButton:SetScript("OnClick", function() self:Apply() end)

    frame:SetScript("OnHide", function()
        frame:StopMovingOrSizing()
        self.characterDropdown:Close()
        self.discordDropdown:Close()
        self.nameInput:ClearFocus()
        self.idInput:ClearFocus()
    end)
    frame:Hide()
end

function Editor:SetIdEditable(editable)
    self.idInput:ClearFocus()
    self.idInput:EnableKeyboard(editable)
    self.idInput:EnableMouse(editable)
    local color = editable and addon.Styles.Colors.TextPrimary or addon.Styles.Colors.TextDisabled
    self.idInput:SetTextColor(color.r, color.g, color.b, color.a)
end

function Editor:SetStatus(key, style)
    self.status:SetText(addon.L(key))
    addon.Styles.ApplyTextStyle(self.status, style)
end

function Editor:RefreshCharacters()
    local selected = self.characterDropdown.selectedValue
    local selectedName = selected and selected.name
    local assigned = {}
    for _, row in ipairs(addon.CharacterData:GetRows()) do
        local name = addon.CharacterData.NormalizeCharacterName(row.char)
        if name then assigned[name:lower()] = true end
    end
    local options, seen = {}, {}
    for _, member in ipairs(self.guildAPI:GetGuildMembers(true)) do
        local name = addon.CharacterData.NormalizeCharacterName(member.name)
        local key = name and name:lower()
        if key and not assigned[key] and not seen[key] then
            options[#options + 1] = { name = name, displayName = addon.GuildMemberAPI.ColorName(name, member.classFileName) }
            seen[key] = true
        end
    end
    table.sort(options, function(a, b) return a.name:lower() < b.name:lower() end)
    self.characterDropdown:SetOptions(options)
    if selectedName then self.characterDropdown:SetSelectedByName(selectedName) end
end

function Editor:RefreshDiscordNames()
    local selected = self.discordDropdown.selectedValue
    local selectedId = selected and selected.id
    local options, seen, counts = {}, {}, {}
    for _, row in ipairs(addon.CharacterData:GetRows()) do
        if not seen[row.id] then
            options[#options + 1] = { name = row.discordName, id = row.id }
            local key = row.discordName:lower()
            counts[key] = (counts[key] or 0) + 1
            seen[row.id] = true
        end
    end
    for _, option in ipairs(options) do
        option.displayName = counts[option.name:lower()] > 1
            and option.id .. " - " .. option.name or option.name
    end
    self.discordDropdown:SetOptions(options)
    if selectedId then
        for i, option in ipairs(options) do
            if option.id == selectedId then
                self.discordDropdown:SetSelected(i, option.displayName)
                return
            end
        end
        self.idInput:SetText("")
        self:SetIdEditable(true)
    end
end

function Editor:ShowKnownDiscord()
    self.manualName = self.nameInput:GetText()
    self.manualId = self.idInput:GetText()
    self.nameInput:ClearFocus()
    self.nameBackground:Hide()
    self.searchButton:Hide()
    self.discordMode = true
    self.idInput:SetText("")
    self:RefreshDiscordNames()
    self.discordDropdown:Show()
    self.discordDropdown:Open()
end

function Editor:ShowManualDiscord()
    self.discordMode = false
    self.discordDropdown:Hide()
    self.discordDropdown:SetOptions({})
    self.nameBackground:Show()
    self.searchButton:Show()
    self.nameInput:SetText(self.manualName or "")
    self.idInput:SetText(self.manualId or "")
    self:SetIdEditable(true)
end

function Editor:Reset()
    self.manualName, self.manualId = "", ""
    self:ShowManualDiscord()
    self.nameInput:SetText("")
    self.idInput:SetText("")
    self.characterDropdown:SetSelected(nil, "")
    self:RefreshCharacters()
end

function Editor:Apply()
    if not IsInGuild() then
        self:SetStatus("MANUAL_NOT_IN_GUILD", "error")
        return false
    end
    if not addon.Roles:Can("guild.manage") then
        self:SetStatus("GUILD_FORBIDDEN", "error")
        return false
    end
    local _, character = self.characterDropdown:GetSelected()
    self:RefreshCharacters()
    local _, availableCharacter = self.characterDropdown:GetSelected()
    if not character or not availableCharacter then
        self:SetStatus("MANUAL_INVALID_CHARACTER", "error")
        return false
    end

    local _, discord = self.discordDropdown:GetSelected()
    local name = self.discordMode and discord and discord.name or
        (not self.discordMode and self.nameInput:GetText())
    name = addon.CharacterData.NormalizeDiscordName(name)
    if not name then
        self:SetStatus("MANUAL_INVALID_NAME", "error")
        return false
    end
    local id = (self.idInput:GetText() or ""):match("^%s*(.-)%s*$")
    if not addon.CharacterData.IsValidDiscordId(id) then
        self:SetStatus("MANUAL_INVALID_ID", "error")
        return false
    end
    if self.discordMode and discord and discord.id ~= id then
        self:SetStatus("MANUAL_ID_MISMATCH", "error")
        return false
    end
    for _, row in ipairs(addon.CharacterData:GetRows()) do
        if row.id == id and row.discordName ~= name then
            self:SetStatus("MANUAL_ID_MISMATCH", "error")
            return false
        end
    end
    if not addon.CharacterData:Suggest(id, name, availableCharacter.name) then
        self:SetStatus("MANUAL_ADD_FAILED", "error")
        return false
    end
    self:Reset()
    self:SetStatus("MANUAL_ADD_SUCCESS", "success")
    return true
end

function Editor:Show()
    -- Subscribed on every show: disabling guild management removes the subscriptions
    if addon.events and addon.events.Register then
        local function RefreshIfVisible()
            if self.frame:IsShown() then self:RefreshCharacters() end
        end
        addon.events:Register("guild.editor", "GUILD_ROSTER_CHANGED", RefreshIfVisible)
        addon.events:Register("guild.editor", "CHARACTER_DB_CHANGED", RefreshIfVisible)
    end
    self.frame:Show()
    self:RefreshCharacters()
    if IsInGuild() then
        self.guildAPI:_RequestRosterUpdate()
    else
        self:SetStatus("MANUAL_NOT_IN_GUILD", "error")
    end
end

function Editor:Hide()
    self.frame:Hide()
end

addon.ManualCharacterEditor = Editor
addon.ui.ManualCharacterEditor = Editor

return Editor
