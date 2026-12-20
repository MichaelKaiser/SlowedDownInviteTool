-- SlowedDownInviteTool - Settings Window with Selectable Tabs

local addonName, addon = ...

local SettingsWindow = {}
SettingsWindow.__index = SettingsWindow

local WINDOW_WIDTH = 640
local WINDOW_HEIGHT = 440
local SIDEBAR_WIDTH = 140
local VERSION_ROW_HEIGHT = 22
local NAME_COLUMN_WIDTH = 190
local SCROLLBAR_INSET = 24
local PANEL_PADDING = 10
local TAB_BUTTON_HEIGHT = 28
local ACTION_BUTTON_WIDTH = 110
local ACTION_BUTTON_HEIGHT = 26
local ACTION_AREA_HEIGHT = 44
local DISCORD_COLUMN_WIDTH = 200
local CHARACTER_COLUMN_WIDTH = 170
local CHECKBOX_SIZE = 16
local STATE_KEY = "SlowedDownInviteTool_SettingsWindow"

-- Offsets from UIParent's TOPLEFT (y grows downward), the same convention as the main window.
function SettingsWindow:SavePosition()
    local manager = addon.windowStateManager
    local left, top = self.frame:GetLeft(), self.frame:GetTop()
    if manager and left and top then
        manager:SavePosition(STATE_KEY, left, UIParent:GetHeight() - top)
    end
end

function SettingsWindow:LoadPosition()
    local manager = addon.windowStateManager
    local x, y = nil, nil
    if manager then
        x, y = manager:LoadPosition(STATE_KEY)
    end
    if type(x) == "number" and type(y) == "number" then
        self.frame:ClearAllPoints()
        self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
        return true
    end
    return false
end

function SettingsWindow:new(mainWindow)
    local self = setmetatable({}, SettingsWindow)
    self.mainWindow = mainWindow
    self.frame = nil
    self.versionRows = {}
    self.characterRows = {}
    self.pendingStatuses = {}
    self:CreateFrame()
    return self
end

function SettingsWindow:CreateFrame()
    if self.frame then
        return self.frame
    end

    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(110)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetSize(WINDOW_WIDTH - 4, 32)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    header:SetBackdropColor(0.15, 0.15, 0.18, 1)

    -- The window is moved by its header, like the main window
    frame:SetClampedToScreen(true)
    self.header = header
    header:EnableMouse(true)
    header:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then
            frame:StartMoving()
        end
    end)
    header:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        self:SavePosition()
    end)
    frame:SetScript("OnHide", function()
        frame:StopMovingOrSizing()
    end)
    self:LoadPosition()

    local title = header:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    title:SetPoint("LEFT", header, "LEFT", 8, 0)
    title:SetText(addon.L("SETTINGS_TITLE"))
    title:SetTextColor(0.95, 0.95, 1, 1)

    local closeButton = addon.Styles.CreateFlatButton(
        header, nil, 24, 24, addon.L("BUTTON_CLOSE"), "danger", "SDIT_FontClose")
    closeButton:SetPoint("TOPRIGHT", header, "TOPRIGHT", -4, -4)
    closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    local sidebar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    sidebar:SetSize(SIDEBAR_WIDTH, WINDOW_HEIGHT - 44)
    sidebar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 4, -4)
    sidebar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    sidebar:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
    self.sidebar = sidebar

    self.tabs = {}
    self.versionTabButton = self:CreateTabButton("versions", addon.L("SETTINGS_TAB_VERSIONS"), 1)
    self.importTabButton = self:CreateTabButton("import", addon.L("SETTINGS_TAB_MAPPING_IMPORT"), 2)
    self.charactersTabButton = self:CreateTabButton("characters", addon.L("SETTINGS_TAB_MANAGE_CHARS"), 3)

    local content = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    content:SetSize(WINDOW_WIDTH - SIDEBAR_WIDTH - 24, WINDOW_HEIGHT - 48)
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 4, 0)
    content:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    content:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
    self.content = content

    self:CreateVersionsPanel()
    self:CreateImportPanel()
    self:CreateCharactersPanel()

    frame:Hide()
    return frame
