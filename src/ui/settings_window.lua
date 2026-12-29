-- SlowedDownInviteTool - Settings Window with Selectable Tabs
-- The window and the version overview belong to the core; modules add their tabs with
-- UI:RegisterSettingsTab.

local addonName, addon = ...

local SettingsWindow = {}
SettingsWindow.__index = SettingsWindow

local WINDOW_WIDTH = 700
local WINDOW_HEIGHT = 440
local SIDEBAR_WIDTH = 140
local VERSION_ROW_HEIGHT = 22
local NAME_COLUMN_WIDTH = 200
local VERSION_COLUMN_WIDTH = 70
local SCROLLBAR_INSET = 24
local PANEL_PADDING = 10
local TAB_BUTTON_HEIGHT = 28
local STATE_KEY = "SlowedDownInviteTool_SettingsWindow"

-- Shared measures for the content of the tabs
SettingsWindow.LAYOUT = {
    padding = PANEL_PADDING,
    scrollbarInset = SCROLLBAR_INSET,
    rowHeight = VERSION_ROW_HEIGHT,
    buttonWidth = 110,
    buttonHeight = 26,
    actionAreaHeight = 64,
}

function SettingsWindow:SavePosition()
    if addon.windowStateManager then
        addon.windowStateManager:SaveFramePosition(STATE_KEY, self.frame)
    end
end

function SettingsWindow:LoadPosition()
    return addon.windowStateManager ~= nil
        and addon.windowStateManager:RestoreFramePosition(STATE_KEY, self.frame)
end

function SettingsWindow:new()
    local self = setmetatable({}, SettingsWindow)
    self.frame = nil
    self.versionRows = {}
    self.tabs = {}
    self:CreateFrame()
    return self
end

-- Calls an optional method of every registered tab.
function SettingsWindow:NotifyTabs(method)
    for _, tab in pairs(self.tabs) do
        if tab.registered and tab.controller[method] then
            tab.controller[method](tab.controller)
        end
    end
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
        self:NotifyTabs("OnHide")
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

    local content = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    content:SetSize(WINDOW_WIDTH - SIDEBAR_WIDTH - 24, WINDOW_HEIGHT - 48)
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 4, 0)
    content:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    content:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
    self.content = content

    self:SyncTabs()
    addon.events:Register("core.settings", "SETTINGS_TABS_CHANGED", function()
        self:SyncTabs()
    end)

    frame:Hide()
    return frame
end

-- ============================================================================
-- Tabs
-- ============================================================================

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

function SettingsWindow:CreateTab(definition)
    local key = definition.id
    local text = addon.L(definition.labelKey)
    local button = addon.Styles.CreateFlatButton(self.sidebar, nil, SIDEBAR_WIDTH - 12, TAB_BUTTON_HEIGHT, text)
    button:SetScript("OnClick", function()
        self:SelectTab(key)
    end)
    local tab = { button = button }
    self.tabs[key] = tab

    local panel, title = self:CreatePanel(key, text)
    tab.controller = definition.build(self, panel, title) or {}
    return tab
end

-- Matches the sidebar with the registered tabs; panels of removed tabs are kept for their return.
function SettingsWindow:SyncTabs()
    local registered = {}
    for position, definition in ipairs(addon.UI.settingsTabs) do
        registered[definition.id] = true
        local tab = self.tabs[definition.id] or self:CreateTab(definition)
        tab.registered = true
        tab.button:ClearAllPoints()
        tab.button:SetPoint("TOPLEFT", self.sidebar, "TOPLEFT",
            6, -6 - (position - 1) * (TAB_BUTTON_HEIGHT + 6))
        tab.button:Show()
    end

    local lostActiveTab = false
    for key, tab in pairs(self.tabs) do
        if tab.registered and not registered[key] then
            tab.registered = false
            tab.button:Hide()
            tab.panel:Hide()
            if tab.controller.OnRelease then
                tab.controller:OnRelease()
            end
            lostActiveTab = lostActiveTab or self.activeTab == key
        end
    end

    if lostActiveTab then
        if self.frame:IsShown() then
            self:SelectTab("versions")
        else
            self.activeTab = nil
        end
    end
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

    local tab = self.tabs[key]
    if tab and tab.controller.OnShow then
        tab.controller:OnShow()
    end
