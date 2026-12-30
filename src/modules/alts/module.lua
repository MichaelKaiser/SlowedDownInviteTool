-- SlowedDownInviteTool - Manage Main/Twinks Module

local addonName, addon = ...

local REASONS = {
    none = "MODULE_REASON_NO_GUILD",
    unknown = "MODULE_REASON_ROLE_UNKNOWN",
}

addon.Modules:Register("alts", {
    nameKey = "MODULE_ALTS",
    shortNameKey = "MODULE_ALTS_SHORT",
    descriptionKey = "MODULE_ALTS_DESC",
    needsRight = true,
    isAvailable = function()
        if addon.Roles:Can("guild.alts") then
            return true
        end
        return false, REASONS[addon.Roles:GetGuildRole()] or "MODULE_REASON_NO_ALT_RIGHT"
    end,
    onEnable = function()
        addon.MainTwinks.RegisterSettingsTabs()
    end,
})
