-- SlowedDownInviteTool - Alerting Module
-- Shows the alerts other parts of the addon raise; open to everybody.

local addonName, addon = ...

local function PushSamples()
    for _, icon in ipairs({ "warning", "stop", "question", "info" }) do
        addon.Alerts:Push(icon, addon.L("ALERT_SAMPLE_" .. icon:upper()))
    end
end

addon.Modules:Register("alerts", {
    nameKey = "MODULE_ALERTS",
    shortNameKey = "MODULE_ALERTS_SHORT",
    descriptionKey = "MODULE_ALERTS_DESC",
    onEnable = function()
        addon.UI:Register("alerts", "alerts.test", { open = PushSamples })
        addon.AlertPopup:Start()
    end,
    onDisable = function()
        addon.AlertPopup:Stop()
    end,
})
