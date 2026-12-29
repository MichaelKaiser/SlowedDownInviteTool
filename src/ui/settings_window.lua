-- SlowedDownInviteTool - Main Window "Slowed Down Tools"
-- The window, its tabs and the version overview belong to the core; modules add their tabs with
-- UI:RegisterSettingsTab.

local addonName, addon = ...

local SettingsWindow = {}
SettingsWindow.__index = SettingsWindow

local SIDEBAR_WIDTH = 160
-- The tabs need at least this much room; the window size setting can enlarge it
local MIN_CONTENT_WIDTH = 536
local MIN_CONTENT_HEIGHT = 392
local HEADER_HEIGHT = 32
local MINIMIZED_HEIGHT = HEADER_HEIGHT + 4
local VERSION_ROW_HEIGHT = 22
local NAME_COLUMN_WIDTH = 200
local VERSION_COLUMN_WIDTH = 70
local SCROLLBAR_INSET = 24
local PANEL_PADDING = 10
local TAB_BUTTON_HEIGHT = 28
-- The position of the former invite window is kept
local STATE_KEY = "SlowedDownInviteTool_MainWindow"

-- Shared measures for the content of the tabs
SettingsWindow.LAYOUT = {
    padding = PANEL_PADDING,
    scrollbarInset = SCROLLBAR_INSET,
    rowHeight = VERSION_ROW_HEIGHT,
    buttonWidth = 110,
    buttonHeight = 26,
    actionAreaHeight = 64,
}

local function WindowSetting(key, default)
    local settings = addon.SettingsManager
    if not settings then
        return default
    end
    return settings:GetSetting("window", key, default)
end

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
    self.isMinimized = false
    -- The font objects used by all child frames must carry the saved font before they are created
    if addon.FontManager then
        addon.FontManager:Apply()
    end
    if addon.windowStateManager then
        addon.windowStateManager:Initialize()
    end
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
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    -- Below the dialogs and dropdown menus
    frame:SetFrameStrata("HIGH")
    frame:SetFrameLevel(100)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    -- A copy, as the border width setting changes it
    local backdrop = {}
    for key, value in pairs(addon.Styles.Backdrops.Window) do
        backdrop[key] = value
    end
    frame:SetBackdrop(backdrop)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetHeight(HEADER_HEIGHT)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    header:SetBackdropColor(0.15, 0.15, 0.18, 1)

    frame:SetClampedToScreen(true)
    self.header = header
    header:EnableMouse(true)
    header:SetScript("OnMouseDown", function(_, button)
        -- A locked window is not movable
        if button == "LeftButton" and frame:IsMovable() then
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
    self.title = title

    self.closeButton = addon.Styles.CreateFlatButton(
        header, nil, 24, 24, addon.L("BUTTON_CLOSE"), "danger", "SDIT_FontClose")
    self.closeButton:SetPoint("TOPRIGHT", header, "TOPRIGHT", -4, -4)
    self.closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    self.minimizeButton = addon.Styles.CreateFlatButton(header, nil, 24, 24, addon.L("BUTTON_MINIMIZE"))
    self.minimizeButton:SetPoint("TOPRIGHT", header, "TOPRIGHT", -32, -4)
    self.minimizeButton:SetScript("OnClick", function()
        self:SetMinimized(not self.isMinimized)
    end)

    local sidebar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    sidebar:SetWidth(SIDEBAR_WIDTH)
    sidebar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 4, -4)
    sidebar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    sidebar:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
    self.sidebar = sidebar

    local content = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 4, 0)
    content:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    content:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
    self.content = content

    self.noTabs = content:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.noTabs:SetPoint("TOPLEFT", content, "TOPLEFT", PANEL_PADDING, -PANEL_PADDING)
    self.noTabs:SetText(addon.L("WINDOW_NO_TABS"))
    addon.Styles.ApplyTextStyle(self.noTabs, "secondary")

    self:ApplySize()
    self:ApplyWindowSettings()
    -- New frames are shown; tabs must not be selected before the player opens the window
    frame:Hide()
    self:SyncTabs()
    for _, eventName in ipairs({ "SETTINGS_TABS_CHANGED", "ROLE_CHANGED" }) do
        addon.events:Register("core.settings", eventName, function()
            self:SyncTabs()
        end)
    end
    addon.events:Register("core.settings", "CONFIG_CHANGED", function(_, section, key)
        self:OnConfigChanged(section, key)
    end)

    if addon.windowStateManager and addon.windowStateManager:LoadMinimizeState(STATE_KEY) then
        self:SetMinimized(true)
    end
    return frame
end

-- ============================================================================
-- Size and window settings
-- ============================================================================

