-- SlowedDownInviteTool - Settings Window with Selectable Tabs

local addonName, addon = ...

local SettingsWindow = {}
SettingsWindow.__index = SettingsWindow

local WINDOW_WIDTH = 500
local WINDOW_HEIGHT = 360
local SIDEBAR_WIDTH = 120
local VERSION_ROW_HEIGHT = 22
local NAME_COLUMN_WIDTH = 190
local SCROLLBAR_INSET = 24

function SettingsWindow:new(mainWindow)
    local self = setmetatable({}, SettingsWindow)
    self.mainWindow = mainWindow
    self.frame = nil
    self.versionRows = {}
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

    self.versionTabButton = addon.Styles.CreateFlatButton(
        sidebar, nil, SIDEBAR_WIDTH - 12, 28, addon.L("SETTINGS_TAB_VERSIONS"))
    self.versionTabButton:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 6, -6)
    self.versionTabButton:SetScript("OnClick", function()
        self:SelectVersionsTab()
    end)

    local content = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    content:SetSize(WINDOW_WIDTH - SIDEBAR_WIDTH - 24, WINDOW_HEIGHT - 48)
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 4, 0)
    content:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    content:SetBackdropColor(0.1, 0.1, 0.12, 0.9)

    self.versionTitle = content:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    self.versionTitle:SetPoint("TOPLEFT", content, "TOPLEFT", 10, -10)
    self.versionTitle:SetText(addon.L("SETTINGS_TAB_VERSIONS"))
    self.versionTitle:SetTextColor(0.95, 0.95, 1, 1)

    self.versionStatus = content:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.versionStatus:SetPoint("TOPLEFT", self.versionTitle, "BOTTOMLEFT", 0, -8)
    self.versionStatus:SetWidth(content:GetWidth() - 20)
    self.versionStatus:SetJustifyH("LEFT")

    local tableWidth = content:GetWidth() - 20 - SCROLLBAR_INSET
    self.versionHeader = CreateFrame("Frame", nil, content, "BackdropTemplate")
    self.versionHeader:SetSize(tableWidth, VERSION_ROW_HEIGHT)
    self.versionHeader:SetPoint("TOPLEFT", self.versionStatus, "BOTTOMLEFT", 0, -8)
    self.versionHeader:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    local headerColor = addon.Styles.Colors.SectionHeader
    self.versionHeader:SetBackdropColor(headerColor.r, headerColor.g, headerColor.b, headerColor.a)
    self:CreateCells(self.versionHeader, addon.L("COLUMN_CHARACTER"), addon.L("COLUMN_VERSION"))

    self.versionScroll = CreateFrame(
        "ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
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

    frame:Hide()
    return frame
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

function SettingsWindow:SelectVersionsTab()
    self.versionTabButton:SetHighlighted(true)
    self:RenderVersions()

    local requested, reason = addon.VersionCommunication:RequestVersions()
    if not requested then
        local message = reason == "not_in_guild"
            and addon.L("VERSIONS_NOT_IN_GUILD")
            or addon.L("VERSIONS_UNAVAILABLE")
        self.versionStatus:SetText(message)
    end
end

function SettingsWindow:Show()
    self.frame:Show()
    self:SelectVersionsTab()
end

function SettingsWindow:Hide()
    self.frame:Hide()
end

addon.SettingsWindow = SettingsWindow
addon.ui.SettingsWindow = SettingsWindow

return SettingsWindow
