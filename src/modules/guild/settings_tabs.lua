-- SlowedDownInviteTool - Guild Management Settings Tabs
-- Mapping import and the management of character assignments inside the settings window.

local addonName, addon = ...

addon.GuildManagement = addon.GuildManagement or {}

local CHARACTER_HEADER_INSET = 8
local DISCORD_COLUMN_WIDTH = 200
local CHARACTER_COLUMN_WIDTH = 170
local CHECKBOX_SIZE = 16
local DELETE_BUTTON_WIDTH = 64
local DELETE_DIALOG = "SDIT_CONFIRM_DELETE_ASSIGNMENT"

-- ============================================================================
-- Mapping import
-- ============================================================================

local ImportTab = {}
ImportTab.__index = ImportTab

function ImportTab:new(window, panel, title)
    local self = setmetatable({ window = window }, ImportTab)
    local layout = window.LAYOUT
    local width = window.content:GetWidth() - layout.padding * 2
    local height = window.content:GetHeight()

    local description = window:CreateStatusText(panel, width)
    description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    description:SetText(addon.L("MAPPING_IMPORT_DESC"))
    addon.Styles.ApplyTextStyle(description, "secondary")

    local inputTop = layout.padding + 62
    self.importInput = addon.TextInputField:new(panel, width, height - inputTop - layout.actionAreaHeight)
    self.importInput.frame:SetPoint("TOPLEFT", panel, "TOPLEFT", layout.padding, -inputTop)

    self.importButton = addon.Styles.CreateFlatButton(
        panel, nil, layout.buttonWidth, layout.buttonHeight, addon.L("BUTTON_IMPORT"))
    self.importButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", layout.padding, layout.padding)
    self.importButton:SetScript("OnClick", function()
        self:OnImportClick()
    end)

    self.importStatus = window:CreateStatusText(panel, width - layout.buttonWidth - 10)
    self.importStatus:SetPoint("LEFT", self.importButton, "RIGHT", 10, 0)
    return self
end

function ImportTab:OnImportClick()
    local L = addon.L
    local result, reason, detail = addon.GuildManagement.ImportMappings(self.importInput:GetText())

    -- Pasting something else (e.g. an event export) yields only invalid entries
    if result and result.added + result.updated + result.unchanged == 0 and #result.errors > 0 then
        result, reason = nil, "invalid_format"
    end

    if not result then
        local messages = {
            empty = L("MAPPING_IMPORT_EMPTY"),
            invalid_json = L("MAPPING_IMPORT_INVALID_JSON"):format(tostring(detail)),
            invalid_format = L("MAPPING_IMPORT_INVALID_FORMAT"),
            forbidden = L("GUILD_FORBIDDEN"),
        }
        self.window:SetStatus(self.importStatus, messages[reason] or L("MAPPING_IMPORT_INVALID_FORMAT"), "error")
        return false
    end

    local lines = { L("MAPPING_IMPORT_RESULT"):format(result.added, result.updated, result.unchanged) }
    if #result.errors > 0 then
        lines[#lines + 1] = L("MAPPING_IMPORT_SKIPPED"):format(#result.errors)
    end
    self.window:SetStatus(self.importStatus, table.concat(lines, " "),
        #result.errors > 0 and "warning" or "success")
    self.importInput:Clear()
    return true
end

-- ============================================================================
-- Character management
-- ============================================================================

local CharacterTab = {}
CharacterTab.__index = CharacterTab

local function CreateCharacterCells(parent, discordText, characterText)
    local discord = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    discord:SetPoint("LEFT", parent, "LEFT", 8, 0)
    discord:SetWidth(DISCORD_COLUMN_WIDTH)
    discord:SetJustifyH("LEFT")
    discord:SetWordWrap(false)
    discord:SetText(discordText)
    addon.Styles.ApplyTextStyle(discord, "normal")

    local character = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    character:SetPoint("LEFT", parent, "LEFT", 8 + DISCORD_COLUMN_WIDTH + 8, 0)
    character:SetWidth(CHARACTER_COLUMN_WIDTH)
    character:SetJustifyH("LEFT")
    character:SetWordWrap(false)
    character:SetText(characterText)
    addon.Styles.ApplyTextStyle(character, "normal")

    return discord, character
end

local function GetAssignmentKey(row)
    return row.id .. "|" .. row.char
end

function CharacterTab:new(window, panel, title)
    local self = setmetatable({ window = window, characterRows = {}, pendingStatuses = {} }, CharacterTab)
    local layout = window.LAYOUT
    local content = window.content
    local tableWidth = content:GetWidth() - layout.padding * 2 - layout.scrollbarInset

    local hint = window:CreateStatusText(panel, content:GetWidth() - layout.padding * 2)
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    hint:SetText(addon.L("MANAGE_CHARS_HINT"))
    addon.Styles.ApplyTextStyle(hint, "secondary")

    self.characterHeader = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    self.characterHeader:SetSize(tableWidth, layout.rowHeight)
    self.characterHeader:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
    self.characterHeader:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    local headerColor = addon.Styles.Colors.SectionHeader
    self.characterHeader:SetBackdropColor(headerColor.r, headerColor.g, headerColor.b, headerColor.a)
    CreateCharacterCells(self.characterHeader, addon.L("COLUMN_DISCORD"), addon.L("COLUMN_CHARACTER"))
    local confirmed = self.characterHeader:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    confirmed:SetPoint("RIGHT", self.characterHeader, "RIGHT",
        -CHARACTER_HEADER_INSET - DELETE_BUTTON_WIDTH - 6, 0)
    confirmed:SetText(addon.L("COLUMN_CONFIRMED"))
    addon.Styles.ApplyTextStyle(confirmed, "normal")

    -- The table scrolls; the apply button below it stays visible
    self.characterScroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    self.characterScroll:SetPoint("TOPLEFT", self.characterHeader, "BOTTOMLEFT", 0, 0)
    self.characterScroll:SetSize(tableWidth, content:GetHeight() - 112 - layout.actionAreaHeight)

    self.characterContent = CreateFrame("Frame", nil, self.characterScroll)
    self.characterContent:SetSize(self.characterScroll:GetWidth(), self.characterScroll:GetHeight())
    self.characterScroll:SetScrollChild(self.characterContent)

    self.characterEmpty = window:CreateStatusText(panel, tableWidth)
    self.characterEmpty:SetPoint("TOPLEFT", self.characterHeader, "BOTTOMLEFT", 8, -8)
    self.characterEmpty:SetText(addon.L("MANAGE_CHARS_EMPTY"))
    addon.Styles.ApplyTextStyle(self.characterEmpty, "secondary")

    self.applyButton = addon.Styles.CreateFlatButton(
        panel, nil, layout.buttonWidth, layout.buttonHeight, addon.L("BUTTON_APPLY"))
    self.applyButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -layout.padding, layout.padding)
    self.applyButton:SetScript("OnClick", function()
        self:OnApplyClick()
    end)

    self.manualAddButton = addon.Styles.CreateFlatButton(
        panel, nil, 140, layout.buttonHeight, addon.L("MANAGE_CHARS_MANUAL_ADD"))
    self.manualAddButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", layout.padding, layout.padding)
    self.manualAddButton:SetScript("OnClick", function()
        if not self.manualEditor then
            self.manualEditor = addon.ManualCharacterEditor:new()
        end
        self.manualEditor:Show()
    end)

    self.characterStatus = window:CreateStatusText(panel, content:GetWidth() - layout.padding * 2)
    self.characterStatus:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT",
        layout.padding, layout.padding + layout.buttonHeight + 5)
    return self