-- The window size setting is the room of the invite list; the sidebar comes on top
function SettingsWindow:ApplySize()
    local width = math.max(MIN_CONTENT_WIDTH, WindowSetting("width", 680) - 4)
    local height = math.max(MIN_CONTENT_HEIGHT, WindowSetting("height", 560) - MINIMIZED_HEIGHT)
    local frameWidth = width + SIDEBAR_WIDTH + 24

    self.frameHeight = height + 48
    self.frame:SetWidth(frameWidth)
    self.frame:SetHeight(self.isMinimized and MINIMIZED_HEIGHT or self.frameHeight)
    self.header:SetWidth(frameWidth - 4)
    self.sidebar:SetHeight(height + 4)
    self.content:SetSize(width, height)

    for _, tab in pairs(self.tabs or {}) do
        tab.panel:SetSize(width, height)
        if tab.controller.OnResize then
            tab.controller:OnResize(width, height)
        else
            -- Built for the former size: rebuilt when it is selected the next time
            tab.stale = true
        end
    end
end

local function ApplyOpacity(window)
    window.frame:SetAlpha(addon.ConfigUI:GetWindowOpacity())
end

local function ApplyLock(window)
    window.frame:SetMovable(not addon.ConfigUI:GetWindowLocked())
end

local function ApplyBackgroundColor(window)
    window.frame:SetBackdropColor(addon.ConfigUI:GetBackgroundColor())
end

local function ApplyBorderWidth(window)
    local backdrop = window.frame:GetBackdrop()
    if backdrop then
        backdrop.edgeSize = addon.ConfigUI:GetBorderWidth()
        window.frame:SetBackdrop(backdrop)
        ApplyBackgroundColor(window)
    end
end

local ON_CHANGE = {
    ["window.width"] = SettingsWindow.ApplySize,
    ["window.height"] = SettingsWindow.ApplySize,
    ["window.borderWidth"] = ApplyBorderWidth,
    ["window.opacity"] = ApplyOpacity,
    ["window.locked"] = ApplyLock,
    ["appearance.backgroundColor"] = ApplyBackgroundColor,
}

-- The border width is only applied to changes, so the default look is kept
function SettingsWindow:ApplyWindowSettings()
    if addon.ConfigUI and addon.ConfigUI.GetWindowOpacity then
        ApplyOpacity(self)
        ApplyLock(self)
        ApplyBackgroundColor(self)
    end
end

function SettingsWindow:OnConfigChanged(section, key)
    local apply = ON_CHANGE[section .. "." .. tostring(key)]
    if apply then
        apply(self)
    end
end

function SettingsWindow:SetMinimized(minimized)
    self.isMinimized = minimized and true or false
    self.frame:SetHeight(self.isMinimized and MINIMIZED_HEIGHT or self.frameHeight)
    self.sidebar:SetShown(not self.isMinimized)
    self.content:SetShown(not self.isMinimized)
    self.minimizeButton.label:SetText(self.isMinimized and "+" or addon.L("BUTTON_MINIMIZE"))
    if addon.windowStateManager then
        addon.windowStateManager:SaveMinimizeState(STATE_KEY, self.isMinimized)
    end
end

-- ============================================================================
-- Tabs
-- ============================================================================

-- Every tab owns a panel that fills the content area; only the selected one is shown.
function SettingsWindow:CreatePanel(tab, titleText)
    local content = self.content
    local panel = CreateFrame("Frame", nil, content)
    panel:SetSize(content:GetWidth(), content:GetHeight())
    panel:SetAllPoints(content)
    panel:Hide()

    local title
    if titleText then
        title = panel:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
        title:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_PADDING, -PANEL_PADDING)
        title:SetText(titleText)
        title:SetTextColor(0.95, 0.95, 1, 1)
    end

    tab.panel = panel
    return panel, title
end

local function BuildContent(window, tab)
    local definition = tab.definition
    local titleText = not definition.layout.fillsPanel and addon.L(definition.labelKey) or nil
    local panel, title = window:CreatePanel(tab, titleText)
    tab.controller = definition.build(window, panel, title) or {}
    tab.stale = false
end

function SettingsWindow:CreateTab(definition)
    local key = definition.id
    local button = addon.Styles.CreateFlatButton(
        self.sidebar, nil, SIDEBAR_WIDTH - 12, TAB_BUTTON_HEIGHT, addon.L(definition.labelKey))
    button:SetScript("OnClick", function()
        self:ChooseTab(key)
    end)
    local tab = { button = button, definition = definition }
    BuildContent(self, tab)
    self.tabs[key] = tab
    return tab
end

local function RebuildTab(window, tab)
    if tab.controller.OnRelease then
        tab.controller:OnRelease()
    end
    tab.panel:Hide()
    BuildContent(window, tab)
end