end

function SettingsWindow:CreateTabButton(key, text, position)
    local button = addon.Styles.CreateFlatButton(self.sidebar, nil, SIDEBAR_WIDTH - 12, TAB_BUTTON_HEIGHT, text)
    button:SetPoint("TOPLEFT", self.sidebar, "TOPLEFT", 6, -6 - (position - 1) * (TAB_BUTTON_HEIGHT + 6))
    button:SetScript("OnClick", function()
        self:SelectTab(key)
    end)
    self.tabs[key] = { button = button }
    return button
end

-- Every tab owns a panel that fills the content area; only the selected one is shown.
function SettingsWindow:CreatePanel(key, titleText)
    local content = self.content
    local panel = CreateFrame("Frame", nil, content)
    panel:SetSize(content:GetWidth(), content:GetHeight())
    panel:SetAllPoints(content)
    panel:Hide()

    local title = panel:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_PADDING, -PANEL_PADDING)
    title:SetText(titleText)
    title:SetTextColor(0.95, 0.95, 1, 1)

    self.tabs[key].panel = panel
    return panel, title
end

function SettingsWindow:CreateStatusText(parent, width)
    local status = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    status:SetWidth(width)
    status:SetJustifyH("LEFT")
    status:SetText("")
    return status
end

function SettingsWindow:CreateVersionsPanel()
    local panel, title = self:CreatePanel("versions", addon.L("SETTINGS_TAB_VERSIONS"))
    local content = self.content
    self.versionTitle = title

    self.versionStatus = self:CreateStatusText(panel, content:GetWidth() - 20)
    self.versionStatus:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)

    local tableWidth = content:GetWidth() - 20 - SCROLLBAR_INSET
    self.versionHeader = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    self.versionHeader:SetSize(tableWidth, VERSION_ROW_HEIGHT)
    self.versionHeader:SetPoint("TOPLEFT", self.versionStatus, "BOTTOMLEFT", 0, -8)
    self.versionHeader:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    local headerColor = addon.Styles.Colors.SectionHeader
    self.versionHeader:SetBackdropColor(headerColor.r, headerColor.g, headerColor.b, headerColor.a)
    self:CreateCells(self.versionHeader, addon.L("COLUMN_CHARACTER"), addon.L("COLUMN_VERSION"))

    self.versionScroll = CreateFrame(
        "ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    self.versionScroll:SetPoint("TOPLEFT", self.versionHeader, "BOTTOMLEFT", 0, 0)
    self.versionScroll:SetSize(tableWidth, content:GetHeight() - 104)

    self.versionContent = CreateFrame("Frame", nil, self.versionScroll)
    self.versionContent:SetSize(self.versionScroll:GetWidth(), self.versionScroll:GetHeight())
    self.versionScroll:SetScrollChild(self.versionContent)

    local communication = addon.VersionCommunication
    communication:SetOnVersionsChanged(function(versions)
        if self.frame:IsShown() then
            self:RenderVersions(versions)
        end
    end)
end

function SettingsWindow:CreateImportPanel()
    local panel, title = self:CreatePanel("import", addon.L("SETTINGS_TAB_MAPPING_IMPORT"))
    local width = self.content:GetWidth() - PANEL_PADDING * 2
    local height = self.content:GetHeight()

    local description = self:CreateStatusText(panel, width)
    description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    description:SetText(addon.L("MAPPING_IMPORT_DESC"))
    addon.Styles.ApplyTextStyle(description, "secondary")

    local inputTop = PANEL_PADDING + 62
    self.importInput = addon.TextInputField:new(panel, width, height - inputTop - ACTION_AREA_HEIGHT)
    self.importInput.frame:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_PADDING, -inputTop)

    self.importButton = addon.Styles.CreateFlatButton(
        panel, nil, ACTION_BUTTON_WIDTH, ACTION_BUTTON_HEIGHT, addon.L("BUTTON_IMPORT"))
    self.importButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", PANEL_PADDING, PANEL_PADDING)
    self.importButton:SetScript("OnClick", function()
        self:OnImportClick()
    end)

    self.importStatus = self:CreateStatusText(panel, width - ACTION_BUTTON_WIDTH - 10)
    self.importStatus:SetPoint("LEFT", self.importButton, "RIGHT", 10, 0)
