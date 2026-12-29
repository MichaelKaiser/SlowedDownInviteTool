-- SlowedDownInviteTool - Invite Module
-- Event import, participant table, character selection and invitations.

local addonName, addon = ...

local function CreateOptions()
    local L = addon.L
    return {
        order = 2,
        name = L.CONFIG_GROUP_WINDOW,
        type = "group",
        args = {
            windowWidth = {
                order = 1, name = L.CONFIG_WINDOW_WIDTH, desc = L.CONFIG_DESC_WINDOW_WIDTH,
                type = "range", min = 300, max = 1200, step = 10,
                get = "GetWindowWidth", set = "SetWindowWidth",
            },
            windowHeight = {
                order = 2, name = L.CONFIG_WINDOW_HEIGHT, desc = L.CONFIG_DESC_WINDOW_HEIGHT,
                type = "range", min = 400, max = 1600, step = 10,
                get = "GetWindowHeight", set = "SetWindowHeight",
            },
            borderWidth = {
                order = 3, name = L.CONFIG_BORDER_WIDTH, desc = L.CONFIG_DESC_BORDER_WIDTH,
                type = "range", min = 1, max = 10, step = 1,
                get = "GetBorderWidth", set = "SetBorderWidth",
            },
            windowOpacity = {
                order = 4, name = L.CONFIG_WINDOW_OPACITY, desc = L.CONFIG_DESC_WINDOW_OPACITY,
                type = "range", min = 0.1, max = 1.0, step = 0.1,
                get = "GetWindowOpacity", set = "SetWindowOpacity",
            },
        },
    }
end

-- The settings stay editable while the module is disabled
addon.ConfigUI:RegisterOptions("window", CreateOptions)

local function RefreshActions()
    addon.Invite:RefreshActions()
end

-- Shows the main window with the invite list
local function OpenInviteList(action)
    return addon.UI:Open("core.settings", action or "Toggle", "invite")
end

addon.Modules:Register("invite", {
    nameKey = "MODULE_INVITE",
    descriptionKey = "MODULE_INVITE_DESC",
    onEnable = function()
        addon.UI:Register("invite", "invite.window", { open = OpenInviteList })
        addon.UI:RegisterSettingsTab("invite", "invite", "WINDOW_TITLE", function(window, panel)
            return addon.Invite:CreateTab(window, panel)
        end, nil, { first = true, fillsPanel = true })
        addon.events:Register("invite", "ROLE_CHANGED", RefreshActions)
        addon.events:Register("invite", "CONFIG_CHANGED", function(_, section, key)
            addon.Invite:OnConfigChanged(section, key)
        end)
        local view = addon.Invite:GetMainWindow()
        if view and view.Resume then
            -- The font may have changed while the module was disabled
            view:OnFontChanged()
            view:Resume()
            RefreshActions()
        end
    end,
    onDisable = function()
        local view = addon.Invite:GetMainWindow()
        if view and view.Suspend then
            view:Suspend()
        end
    end,
})
