-- SlowedDownInviteTool - Guild Management Module
-- Discord character assignments, character tags and the professions of the guild.

local addonName, addon = ...

local RIGHTS = { "guild.manage", "guild.tags", "guild.professions" }

local REASONS = {
    none = "MODULE_REASON_NO_GUILD",
    unknown = "MODULE_REASON_ROLE_UNKNOWN",
}

addon.Modules:Register("guild", {
    nameKey = "MODULE_GUILD",
    shortNameKey = "MODULE_GUILD_SHORT",
    descriptionKey = "MODULE_GUILD_DESC",
    needsRight = true,
    isAvailable = function()
        if addon.Roles:CanAny(RIGHTS) then
            return true
        end
        return false, REASONS[addon.Roles:GetGuildRole()] or "MODULE_REASON_NO_RIGHT"
    end,
    onEnable = function()
        addon.GuildManagement.RegisterSettingsTabs()
    end,
})
