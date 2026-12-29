-- SlowedDownInviteTool - Guild Management Module
-- Importing, adding and confirming Discord character assignments (officers and guild master).

local addonName, addon = ...

local REASONS = {
    none = "MODULE_REASON_NO_GUILD",
    unknown = "MODULE_REASON_ROLE_UNKNOWN",
}

addon.Modules:Register("guild", {
    nameKey = "MODULE_GUILD",
    shortNameKey = "MODULE_GUILD_SHORT",
    descriptionKey = "MODULE_GUILD_DESC",
    isAvailable = function()
        if addon.Roles:Can("guild.manage") then
            return true
        end
        return false, REASONS[addon.Roles:GetGuildRole()] or "MODULE_REASON_NOT_OFFICER"
    end,
    onEnable = function()
        addon.GuildManagement.RegisterSettingsTabs()
    end,
})
