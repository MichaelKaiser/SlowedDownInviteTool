-- SlowedDownInviteTool - UI Entry Points
-- Windows are opened by id, so callers do not depend on the module that provides them.

local addonName, addon = ...

local UI = { entries = {}, settingsTabs = {} }

local function NotifyTabsChanged()
    if addon.events and addon.events.FireEvent then
        addon.events:FireEvent("SETTINGS_TABS_CHANGED")
    end
end

-- entry = { open = function(...), isAvailable = function() (optional) }
function UI:Register(owner, id, entry)
    entry.owner = owner
    self.entries[id] = entry
end

-- A tab of the settings window, shown in registration order. build(window, panel) creates the
-- content once per window and returns { show = function(), release = function() } (both optional);
-- release runs when the tab is unregistered.
function UI:RegisterSettingsTab(owner, id, labelKey, build)
    local tab = { owner = owner, id = id, labelKey = labelKey, build = build }
    for index, existing in ipairs(self.settingsTabs) do
        if existing.id == id then
            self.settingsTabs[index] = tab
            return
        end
    end
    self.settingsTabs[#self.settingsTabs + 1] = tab
    NotifyTabsChanged()
end

function UI:UnregisterAll(owner)
    for id, entry in pairs(self.entries) do
        if entry.owner == owner then
            self.entries[id] = nil
        end
    end

    local removed = false
    for index = #self.settingsTabs, 1, -1 do
        if self.settingsTabs[index].owner == owner then
            table.remove(self.settingsTabs, index)
            removed = true
        end
    end
    if removed then
        NotifyTabsChanged()
    end
end

function UI:IsAvailable(id)
    local entry = self.entries[id]
    if not entry then
        return false
    end
    return not entry.isAvailable or entry.isAvailable() == true
end

function UI:Open(id, ...)
    if not self:IsAvailable(id) then
        return false
    end
    return self.entries[id].open(...) ~= false
end

UI:Register("core", "core.settings", {
    isAvailable = function()
        return addon.Roles:Can("guild.manage")
    end,
    open = function()
        addon.settingsWindow = addon.settingsWindow or addon.SettingsWindow:new()
        addon.settingsWindow:Show()
    end,
})

UI:Register("core", "core.options", {
    isAvailable = function()
        return addon.ConfigUI ~= nil and addon.ConfigUI.OpenConfig ~= nil
    end,
    open = function()
        return addon.ConfigUI:OpenConfig()
    end,
})

addon.UI = UI
addon.core.UI = UI
