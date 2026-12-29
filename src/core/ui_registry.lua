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

-- A tab of the main window, shown in registration order. build(window, panel, title) creates the
-- content once per window and returns a controller: { OnShow, OnHide, OnRelease, OnResize } (all
-- optional). OnRelease runs when the tab is unregistered or hidden; without OnResize a tab is
-- rebuilt after the window size changed. isVisible() (optional) hides the tab from players
-- without the right for it. layout = { first = true (top of the sidebar), fillsPanel = true (no
-- title) }.
function UI:RegisterSettingsTab(owner, id, labelKey, build, isVisible, layout)
    local tab = {
        owner = owner, id = id, labelKey = labelKey, build = build, isVisible = isVisible,
        layout = layout or {},
    }
    for index, existing in ipairs(self.settingsTabs) do
        if existing.id == id then
            self.settingsTabs[index] = tab
            return
        end
    end
    table.insert(self.settingsTabs, tab.layout.first and 1 or #self.settingsTabs + 1, tab)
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

-- The main window "Slowed Down Tools", open to everybody; its tabs check the rights.
-- action: "Show" (default), "Toggle" or "Hide"; tab: optional tab to select
UI:Register("core", "core.settings", {
    open = function(action, tab)
        action = action or "Show"
        local window = addon.settingsWindow
        if action == "Hide" then
            if window then
                window:Hide()
            end
            return true
        end
        if not window then
            if not addon.SettingsWindow then
                print("|cFFFF0000" .. addon.L.SLASH_WINDOW_UNAVAILABLE .. "|r")
                return false
            end
            window = addon.SettingsWindow:new()
            addon.settingsWindow = window
        end
        if action == "Toggle" and window:IsShown() and (not tab or window.activeTab == tab) then
            window:Hide()
        else
            window:Show(tab)
        end
        return true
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