end

function SettingsWindow:CreateStatusText(parent, width)
    local status = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    status:SetWidth(width)
    status:SetJustifyH("LEFT")
    status:SetText("")
    return status
end

function SettingsWindow:SetStatus(fontString, message, style)
    fontString:SetText(message)
    addon.Styles.ApplyTextStyle(fontString, style)
end

-- ============================================================================
-- Version overview
-- ============================================================================

function SettingsWindow:CreateVersionsPanel(panel, title)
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
    self:CreateCells(self.versionHeader,
        addon.L("COLUMN_CHARACTER"), addon.L("COLUMN_VERSION"), addon.L("COLUMN_MODULES"))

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

function SettingsWindow:CreateCells(parent, nameText, versionText, modulesText)
    local function Cell(offset, width, text)
        local cell = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
        cell:SetPoint("LEFT", parent, "LEFT", offset, 0)
        cell:SetWidth(width)
        cell:SetJustifyH("LEFT")
        cell:SetWordWrap(false)
        cell:SetText(text)
        addon.Styles.ApplyTextStyle(cell, "normal")
        return cell
    end

    local versionOffset = 8 + NAME_COLUMN_WIDTH + 8
    local modulesOffset = versionOffset + VERSION_COLUMN_WIDTH + 8
    return Cell(8, NAME_COLUMN_WIDTH, nameText),
        Cell(versionOffset, VERSION_COLUMN_WIDTH, versionText),
        Cell(modulesOffset, self.versionHeader:GetWidth() - modulesOffset, modulesText)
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
    row.name, row.version, row.modules = self:CreateCells(frame, "", "", "")
    self.versionRows[index] = row
    return row
end

-- nil means the player's version does not tell, which is not the same as no active module.
local function FormatModules(modules)
    if not modules then
        return addon.L("VERSIONS_MODULES_UNKNOWN")
    end
    if #modules == 0 then
        return addon.L("VERSIONS_MODULES_NONE")
    end
    local names = {}
    for index, id in ipairs(modules) do
        local definition = addon.Modules:Get(id)
        names[index] = definition and addon.L(definition.shortNameKey or definition.nameKey) or id
    end
    return table.concat(names, ", ")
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
        row.name:SetText(entry.offline
            and entry.name .. " " .. addon.L("VERSIONS_OFFLINE") or entry.name)
        row.version:SetText(entry.version)
        row.modules:SetText(FormatModules(entry.modules))
        local style = entry.offline and "secondary" or "normal"
        for _, cell in ipairs({ row.name, row.version, row.modules }) do
            addon.Styles.ApplyTextStyle(cell, style)
        end
        row.frame:Show()
    end
    self.versionContent:SetHeight(math.max(
        self.versionScroll:GetHeight(), #versions * VERSION_ROW_HEIGHT))
end

function SettingsWindow:RequestVersions()
    self:RenderVersions()
    local requested, reason = addon.VersionCommunication:RequestVersions()
    if not requested then
        local message = reason == "not_in_guild"
            and addon.L("VERSIONS_NOT_IN_GUILD")
            or addon.L("VERSIONS_UNAVAILABLE")
        self.versionStatus:SetText(message)
    end
end

-- ============================================================================
-- Visibility
-- ============================================================================

function SettingsWindow:Show()
    self.frame:Show()
    self:SelectTab(self.activeTab or "versions")
end

function SettingsWindow:Hide()
    self.frame:Hide()
end

addon.UI:RegisterSettingsTab("core", "versions", "SETTINGS_TAB_VERSIONS", function(window, panel, title)
    window:CreateVersionsPanel(panel, title)
    return {
        OnShow = function()
            window:RequestVersions()
        end,
    }
end)

addon.SettingsWindow = SettingsWindow
addon.ui.SettingsWindow = SettingsWindow

return SettingsWindow
