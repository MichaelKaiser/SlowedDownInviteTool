-- SlowedDownInviteTool - Module management tests
-- Boots the whole addon like the client does and checks module states, roles, reloads and
-- that disabled modules leave nothing running behind.

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual

local ADDON_NAME = "SlowedDownInviteTool"

helpers.InstallWoWMocks()
UIParent:SetSize(1000, 800)
_G.UnitName = function() return "Tester" end
_G.GetRealmName = function() return "TestRealm" end
_G.GetNumGuildMembers = function() return 0, 0 end
_G.GetNumGroupMembers = function() return 0 end
_G.IsInRaid = function() return false end
_G.IsInGroup = function() return false end
_G.GetZoneText = function() return "Zone" end
_G.GetRealZoneText = _G.GetZoneText

local createFrame = CreateFrame
_G.CreateFrame = function(...)
    local frame = createFrame(...)
    function frame:CreateTexture() return createFrame("Texture", nil, self) end
    frame.CreateLine = frame.CreateTexture
    return frame
end

-- guildKnown = false mimics the client before the guild data has arrived
local inGuild, guildKnown, officer, dataObjects
_G.IsInGuild = function() return inGuild end
_G.GetGuildInfo = function()
    if guildKnown then
        return "Guild", "Rank", 3
    end
end
_G.C_GuildInfo = { IsGuildOfficer = function() return officer end, GuildRoster = function() end }

local function Boot()
    local addon = {}
    local firstFrame = #helpers.createdFrames + 1
    helpers.loggedIn = false
    _G.SlashCmdList = {}

    local function Fire(event, ...)
        local last = #helpers.createdFrames
        for index = firstFrame, last do
            local frame = helpers.createdFrames[index]
            if frame.events[event] then
                frame:Fire(event, ...)
            end
        end
    end

    helpers.CapturePrint(function()
        for line in io.lines(ADDON_NAME .. ".toc") do
            local path = line:match("^([^#].-%.lua)%s*$")
            if path then
                assert(loadfile((path:gsub("\\", "/"))))(ADDON_NAME, addon)
            end
        end
        Fire("ADDON_LOADED", ADDON_NAME)
        helpers.loggedIn = true
        Fire("PLAYER_LOGIN")
    end)

    return addon, Fire
end

local function Reset()
    _G.SDIT_Config, _G.SDIT_Data, _G.SDIT_WindowState, _G.SDIT_CharacterDB = nil, nil, nil, nil
    _G.SDIT_TagDB, _G.SDIT_ProfessionDB, _G.SDIT_Alerts = nil, nil, nil
    inGuild, guildKnown, officer, dataObjects = true, true, false, 0
    helpers.InstallLibStub({ ["LibDataBroker-1.1"] = {
        NewDataObject = function(_, _, object)
            dataObjects = dataObjects + 1
            return object
        end,
    } })
end

local function Status(addon, id)
    return (addon.Modules:GetStatus(id))
end

TestRunner:Describe("Modules - states", function(it, suite)
    suite.beforeEach = Reset

    it("enables available modules on a fresh install and never reports planned ones", function()
        local addon = Boot()

        AssertEqual(Status(addon, "invite"), "active")
        AssertEqual(Status(addon, "broker"), "active")
        AssertEqual(Status(addon, "guild"), "unavailable")
        AssertEqual(Status(addon, "loot"), "planned")
        AssertEqual(addon.Modules:SetEnabled("loot", true), false)
        AssertEqual(addon.Modules:IsActive("loot"), false)
    end)

    it("follows role changes, starting with unknown guild data, without storing a choice", function()
        guildKnown, officer = false, true
        local addon, Fire = Boot()
        local _, reason = addon.Modules:GetStatus("guild")
        AssertEqual(reason, "MODULE_REASON_ROLE_UNKNOWN")

        guildKnown = true
        Fire("PLAYER_GUILD_UPDATE", "player")
        AssertEqual(Status(addon, "guild"), "active")

        officer = false
        Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(Status(addon, "guild"), "unavailable")
        AssertEqual(addon.Modules:IsEnabled("guild"), true)

        officer = true
        Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(Status(addon, "guild"), "active")
    end)

    it("keeps an explicit deactivation across reloads and role changes", function()
        officer = true
        local addon = Boot()
        addon.Modules:SetEnabled("guild", false)
        addon.Modules:SetEnabled("broker", false)

        local reloaded, Fire = Boot()
        AssertEqual(Status(reloaded, "guild"), "disabled")
        AssertEqual(Status(reloaded, "broker"), "disabled")
        AssertEqual(dataObjects, 1, "a disabled broker must not create a data object")
        officer = false
        Fire("GUILD_ROSTER_UPDATE")
        officer = true
        Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(Status(reloaded, "guild"), "disabled")
    end)
end)