end

function CharacterTab:GetCharacterRow(index)
    local row = self.characterRows[index]
    if row then
        return row
    end

    local rowHeight = self.window.LAYOUT.rowHeight
    local frame = CreateFrame("Frame", nil, self.characterContent, "BackdropTemplate")
    frame:SetSize(self.characterContent:GetWidth(), rowHeight)
    frame:SetPoint("TOPLEFT", self.characterContent, "TOPLEFT", 0, -(index - 1) * rowHeight)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    if index % 2 == 0 then
        frame:SetBackdropColor(0.15, 0.15, 0.18, 0.6)
    else
        frame:SetBackdropColor(0.08, 0.08, 0.1, 0.4)
    end

    row = { frame = frame }
    row.discord, row.character = CreateCharacterCells(frame, "", "")

    row.delete = addon.Styles.CreateFlatButton(
        frame, nil, DELETE_BUTTON_WIDTH, rowHeight - 4, addon.L("BUTTON_DELETE"), "danger")
    row.delete:SetPoint("RIGHT", frame, "RIGHT", -6, 0)
    row.delete:SetScript("OnClick", function()
        self:OnDeleteClick(row.assignment)
    end)

    row.checkbox = addon.Checkbox:new(frame, 0, 0, CHECKBOX_SIZE)
    row.checkbox.frame:ClearAllPoints()
    row.checkbox.frame:SetPoint("RIGHT", row.delete, "LEFT", -12, 0)
    row.checkbox:SetCheckColor(
        addon.Styles.Colors.Selected.r, addon.Styles.Colors.Selected.g, addon.Styles.Colors.Selected.b)
    row.checkbox.onStateChanged = function(state)
        self:OnStatusToggled(row, state == addon.Checkbox.STATE_CHECKED)
    end

    self.characterRows[index] = row
    return row
end

-- Remembers the change until "Apply"; a row that is back at its stored status is no change.
function CharacterTab:OnStatusToggled(row, checked)
    local status = checked and "confirmed" or "unconfirmed"
    local key = GetAssignmentKey(row.assignment)
    if status == row.assignment.status then
        self.pendingStatuses[key] = nil
    else
        self.pendingStatuses[key] = status
    end
