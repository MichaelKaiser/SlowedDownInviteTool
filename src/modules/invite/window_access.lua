-- SlowedDownInviteTool - Invite Main Window Access
-- Creates the main window on demand and keeps it in line with the window settings.

local addonName, addon = ...

local Invite = {}

local function Config()
    return addon.ConfigUI
end

-- Settings of a new window; the border width and font size are only applied to changes.
local function ApplySize(window)
    window:SetSize(Config():GetWindowWidth(), Config():GetWindowHeight())
end

local function ApplyOpacity(window)
    window.frame:SetAlpha(Config():GetWindowOpacity())
end

local function ApplyLock(window)
    window.frame:SetMovable(not Config():GetWindowLocked())
end

local function ApplyBackgroundColor(window)
    window.frame:SetBackdropColor(Config():GetBackgroundColor())
end

local function ApplyBorderWidth(window)
    local backdrop = window.frame.GetBackdrop and window.frame:GetBackdrop()
    if backdrop then
        backdrop.edgeSize = Config():GetBorderWidth()
        window.frame:SetBackdrop(backdrop)
        ApplyBackgroundColor(window)
    end
end

local function ApplyFontSize(window)
    if window.OnFontChanged then
        window:OnFontChanged()
    end
end

local ON_CHANGE = {
    ["window.width"] = ApplySize,
    ["window.height"] = ApplySize,
    ["window.borderWidth"] = ApplyBorderWidth,
    ["window.opacity"] = ApplyOpacity,
    ["window.locked"] = ApplyLock,
    ["appearance.backgroundColor"] = ApplyBackgroundColor,
    ["appearance.fontSize"] = ApplyFontSize,
}

-- Applies the saved settings to a freshly created main window.
function Invite:ApplyWindowSettings(window)
    if not Config() or not window or not window.frame then
        return false
    end

    ApplySize(window)
    ApplyOpacity(window)
    ApplyLock(window)
    ApplyBackgroundColor(window)
    return true
end

-- Brings an existing window up to date after settings changed unnoticed.
function Invite:RefreshWindowSettings(window)
    if not Config() or not window or not window.frame then
        return false
    end

    self:ApplyWindowSettings(window)
    ApplyBorderWidth(window)
    ApplyFontSize(window)
    return true
end

function Invite:OnConfigChanged(section, key)
    local apply = ON_CHANGE[section .. "." .. tostring(key)]
    local window = self:GetMainWindow(false)
    if apply and window and window.frame then
        apply(window)
    end
end

-- Returns the main window instance, creating it on first use when `create` is true.
function Invite:GetMainWindow(create)
    if addon.mainWindow then
        return addon.mainWindow
    end

    if not create or not addon.MainWindow or not addon.MainWindow.new then
        return nil
    end

    local window = addon.MainWindow:new()
    window:Initialize()
    addon.mainWindow = window

    self:ApplyWindowSettings(window)

    -- Bring back the group imported before the last reload; a broken save must not block the window
    if window.RestoreImportedData then
        local restored, restoreError = pcall(window.RestoreImportedData, window)
        if not restored then
            addon.log.error("Could not restore the saved import: %s", tostring(restoreError))
        end
    end

    -- Frames are shown on creation, so hide the window again; the caller decides about showing it.
    -- Otherwise the first Toggle would close the window that was just created.
    window:Hide()

    return window
end

addon.Invite = Invite