end

function SettingsWindow:CreateCharactersPanel()
    local panel, title = self:CreatePanel("characters", addon.L("SETTINGS_TAB_MANAGE_CHARS"))
    local content = self.content
    local tableWidth = content:GetWidth() - PANEL_PADDING * 2 - SCROLLBAR_INSET

    local hint = self:CreateStatusText(panel, content:GetWidth() - PANEL_PADDING * 2)
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    hint:SetText(addon.L("MANAGE_CHARS_HINT"))
    addon.Styles.ApplyTextStyle(hint, "secondary")

    self.characterHeader = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    self.characterHeader:SetSize(tableWidth, VERSION_ROW_HEIGHT)
    self.characterHeader:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
    self.characterHeader:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    local headerColor = addon.Styles.Colors.SectionHeader
    self.characterHeader:SetBackdropColor(headerColor.r, headerColor.g, headerColor.b, headerColor.a)
    self:CreateCharacterCells(self.characterHeader, addon.L("COLUMN_DISCORD"), addon.L("COLUMN_CHARACTER"))
    local confirmed = self.characterHeader:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    confirmed:SetPoint("RIGHT", self.characterHeader, "RIGHT", -8, 0)
    confirmed:SetText(addon.L("COLUMN_CONFIRMED"))
    addon.Styles.ApplyTextStyle(confirmed, "normal")

    -- The table scrolls; the apply button below it stays visible
    self.characterScroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    self.characterScroll:SetPoint("TOPLEFT", self.characterHeader, "BOTTOMLEFT", 0, 0)
    self.characterScroll:SetSize(tableWidth, content:GetHeight() - 112 - ACTION_AREA_HEIGHT)

    self.characterContent = CreateFrame("Frame", nil, self.characterScroll)
    self.characterContent:SetSize(self.characterScroll:GetWidth(), self.characterScroll:GetHeight())
    self.characterScroll:SetScrollChild(self.characterContent)

    self.characterEmpty = self:CreateStatusText(panel, tableWidth)
    self.characterEmpty:SetPoint("TOPLEFT", self.characterHeader, "BOTTOMLEFT", 8, -8)
    self.characterEmpty:SetText(addon.L("MANAGE_CHARS_EMPTY"))
    addon.Styles.ApplyTextStyle(self.characterEmpty, "secondary")

    self.applyButton = addon.Styles.CreateFlatButton(
        panel, nil, ACTION_BUTTON_WIDTH, ACTION_BUTTON_HEIGHT, addon.L("BUTTON_APPLY"))
    self.applyButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", PANEL_PADDING, PANEL_PADDING)
    self.applyButton:SetScript("OnClick", function()
        self:OnApplyClick()
    end)

    self.characterStatus = self:CreateStatusText(panel, content:GetWidth() - PANEL_PADDING * 2 - ACTION_BUTTON_WIDTH - 10)
    self.characterStatus:SetPoint("LEFT", self.applyButton, "RIGHT", 10, 0)

    if type(addon.events) == "table" and type(addon.events.RegisterEvent) == "function" then
        addon.events:RegisterEvent("CHARACTER_DB_CHANGED", function()
            if self.frame:IsShown() and self.activeTab == "characters" then
                self:RenderCharacters()
            end
        end)
    end
end

function SettingsWindow:CreateCells(parent, nameText, versionText)
    local name = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    name:SetPoint("LEFT", parent, "LEFT", 8, 0)
    name:SetWidth(NAME_COLUMN_WIDTH)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    name:SetText(nameText)
    addon.Styles.ApplyTextStyle(name, "normal")

    local version = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    version:SetPoint("LEFT", parent, "LEFT", 8 + NAME_COLUMN_WIDTH + 8, 0)
    version:SetJustifyH("LEFT")
    version:SetText(versionText)
    addon.Styles.ApplyTextStyle(version, "normal")

    return name, version
