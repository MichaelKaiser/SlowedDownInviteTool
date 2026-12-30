-- SlowedDownInviteTool - Tag Management Module
-- Tags and their rights, for the guild master only.

local addonName, addon = ...

local REASONS = {
    none = "MODULE_REASON_NO_GUILD",
    unknown = "MODULE_REASON_ROLE_UNKNOWN",
}

addon.Modules:Register("tags", {
    nameKey = "MODULE_TAGS",
    shortNameKey = "MODULE_TAGS_SHORT",
    descriptionKey = "MODULE_TAGS_DESC",
    needsRight = true,
    isAvailable = function()
        if addon.Roles:Can("tags.manage") then
            return true
        end
        return false, REASONS[addon.Roles:GetGuildRole()] or "MODULE_REASON_NOT_GUILD_MASTER"
    end,
    onEnable = function()
        addon.TagManagement.RegisterSettingsTabs()
    end,
})
