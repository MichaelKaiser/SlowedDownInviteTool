-- SlowedDownInviteTool - Guild Broker Module

local addonName, addon = ...

local function CreateOptions()
    local L = addon.L
    return {
        order = 4,
        name = L.CONFIG_GROUP_BROKER,
        type = "group",
        args = {
            fontName = {
                order = 1, name = L.CONFIG_FONT, desc = L.CONFIG_DESC_BROKER_FONT,
                type = "select",
                values = function() return addon.FontManager:GetFontValues() end,
                get = "GetBrokerFontName", set = "SetBrokerFontName",
            },
            fontSize = {
                order = 2, name = L.CONFIG_FONT_SIZE, desc = L.CONFIG_DESC_BROKER_SIZE,
                type = "range", min = 8, max = 24, step = 1,
                get = "GetBrokerFontSize", set = "SetBrokerFontSize",
            },
            background = {
                order = 3, name = L.CONFIG_BROKER_BACKGROUND,
                desc = L.CONFIG_DESC_BROKER_BACKGROUND, type = "select",
                values = function()
                    local values = { ["Blizzard Tooltip"] = L.CONFIG_BROKER_DEFAULT_BACKGROUND }
                    local media = addon.FontManager:GetMedia()
                    if media then
                        for _, name in ipairs(media:List("background")) do values[name] = name end
                    end
                    return values
                end,
                get = "GetBrokerBackground", set = "SetBrokerBackground",
            },
            backgroundColor = {
                order = 4, name = L.CONFIG_BACKGROUND_COLOR,
                desc = L.CONFIG_DESC_BROKER_COLOR, type = "color", hasAlpha = true,
                get = "GetBrokerBackgroundColor", set = "SetBrokerBackgroundColor",
            },
        },
    }
end

-- The settings stay editable while the module is disabled
addon.ConfigUI:RegisterOptions("broker", CreateOptions)

addon.Modules:Register("broker", {
    nameKey = "MODULE_BROKER",
    shortNameKey = "MODULE_BROKER_SHORT",
    descriptionKey = "MODULE_BROKER_DESC",
    isAvailable = function()
        if LibStub and LibStub:GetLibrary("LibDataBroker-1.1", true) then
            return true
        end
        return false, "MODULE_REASON_NO_BROKER_LIBRARY"
    end,
    onEnable = function()
        assert(addon.GuildBroker:Init(), "guild broker could not be started")
        -- The tooltip offers actions of other modules, so it follows their state
        addon.events:Register("broker", "MODULES_CHANGED", function()
            addon.GuildBroker:RefreshTooltip()
        end)
    end,
    onDisable = function()
        addon.GuildBroker:Disable()
    end,
})