end

function SettingsWindow:GetVersionRow(index)
    local row = self.versionRows[index]
    if row then
        return row
    end

    local frame = CreateFrame("Frame", nil, self.versionContent, "BackdropTemplate")
    frame:SetSize(self.versionContent:GetWidth(), VERSION_ROW_HEIGHT)
    frame:SetPoint("TOPLEFT", self.versionContent, "TOPLEFT", 0, -(index - 1) * VERSION_ROW_HEIGHT)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    if index % 2 == 0 then
        frame:SetBackdropColor(0.15, 0.15, 0.18, 0.6)
    else
        frame:SetBackdropColor(0.08, 0.08, 0.1, 0.4)
    end

    row = { frame = frame }
    row.name, row.version = self:CreateCells(frame, "", "")
    self.versionRows[index] = row
    return row
end

function SettingsWindow:RenderVersions(versions)
    versions = versions or addon.VersionCommunication:GetVersions()

    for _, row in ipairs(self.versionRows) do
        row.frame:Hide()
    end

    if #versions == 0 then
        self.versionStatus:SetText(addon.L("VERSIONS_EMPTY"))
        self.versionContent:SetHeight(self.versionScroll:GetHeight())
        return
    end

    self.versionStatus:SetText(addon.L("VERSIONS_WAITING"))
    for index, entry in ipairs(versions) do
        local row = self:GetVersionRow(index)
        row.name:SetText(entry.name)
        row.version:SetText(entry.version)
        row.frame:Show()
    end
    self.versionContent:SetHeight(math.max(
        self.versionScroll:GetHeight(), #versions * VERSION_ROW_HEIGHT))
end

function SettingsWindow:SelectTab(key)
    self.activeTab = key
    for tabKey, tab in pairs(self.tabs) do
        tab.button:SetHighlighted(tabKey == key)
        if tabKey == key then
            tab.panel:Show()
        else
            tab.panel:Hide()
        end
    end

    if key == "versions" then
        self:RenderVersions()
        local requested, reason = addon.VersionCommunication:RequestVersions()
        if not requested then
            local message = reason == "not_in_guild"
                and addon.L("VERSIONS_NOT_IN_GUILD")
                or addon.L("VERSIONS_UNAVAILABLE")
            self.versionStatus:SetText(message)
        end
    elseif key == "characters" then
        self.characterStatus:SetText("")
        self:RenderCharacters()
    end
end

function SettingsWindow:SelectVersionsTab()
    self:SelectTab("versions")
end

-- ============================================================================
-- Mapping import
-- ============================================================================

function SettingsWindow:SetStatus(fontString, message, style)
    fontString:SetText(message)
    addon.Styles.ApplyTextStyle(fontString, style)
end

local function FormatNotesResult(notes)
    if notes and notes.unsupported then
        return addon.L("GUILD_NOTES_UNSUPPORTED")
    end
    if not notes or (notes.updated == 0 and notes.skipped == 0) then
        return nil
    end
    return addon.L("GUILD_NOTES_RESULT"):format(notes.updated, notes.skipped)
end

function SettingsWindow:OnImportClick()
    local L = addon.L
    local result, reason, detail = addon.CharacterSync:ImportMappings(self.importInput:GetText())

    -- Pasting something else (e.g. an event export) yields only invalid entries
    if result and result.added + result.updated + result.unchanged == 0 and #result.errors > 0 then
        result, reason = nil, "invalid_format"
    end

    if not result then
        local messages = {
            empty = L("MAPPING_IMPORT_EMPTY"),
            invalid_json = L("MAPPING_IMPORT_INVALID_JSON"):format(tostring(detail)),
            invalid_format = L("MAPPING_IMPORT_INVALID_FORMAT"),
        }
        self:SetStatus(self.importStatus, messages[reason] or L("MAPPING_IMPORT_INVALID_FORMAT"), "error")
        return false
    end

    local lines = { L("MAPPING_IMPORT_RESULT"):format(result.added, result.updated, result.unchanged) }
    if #result.errors > 0 then
        lines[#lines + 1] = L("MAPPING_IMPORT_SKIPPED"):format(#result.errors)
    end
    lines[#lines + 1] = FormatNotesResult(result.notes)
    self:SetStatus(self.importStatus, table.concat(lines, " "), #result.errors > 0 and "warning" or "success")
    self.importInput:Clear()
    return true
end

-- ============================================================================
-- Character management
-- ============================================================================

function SettingsWindow:CreateCharacterCells(parent, discordText, characterText)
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

function SettingsWindow:GetCharacterRow(index)
    local row = self.characterRows[index]
    if row then
        return row
    end

    local frame = CreateFrame("Frame", nil, self.characterContent, "BackdropTemplate")
    frame:SetSize(self.characterContent:GetWidth(), VERSION_ROW_HEIGHT)
    frame:SetPoint("TOPLEFT", self.characterContent, "TOPLEFT", 0, -(index - 1) * VERSION_ROW_HEIGHT)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    if index % 2 == 0 then
        frame:SetBackdropColor(0.15, 0.15, 0.18, 0.6)
    else
        frame:SetBackdropColor(0.08, 0.08, 0.1, 0.4)
    end

    row = { frame = frame }
    row.discord, row.character = self:CreateCharacterCells(frame, "", "")

    row.checkbox = addon.Checkbox:new(frame, 0, 0, CHECKBOX_SIZE)
    row.checkbox.frame:ClearAllPoints()
    row.checkbox.frame:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
    row.checkbox:SetCheckColor(
        addon.Styles.Colors.Selected.r, addon.Styles.Colors.Selected.g, addon.Styles.Colors.Selected.b)
    row.checkbox.onStateChanged = function(state)
        self:OnStatusToggled(row, state == addon.Checkbox.STATE_CHECKED)
    end

    self.characterRows[index] = row
    return row
end

-- Remembers the change until "Apply"; a row that is back at its stored status is no change.
function SettingsWindow:OnStatusToggled(row, checked)
    local status = checked and "confirmed" or "unconfirmed"
    local key = GetAssignmentKey(row.assignment)
    if status == row.assignment.status then
        self.pendingStatuses[key] = nil
    else
        self.pendingStatuses[key] = status
    end
end

function SettingsWindow:RenderCharacters()
    local assignments = addon.CharacterDatabase:GetRows()

    for _, row in ipairs(self.characterRows) do
        row.frame:Hide()
    end
    self.characterEmpty:SetShown(#assignments == 0)

    for index, assignment in ipairs(assignments) do
        local row = self:GetCharacterRow(index)
        row.assignment = assignment
        row.discord:SetText(assignment.discordName)
        row.character:SetText(assignment.char)
        local status = self.pendingStatuses[GetAssignmentKey(assignment)] or assignment.status
        row.checkbox:SetChecked(status == "confirmed")
        row.frame:Show()
    end
    self.characterContent:SetHeight(math.max(
        self.characterScroll:GetHeight(), #assignments * VERSION_ROW_HEIGHT))
end

function SettingsWindow:OnApplyClick()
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
        self:SetStatus(self.characterStatus, L("MANAGE_CHARS_NO_CHANGES"), "secondary")
        return false
    end

    local result = addon.CharacterSync:ApplyStatusChanges(changes)
    self.pendingStatuses = {}
    self:RenderCharacters()

    local message = L("MANAGE_CHARS_APPLIED"):format(result.changed)
    local notes = FormatNotesResult(result.notes)
    self:SetStatus(self.characterStatus, notes and (message .. " " .. notes) or message, "success")
    return true
end

function SettingsWindow:Show()
    self.frame:Show()
    self:SelectTab(self.activeTab or "versions")
end

function SettingsWindow:Hide()
    self.frame:Hide()
end

addon.SettingsWindow = SettingsWindow
addon.ui.SettingsWindow = SettingsWindow

return SettingsWindow
