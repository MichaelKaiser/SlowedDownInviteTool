-- SlowedDownInviteTool - Guild Articles Module
-- Guild news written in Markdown, drafts and the "Slowed Down Daily" page.

local addonName, addon = ...

local REASONS = {
    none = "MODULE_REASON_NO_GUILD",
    unknown = "MODULE_REASON_ROLE_UNKNOWN",
}

local function OpenArticle(id)
    if not addon.UI:Open("core.settings", "Show", "news") then
        return false
    end
    local tab = addon.settingsWindow.tabs.news
    if not tab or not tab.registered then
        return false
    end
    return tab.controller:Select(id)
end

addon.Modules:Register("news", {
    nameKey = "MODULE_NEWS",
    shortNameKey = "MODULE_NEWS_SHORT",
    descriptionKey = "MODULE_NEWS_DESC",
    isAvailable = function()
        local reason = REASONS[addon.Roles:GetGuildRole()]
        return reason == nil, reason
    end,
    onEnable = function()
        addon.NewsUI.RegisterSettingsTabs()
        addon.UI:Register("news", "news.article", { open = OpenArticle })
        addon.UI:Register("news", "news.daily", {
            open = function()
                return addon.NewsUI.Daily:Open()
            end,
        })
        addon.NewsUI.Daily:Start()
        addon.NewsUI.Alerts:Start()
    end,
    onDisable = function()
        addon.NewsUI.Daily:Stop()
        addon.NewsUI.Alerts:Stop()
    end,
})