TestRunner:Describe("Modules - side effects", function(it, suite)
    suite.beforeEach = Reset

    it("stops the broker and resumes it without a second object or handler", function()
        local addon = Boot()
        local broker = addon.GuildBroker
        local updates = 0
        local update = broker.Update
        broker.Update = function(self)
            updates = updates + 1
            return update(self)
        end

        addon.Modules:SetEnabled("broker", false)
        addon.events:FireEvent("CHARACTER_DB_CHANGED")
        AssertEqual(updates, 0)
        Assert(not next(broker.eventFrame.events), "broker still listens to client events")
        AssertEqual(broker.object.text, addon.L.BROKER_DISABLED)

        addon.Modules:SetEnabled("broker", true)
        addon.Modules:Refresh()
        updates = 0
        addon.events:FireEvent("CHARACTER_DB_CHANGED")
        AssertEqual(updates, 1)
        AssertEqual(dataObjects, 1)
    end)

    it("suspends the invite window, its listeners and a pending raid conversion", function()
        local addon = Boot()
        SlashCmdList.SDIT("show")
        local window = addon.mainWindow
        window:GetTableContainer()
        local invites = 0
        window.ExecuteQueuedInvites = function() invites = invites + 1 end
        window.pendingRaidPrompt = 6
        _G.StaticPopup_Hide = function() window:CancelRaidConversion() end

        addon.Modules:SetEnabled("invite", false)
        _G.StaticPopup_Hide = nil
        AssertEqual(invites, 0)
        AssertEqual(window:IsShown(), false)
        AssertEqual(window.frame:GetScript("OnUpdate"), nil)
        AssertEqual(window.tableEventsRegistered, false)
        -- The window stays usable without the invite list
        SlashCmdList.SDIT("show")
        Assert(addon.settingsWindow:IsShown(), "window not opened")
        AssertEqual(addon.settingsWindow.tabs.invite.registered, false)
        AssertEqual(window:IsShown(), false)

        addon.Modules:SetEnabled("invite", true)
        Assert(window.tableEventsRegistered, "listeners not restored")
        Assert(window.frame:GetScript("OnUpdate"), "status polling not restored")
        AssertEqual(addon.settingsWindow.order[1], "invite")
        Assert(window:IsShown(), "invite list not restored")
    end)

    it("removes the guild management tabs from an open settings window", function()
        officer = true
        local addon, Fire = Boot()
        Assert(addon.UI:Open("core.settings"))
        local settings = addon.settingsWindow
        settings:SelectTab("characters")

        officer = false
        Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(settings.tabs.characters.button:IsShown(), false)
        AssertEqual(settings.tabs.import, nil, "only the guild master imports")
        AssertEqual(settings.tabs.versions.button:IsShown(), false)
        AssertEqual(settings.activeTab, "invite")

        officer = true
        Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(settings.tabs.characters.button:IsShown(), true)
        addon.Modules:SetEnabled("guild", false)
        addon.Modules:SetEnabled("guild", true)
        AssertEqual(#addon.UI.settingsTabs, 7, "tabs registered twice or lost")
    end)

    it("reopens the tab the player used last, also after a reload", function()
        officer = true
        local addon = Boot()
        SlashCmdList.SDIT("")
        AssertEqual(addon.settingsWindow.activeTab, "invite")
        addon.settingsWindow.tabs.characters.button:Click()
        SlashCmdList.SDIT("")
        AssertEqual(addon.settingsWindow:IsShown(), false)

        local reloaded = Boot()
        SlashCmdList.SDIT("")
        AssertEqual(reloaded.settingsWindow.activeTab, "characters")

        -- A tab that is gone falls back to the first one
        officer = false
        local demoted = Boot()
        SlashCmdList.SDIT("")
        AssertEqual(demoted.settingsWindow.activeTab, "invite")
    end)

    it("follows the window size and lets '+' of the broker open the invite list", function()
        officer = true
        local addon = Boot()
        SlashCmdList.SDIT("show")
        local window = addon.settingsWindow
        window.tabs.characters.button:Click()
        local panel = window.tabs.characters.panel

        addon.ConfigUI:SetWindowWidth(nil, 900)
        AssertEqual(window.content:GetWidth(), 896)
        AssertEqual(addon.mainWindow.width, 896)
        AssertEqual(window.tabs.characters.panel, panel, "rebuilt while the slider moves")
        window.tabs.versions.button:Click()
        window.tabs.characters.button:Click()
        Assert(window.tabs.characters.panel ~= panel, "not rebuilt for the new size")
        Assert(window.tabs.characters.panel:IsShown())

        window.minimizeButton:Click()
        Assert(addon.UI:Open("invite.window", "Show"))
        AssertEqual(window.activeTab, "invite")
        AssertEqual(window.isMinimized, false)
    end)

    it("starts dependencies first and releases a module that fails to start", function()
        local addon = Boot()
        local log, calls = {}, 0
        addon.Modules:Register("base", {
            onEnable = function() log[#log + 1] = "base" end,
            onDisable = function() log[#log + 1] = "-base" end,
        })
        addon.Modules:Register("child", {
            dependencies = { "base" },
            onEnable = function() log[#log + 1] = "child" end,
            onDisable = function() log[#log + 1] = "-child" end,
        })
        addon.Modules:Register("broken", {
            onEnable = function()
                addon.events:Register("broken.part", "TEST", function() calls = calls + 1 end)
                error("boom")
            end,
        })
        helpers.CapturePrint(function() addon.Modules:Refresh() end)
        addon.Modules:SetEnabled("base", false)

        AssertEqual(table.concat(log, ","), "base,child,-child,-base")
        AssertEqual(Status(addon, "broken"), "error")
        addon.events:FireEvent("TEST")
        AssertEqual(calls, 0)
    end)

    it("lists every module with its state in the options", function()
        local addon = Boot()
        local args = addon.ConfigUI.CreateOptions().args.modules.args

        AssertEqual(args.invite.get(), true)
        AssertEqual(args.loot.get(), false)
        AssertEqual(args.loot.disabled, true)
        Assert(args.guildStatus.name():find(addon.L.MODULE_REASON_NO_RIGHT, 1, true))
        args.invite.set(nil, false)
        AssertEqual(Status(addon, "invite"), "disabled")

        -- Everybody can open the window from the options
        args.openSettings.func()
        Assert(addon.settingsWindow.frame:IsShown(), "settings window not opened")
    end)
end)

TestRunner:Describe("Modules - version overview", function(it, suite)
    local sent, timers, previousChatInfo, previousTimer, previousGetTime, previousRoster, now

    suite.beforeEach = function()
        Reset()
        sent, timers, now = {}, {}, 100
        previousChatInfo, previousTimer, previousGetTime = _G.C_ChatInfo, _G.C_Timer, _G.GetTime
        previousRoster = _G.GetGuildRosterInfo
        _G.C_ChatInfo = {
            RegisterAddonMessagePrefix = function() return true end,
            SendAddonMessage = function(_, message)
                sent[#sent + 1] = message
                return true
            end,
        }
        _G.C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
        _G.GetTime = function() return now end
    end
    suite.afterEach = function()
        _G.C_ChatInfo, _G.C_Timer, _G.GetTime = previousChatInfo, previousTimer, previousGetTime
        _G.GetGuildRosterInfo, _G.GetNumGuildMembers = previousRoster, function() return 0, 0 end
    end

    local function RunTimers()
        while #timers > 0 do
            table.remove(timers, 1)()
        end
    end

    local function Receive(addon, message, sender)
        return addon.Comm:Dispatch("SDIT", message, "GUILD", sender or "Member-Realm")
    end

    local function Entry(addon)
        return addon.VersionCommunication:GetVersions()[1]
    end

    it("answers with the active modules and reports later changes once", function()
        local addon = Boot()
        -- The database sync after login is delayed by a timer as well
        RunTimers()
        addon.Modules:SetEnabled("news", false)
        addon.Modules:SetEnabled("alerts", false)
        sent = {}
        addon.Modules:SetEnabled("broker", false)

        Receive(addon, "VERSION_REQUEST")
        RunTimers()
        AssertEqual(sent[1], "VERSION:" .. tostring(addon.VERSION))
        AssertEqual(sent[2], "MODULES:1:invite")

        sent = {}
        addon.Modules:SetEnabled("broker", true)
        addon.Modules:SetEnabled("invite", false)
        RunTimers()
        AssertEqual(table.concat(sent, ","), "MODULES:1:broker")

        sent = {}
        addon.Modules:Refresh()
        addon.Modules:SetEnabled("broker", false)
        RunTimers()
        AssertEqual(table.concat(sent, ","), "MODULES:1:", "no active module is a statement too")
    end)

    it("tells unknown modules apart from none, also in mixed version operation", function()
        local addon = Boot()

        Receive(addon, "VERSION:1.5.0")
        AssertEqual(Entry(addon).modules, nil)
        Receive(addon, "MODULES:1:")
        AssertEqual(#Entry(addon).modules, 0)
        Receive(addon, "MODULES:1:invite,newthing")
        AssertEqual(table.concat(Entry(addon).modules, ","), "invite,newthing")

        -- Unreadable lists and formats of newer versions change nothing and raise no error
        for _, message in ipairs({ "MODULES:2:invite", "MODULES:1:In vite", "MODULES",
            "MODULES:1:" .. string.rep("a", 17) }) do
            Receive(addon, message)
        end
        AssertEqual(#Entry(addon).modules, 2)

        -- The player switched back to a version that only answers with VERSION
        Receive(addon, "VERSION:1.5.0")
        AssertEqual(Entry(addon).modules, nil)

        -- Modules alone do not list a player
        Receive(addon, "MODULES:1:invite", "Stranger")
        AssertEqual(#addon.VersionCommunication:GetVersions(), 1)
    end)

    it("keeps the list of a recent request and adds late answers", function()
        local addon = Boot()
        local versions = addon.VersionCommunication
        Assert(versions:RequestVersions())
        Receive(addon, "VERSION:1.5.0")
        RunTimers()

        sent, now = {}, 105
        Assert(versions:RequestVersions())
        AssertEqual(#sent, 0, "asked again too soon")
        AssertEqual(#versions:GetVersions(), 1)
        now = 400
        Receive(addon, "VERSION:1.5.0", "Late Member")
        AssertEqual(#versions:GetVersions(), 2)

        Assert(versions:RequestVersions())
        AssertEqual(table.concat(sent, ","), "VERSION_REQUEST")
        AssertEqual(#versions:GetVersions(), 0)
    end)

    it("renders module states and marks players who went offline", function()
        officer = true
        local addon, Fire = Boot()
        Assert(addon.UI:Open("core.settings"))
        local rows = addon.settingsWindow.versionRows
        Receive(addon, "VERSION:1.5.0", "Alt")
        Receive(addon, "VERSION:2.0.0", "Neu")
        Receive(addon, "MODULES:1:", "Neu")
        AssertEqual(rows[1].modules.text, addon.L.VERSIONS_MODULES_UNKNOWN)
        AssertEqual(rows[2].modules.text, addon.L.VERSIONS_MODULES_NONE)
        Receive(addon, "MODULES:1:invite,guild,newthing", "Neu")
        AssertEqual(rows[2].modules.text, "Invite, " .. addon.L.MODULE_GUILD_SHORT .. ", newthing")

        local online = false
        _G.GetNumGuildMembers = function() return 1, 0 end
        _G.GetGuildRosterInfo = function()
            return "Neu-Realm", "Rank", 3, 60, "Mage", "Zone", "", "", online
        end
        Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(rows[1].name.text, "Alt", "a player missing in the roster is not offline")
        AssertEqual(rows[2].name.text, "Neu " .. addon.L.VERSIONS_OFFLINE)

        -- An answer proves the player is back, even before the roster knows it
        Receive(addon, "VERSION:2.0.0", "Neu")
        AssertEqual(rows[2].name.text, "Neu")
    end)
end)

TestRunner:Describe("Alerting", function(it, suite)
    local sounds, previousPlaySound

    suite.beforeEach = function()
        Reset()
        sounds, previousPlaySound = 0, _G.PlaySound
        _G.PlaySound = function() sounds = sounds + 1 end
    end
    suite.afterEach = function()
        _G.PlaySound = previousPlaySound
    end

    it("shows one alert after the other until OK removes it, also after a reload", function()
        local addon = Boot()
        local popup = addon.AlertPopup
        AssertEqual(popup:IsShown(), false)

        addon.Alerts:Push("stop", "first")
        addon.Alerts:Push("question", "second")
        addon.Alerts:Push("info", "third")
        AssertEqual(popup.text.text, "first")
        Assert(popup.icon.texture:match("alert_stop%.tga$"))
        AssertEqual(popup.count.text, "2")
        AssertEqual(sounds, 1, "alerts raised together sound once")

        popup.okButton:Click()
        AssertEqual(popup.text.text, "second")
        AssertEqual(popup.count.text, "1")

        addon = Boot()
        popup = addon.AlertPopup
        AssertEqual(popup.text.text, "second")
        popup.okButton:Click()
        AssertEqual(popup.badge:IsShown(), false, "no badge for the last alert")
        popup.okButton:Click()
        AssertEqual(popup:IsShown(), false)
        AssertEqual(addon.Alerts:Count(), 0)
    end)

    it("rejects unknown symbols and empty texts and raises a keyed alert only once", function()
        local addon = Boot()
        AssertEqual(addon.Alerts:Push("skull", "text"), nil)
        AssertEqual(addon.Alerts:Push("info", "  "), nil)
        local id = addon.Alerts:Push("info", "due", "notes:1")
        AssertEqual(addon.Alerts:Push("info", "due", "notes:1"), id)
        AssertEqual(addon.Alerts:Count(), 1)
    end)

    it("waits while the player is in combat", function()
        local addon, Fire = Boot()
        Fire("PLAYER_REGEN_DISABLED")
        addon.Alerts:Push("warning", "later")
        AssertEqual(addon.AlertPopup:IsShown(), false)
        AssertEqual(sounds, 0)

        Fire("PLAYER_REGEN_ENABLED")
        AssertEqual(addon.AlertPopup:IsShown(), true)
        AssertEqual(sounds, 1)
    end)

    it("keeps alerts waiting while the module is switched off", function()
        local addon = Boot()
        addon.Modules:SetEnabled("alerts", false)
        local lines = helpers.CapturePrint(addon.core.ProcessCommand, "alert")
        Assert(helpers.Joined(lines):find(addon.L.SLASH_ALERT_UNAVAILABLE, 1, true))
        addon.Alerts:Push("info", "kept")
        AssertEqual(addon.AlertPopup:IsShown(), false)

        addon.Modules:SetEnabled("alerts", true)
        AssertEqual(addon.AlertPopup.text.text, "kept")
        addon.core.ProcessCommand("alert")
        AssertEqual(addon.Alerts:Count(), 5, "one sample per symbol")
    end)
end)

TestRunner:Run()