-- Matches the sidebar with the registered tabs; panels of removed tabs are kept for their return.
function SettingsWindow:SyncTabs()
    local registered, position = {}, 0
    self.order = {}
    for _, definition in ipairs(addon.UI.settingsTabs) do
        if not definition.isVisible or definition.isVisible() then
            registered[definition.id] = true
            local tab = self.tabs[definition.id] or self:CreateTab(definition)
            tab.definition = definition
            tab.registered = true
            tab.button:ClearAllPoints()
            tab.button:SetPoint("TOPLEFT", self.sidebar, "TOPLEFT",
                6, -6 - position * (TAB_BUTTON_HEIGHT + 6))
            tab.button:Show()
            position = position + 1
            self.order[position] = definition.id
        end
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
    self.noTabs:SetShown(position == 0)

    if lostActiveTab or not self.activeTab then
        self.activeTab = nil
        if self.frame:IsShown() then
            self:SelectTab(self:GetDefaultTab())
        end
    end
end

function SettingsWindow:IsTabAvailable(key)
    local tab = key and self.tabs[key]
    return tab ~= nil and tab.registered
end

-- The tab used last, otherwise the first one
function SettingsWindow:GetDefaultTab()
    local last = WindowSetting("lastTab", nil)
    return self:IsTabAvailable(last) and last or self.order[1]
end

function SettingsWindow:SelectTab(key)
    if not self:IsTabAvailable(key) then
        return false
    end
    self.activeTab = key
    local tab = self.tabs[key]
    if tab.stale then
        RebuildTab(self, tab)
    end
    for tabKey, other in pairs(self.tabs) do
        other.button:SetHighlighted(tabKey == key)
        if tabKey == key then
            other.panel:Show()
        else
            other.panel:Hide()
        end
    end

    if tab.controller.OnShow then
        tab.controller:OnShow()
    end
    return true
end

-- A tab chosen by the player is opened again the next time
function SettingsWindow:ChooseTab(key)
    if self:SelectTab(key) and addon.SettingsManager then
        addon.SettingsManager:SetSetting("window", "lastTab", key)
    end
end

-- A single line text field; returns the edit box and its framed background for anchoring.
function SettingsWindow:CreateInput(parent, width)
    local background = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    background:SetSize(width, 22)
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
    input:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
    return input, background
end

-- A scrolled list of equally high rows: list:GetRow(i, create) creates missing rows once,
-- list:Update(count) shows the first count rows.
function SettingsWindow:CreateRowList(parent, width, height, rowHeight)
    local list = { rows = {} }
    list.scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    list.scroll:SetSize(width, height)
    list.content = CreateFrame("Frame", nil, list.scroll)
    list.content:SetSize(width, height)
    list.scroll:SetScrollChild(list.content)

    function list:GetRow(index, create)
        local row = self.rows[index]
        if row then
            return row
        end
        local frame = CreateFrame("Button", nil, self.content, "BackdropTemplate")
        frame:SetSize(width, rowHeight)
        frame:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(index - 1) * rowHeight)
        frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
        if index % 2 == 0 then
            frame:SetBackdropColor(0.15, 0.15, 0.18, 0.6)
        else
            frame:SetBackdropColor(0.08, 0.08, 0.1, 0.4)
        end
        row = { frame = frame }
        create(row)
        self.rows[index] = row
        return row
    end

    function list:Update(count)
        for index, row in ipairs(self.rows) do
            row.frame:SetShown(index <= count)
        end
        self.content:SetHeight(math.max(height, count * rowHeight))
    end

    return list
end

-- A left aligned cell of a row or table header.
function SettingsWindow:CreateCell(parent, offset, width, text, style)
    local cell = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    cell:SetPoint("LEFT", parent, "LEFT", offset, 0)
    cell:SetWidth(width)
    cell:SetJustifyH("LEFT")
    cell:SetWordWrap(false)
    cell:SetText(text or "")
    addon.Styles.ApplyTextStyle(cell, style or "normal")
    return cell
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
    self.versionRows = {}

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
        return self:CreateCell(parent, offset, width, text)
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
            and addon.GuildMemberAPI.ColorName(entry.name) .. " " .. addon.L("VERSIONS_OFFLINE")
            or addon.GuildMemberAPI.ColorName(entry.name))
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

-- tab (optional) is selected and remembered; without one the last used tab is shown.
function SettingsWindow:Show(tab)
    self.frame:Show()
    if tab then
        if self.isMinimized then
            self:SetMinimized(false)
        end
        self:ChooseTab(tab)
    else
        self:SelectTab(self:IsTabAvailable(self.activeTab) and self.activeTab or self:GetDefaultTab())
    end
end

function SettingsWindow:Hide()
    self.frame:Hide()
end

function SettingsWindow:IsShown()
    return self.frame:IsShown() and true or false
end

addon.UI:RegisterSettingsTab("core", "versions", "SETTINGS_TAB_VERSIONS", function(window, panel, title)
    window:CreateVersionsPanel(panel, title)
    return {
        OnShow = function()
            window:RequestVersions()
        end,
    }
end, function()
    return addon.Roles:Can("guild.versions")
end)

addon.SettingsWindow = SettingsWindow
addon.ui.SettingsWindow = SettingsWindow

return SettingsWindow
