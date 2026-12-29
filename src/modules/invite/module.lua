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
    local window = addon.Invite:GetMainWindow(false)
    if window and window.SetAvailableActions then
        window:SetAvailableActions(addon.UI:IsAvailable("core.settings"), addon.Roles:Can("guild.meeting"))
    end
end

local function OpenMainWindow(action)
    action = action or "Toggle"
    local window = addon.Invite:GetMainWindow(action ~= "Hide")
    if action == "Hide" then
        if window and window.frame then
            window:Hide()
        end
        return true
    end
    if not window or not window.frame then
        print("|cFFFF0000" .. addon.L.SLASH_WINDOW_UNAVAILABLE .. "|r")
        addon.log.error("Main window not available")
        return false
    end
    RefreshActions()
    window[action](window)
    return true
end

addon.Modules:Register("invite", {
    nameKey = "MODULE_INVITE",
    descriptionKey = "MODULE_INVITE_DESC",
    onEnable = function()
        addon.UI:Register("invite", "invite.window", { open = OpenMainWindow })
        addon.events:Register("invite", "ROLE_CHANGED", RefreshActions)
        addon.events:Register("invite", "CONFIG_CHANGED", function(_, section, key)
            addon.Invite:OnConfigChanged(section, key)
        end)
        local window = addon.Invite:GetMainWindow(false)
        if window and window.Resume then
            addon.Invite:RefreshWindowSettings(window)
            window:Resume()
            RefreshActions()
        end
    end,
    onDisable = function()
        local window = addon.Invite:GetMainWindow(false)
        if window and window.Suspend then
            window:Suspend()
        end
    end,
})