end

function CharacterTab:RenderCharacters()
    local assignments = addon.CharacterData:GetRows()

    for _, row in ipairs(self.characterRows) do
        row.frame:Hide()
    end
    self.characterEmpty:SetShown(#assignments == 0)

    for index, assignment in ipairs(assignments) do
        local row = self:GetCharacterRow(index)
        row.assignment = assignment
        row.discord:SetText(assignment.discordName)
        row.character:SetText(addon.GuildMemberAPI.ColorName(assignment.char))
        local status = self.pendingStatuses[GetAssignmentKey(assignment)] or assignment.status
        row.checkbox:SetChecked(status == "confirmed")
        row.frame:Show()
    end
    self.characterContent:SetHeight(math.max(
        self.characterScroll:GetHeight(), #assignments * self.window.LAYOUT.rowHeight))
end

function CharacterTab:OnApplyClick()
    local L = addon.L
    local changes = {}
    for _, row in ipairs(self.characterRows) do
        local assignment = row.assignment
        local status = assignment and row.frame:IsShown() and self.pendingStatuses[GetAssignmentKey(assignment)]
        if status then
            changes[#changes + 1] = { id = assignment.id, char = assignment.char, status = status }
        end
    end

    if #changes == 0 then
        self.window:SetStatus(self.characterStatus, L("MANAGE_CHARS_NO_CHANGES"), "secondary")
        return false
    end

    local changed = addon.CharacterData:SetStatuses(changes)
    if not changed then
        self.window:SetStatus(self.characterStatus, L("GUILD_FORBIDDEN"), "error")
        return false
    end
    self.pendingStatuses = {}
    self:RenderCharacters()

    self.window:SetStatus(self.characterStatus, L("MANAGE_CHARS_APPLIED"):format(changed), "success")
    return true
end

-- Asks before an assignment is deleted
function CharacterTab:OnDeleteClick(assignment)
    if not StaticPopupDialogs or not StaticPopup_Show then
        self.window:SetStatus(self.characterStatus, addon.L("MANAGE_CHARS_DELETE_UNAVAILABLE"), "error")
        return
    end
    StaticPopupDialogs[DELETE_DIALOG] = {
        text = addon.L("MANAGE_CHARS_DELETE_CONFIRM"),
        button1 = YES,
        button2 = NO,
        OnAccept = function(_, data) data.tab:Delete(data.assignment) end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
    }
    -- "|" starts an escape sequence in the dialog text
    StaticPopup_Show(DELETE_DIALOG, addon.GuildMemberAPI.ColorName(assignment.char),
        (assignment.discordName:gsub("|", "||")), { tab = self, assignment = assignment })
end

function CharacterTab:Delete(assignment)
    local removed, reason = addon.CharacterData:Remove(assignment.id, assignment.char)
    if not removed then
        local key = reason == "forbidden" and "GUILD_FORBIDDEN" or "MANAGE_CHARS_DELETE_FAILED"
        self.window:SetStatus(self.characterStatus, addon.L(key), "error")
        return false
    end
    self.pendingStatuses[GetAssignmentKey(assignment)] = nil
    self:RenderCharacters()
    self.window:SetStatus(self.characterStatus, addon.L("MANAGE_CHARS_DELETED"), "success")
    return true
end

function CharacterTab:OnShow()
    -- Subscribed on every show: disabling guild management removes the subscription
    addon.events:Register("guild.characters", "CHARACTER_DB_CHANGED", function()
        if self.window.frame:IsShown() and self.window.activeTab == "characters" then
            self:RenderCharacters()
        end
    end)
    self.characterStatus:SetText("")
    self:RenderCharacters()
end

function CharacterTab:OnHide()
    if self.manualEditor then
        self.manualEditor:Hide()
    end
end

function CharacterTab:OnRelease()
    self.pendingStatuses = {}
    self:OnHide()
end

-- ============================================================================
-- Registration
-- ============================================================================

function addon.GuildManagement.RegisterSettingsTabs()
    local tabs = {
        { "import", "SETTINGS_TAB_MAPPING_IMPORT", "guild.import", ImportTab },
        { "characters", "SETTINGS_TAB_MANAGE_CHARS", "guild.manage", CharacterTab },
        { "chartags", "SETTINGS_TAB_CHARACTER_TAGS", "guild.tags", addon.GuildManagement.CharacterTagsTab },
        { "professions", "SETTINGS_TAB_PROFESSIONS", "guild.professions", addon.GuildManagement.ProfessionsTab },
    }
    for _, definition in ipairs(tabs) do
        local id, labelKey, right, class = unpack(definition)
        addon.UI:RegisterSettingsTab("guild", id, labelKey, function(...)
            return class:new(...)
        end, function()
            return addon.Roles:Can(right)
        end)
    end
end
