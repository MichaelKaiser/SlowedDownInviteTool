-- SlowedDownInviteTool - Invite List Tab
-- Creates the invite list inside its tab of the main window.

local addonName, addon = ...

local Invite = {}

-- The invite list once its tab was built, otherwise nil
function Invite:GetMainWindow()
    return addon.mainWindow
end

local function CreateView(panel, width, height)
    local view = addon.MainWindow:new()
    view:Initialize(panel)
    view:SetSize(width, height)
    addon.mainWindow = view

    -- Bring back the group imported before the last reload; a broken save must not block the window
    if view.RestoreImportedData then
        local restored, restoreError = pcall(view.RestoreImportedData, view)
        if not restored then
            addon.log.error("Could not restore the saved import: %s", tostring(restoreError))
        end
    end
    return view
end

function Invite:RefreshActions()
    local view = self:GetMainWindow()
    if view and view.SetAvailableActions then
        view:SetAvailableActions(addon.Roles:Can("guild.meeting"))
    end
end

-- Controller of the tab (see UI:RegisterSettingsTab)
function Invite:CreateTab(window, panel)
    if not addon.mainWindow and not addon.MainWindow then
        addon.log.error("Invite list not available")
        return {}
    end
    local content = window.content
    local view = self:GetMainWindow() or CreateView(panel, content:GetWidth(), content:GetHeight())
    return {
        OnShow = function()
            self:RefreshActions()
            view:Show()
        end,
        OnResize = function(_, width, height)
            view:SetSize(width, height)
        end,
        OnRelease = function()
            view:Suspend()
        end,
    }
end

function Invite:OnConfigChanged(section, key)
    local view = self:GetMainWindow()
    if view and section == "appearance" and key == "fontSize" and view.OnFontChanged then
        view:OnFontChanged()
    end
end

addon.Invite = Invite
