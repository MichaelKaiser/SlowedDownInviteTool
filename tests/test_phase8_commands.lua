-- SlowedDownInviteTool - Phase 8 Unit Tests
-- Tests for Minimap Button, Slash Commands, Command Router and the addon lifecycle

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local AssertEqual = framework.AssertEqual
local AssertNil = framework.AssertNil
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

helpers.InstallWoWMocks()
_G.UnitName = function() return "Tester" end
_G.GetRealmName = function() return "TestRealm" end

local addon = helpers.Load(
    "src.core.settings_manager",
    "src.core.config",
    "src.core.events",
    "src.core.addon",
    "src.core.config_ui",
    "src.core.roles",
    "src.core.comm",
    "src.core.ui_registry",
    "src.core.modules",
    "src.core.slash_commands",
    "src.ui.minimap_button",
    "src.modules.invite.window_access",
    "src.modules.invite.module"
)
addon.Modules:Start()

local framesBeforeRouter = #helpers.createdFrames
helpers.Load("src.core.command_router")
local routerFrame = helpers.createdFrames[framesBeforeRouter + 1]

local ProcessCommand = addon.core.ProcessCommand
local ConfigUI = addon.ConfigUI

-- ============================================================================
-- Test doubles
-- ============================================================================

local function NewMainWindowClass()
    local class = { created = 0 }
    
    function class:new()
        class.created = class.created + 1
        local window = {}
        
        function window:Initialize()
            -- Real frames are shown as soon as they are created
            self.frame = CreateFrame("Frame", "FakeMainWindow", UIParent)
        end
        function window:RestoreImportedData() class.restored = (class.restored or 0) + 1 end
        function window:Show() self.frame:Show() end
        function window:Hide() self.frame:Hide() end
        function window:IsShown() return self.frame:IsShown() end
        function window:Toggle()
            if self.frame:IsShown() then self.frame:Hide() else self.frame:Show() end
        end
        function window:SetSize(width, height) self.frame:SetSize(width, height) end
        
        return window
    end
    
    return class
end

local function Spy(target, methodName)
    local spy = { calls = 0, args = {} }
    local original = target[methodName]
    target[methodName] = function(...)
        spy.calls = spy.calls + 1
        spy.args = { ... }
    end
    function spy.restore()
        target[methodName] = original
    end
    return spy
end

local function Run(command)
    return helpers.CapturePrint(ProcessCommand, command)
end

local function ResetEnvironment()
    helpers.SetLocale("enUS")
    helpers.loggedIn = false
    addon.mainWindow = nil
    addon.MainWindow = NewMainWindowClass()
    addon.DEBUG = false
    _G.SDIT_Config = nil
    helpers.RemoveLibStub()
end

local function NewLibraries()
    local libs = { registered = {}, shown = {}, objects = {} }
    
    libs.LibDataBroker = {
        NewDataObject = function(_, name, object)
            libs.objects[name] = object
            return object
        end,
    }
    libs.LibDBIcon = {
        Register = function(_, name, object, db)
            table.insert(libs.registered, { name = name, object = object, db = db })
        end,
        Show = function(_, name) table.insert(libs.shown, { name = name, visible = true }) end,
        Hide = function(_, name) table.insert(libs.shown, { name = name, visible = false }) end,
    }
    
    local byName = {
        ["LibDBIcon-1.0"] = libs.LibDBIcon,
        ["LibDataBroker-1.1"] = libs.LibDataBroker,
    }
    helpers.InstallLibStub(byName)
    return libs
end

-- ============================================================================
-- Slash commands
-- ============================================================================

TestRunner:Describe("Slash commands", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("registers /sdtools and keeps the former commands", function()
        AssertEqual(SLASH_SDIT1, "/sdtools")
        AssertEqual(SLASH_SDIT2, "/sdit")
        AssertEqual(SLASH_SDIT3, "/sdi")
        AssertEqual(SlashCmdList["SDIT"], ProcessCommand)
    end)
    
    it("prints the help for 'help' and lists the config command", function()
        local output = helpers.Joined(Run("help"))
        AssertTrue(output:find("/sdtools config", 1, true) ~= nil, output)
        AssertTrue(output:find("/sdtools show", 1, true) ~= nil, output)
        AssertTrue(output:find("v0.1.0", 1, true) ~= nil, output)
        AssertEqual(addon.mainWindow, nil)
    end)
    
    it("opens the freshly created window on the first command", function()
        Run("")
        AssertTrue(addon.mainWindow.frame:IsShown())
        AssertEqual(addon.MainWindow.restored, 1, "Saved import is restored once on creation")
        
        Run("")
        AssertFalse(addon.mainWindow.frame:IsShown())
        AssertEqual(addon.MainWindow.restored, 1)
    end)
    
    it("toggles the main window for an empty command", function()
        Run("")
        AssertNotNil(addon.mainWindow)
        AssertTrue(addon.mainWindow.frame:IsShown())
        
        Run("")
        AssertFalse(addon.mainWindow.frame:IsShown())
    end)
    
    it("treats nil and whitespace-only input like an empty command", function()
        Run(nil)
        AssertTrue(addon.mainWindow.frame:IsShown())
        Run("\t  ")
        AssertFalse(addon.mainWindow.frame:IsShown())
    end)
    
    it("shows and hides the main window", function()
        Run("show")
        AssertTrue(addon.mainWindow.frame:IsShown())
        
        Run("hide")
        AssertFalse(addon.mainWindow.frame:IsShown())
        
        Run("open")
        AssertTrue(addon.mainWindow.frame:IsShown())
        Run("close")
        AssertFalse(addon.mainWindow.frame:IsShown())
    end)
    
    it("creates the main window only once", function()
        Run("show")
        Run("hide")
        Run("show")
        AssertEqual(addon.MainWindow.created, 1)
    end)
    
    it("does not create a window just to hide it", function()
        Run("hide")
        AssertNil(addon.mainWindow)
        AssertEqual(addon.MainWindow.created, 0)
    end)
    
    it("applies the saved settings to a new window", function()
        local spy = Spy(addon.Invite, "ApplyWindowSettings")
        Run("show")
        spy.restore()
        
        AssertEqual(spy.calls, 1)
        AssertEqual(spy.args[2], addon.mainWindow)
    end)
    
    it("reports an unavailable main window", function()
        addon.MainWindow = nil
        local output = helpers.Joined(Run("show"))
        AssertTrue(output:find(addon.L_enUS.SLASH_WINDOW_UNAVAILABLE, 1, true) ~= nil, output)
    end)
    
    it("opens the configuration with 'config' and its aliases", function()
        local spy = Spy(ConfigUI, "OpenConfig")
        Run("config")
        Run("cfg")
        Run("settings")
        spy.restore()
        
        AssertEqual(spy.calls, 3)
        AssertEqual(spy.args[1], ConfigUI)
    end)
    
    it("explains when the configuration UI is missing", function()
        local configUI = addon.ConfigUI
        addon.ConfigUI = nil
        local output = helpers.Joined(Run("config"))
        addon.ConfigUI = configUI
        
        AssertTrue(output:find(addon.L_enUS.SLASH_CONFIG_UNAVAILABLE, 1, true) ~= nil, output)
    end)
    
    it("calls the addon status for 'status'", function()
        local spy = Spy(addon.core, "PrintStatus")
        Run("status")
        spy.restore()
        AssertEqual(spy.calls, 1)
    end)
    
    it("prints version and author for 'version'", function()
        local output = helpers.Joined(Run("version"))
        AssertTrue(output:find("v0.1.0", 1, true) ~= nil, output)
        AssertTrue(output:find("SlowedDown Dev Team", 1, true) ~= nil, output)
    end)
    
    it("toggles debug mode", function()
        local output = helpers.Joined(Run("debug"))
        AssertTrue(addon.DEBUG)
        AssertTrue(output:find(addon.L_enUS.STATE_ENABLED, 1, true) ~= nil, output)
        
        output = helpers.Joined(Run("debug"))
        AssertFalse(addon.DEBUG)
        AssertTrue(output:find(addon.L_enUS.STATE_DISABLED, 1, true) ~= nil, output)
    end)
    
    it("ignores case and surrounding whitespace", function()
        local output = helpers.Joined(Run("  HeLp  "))
        AssertTrue(output:find("/sdtools config", 1, true) ~= nil, output)
        
        Run("   SHOW   ")
        AssertTrue(addon.mainWindow.frame:IsShown())
        Run("HiDe")
        AssertFalse(addon.mainWindow.frame:IsShown())
    end)
    
    it("reports unknown commands and keeps working afterwards", function()
        local output = helpers.Joined(Run("Frobnicate xyz"))
        AssertTrue(output:find("frobnicate xyz", 1, true) ~= nil, output)
        AssertTrue(output:find(addon.L_enUS.SLASH_HELP, 1, true) ~= nil, output)
        
        output = helpers.Joined(Run("help"))
        AssertTrue(output:find("/sdtools config", 1, true) ~= nil, output)
    end)
    
    it("survives rapid command sequences", function()
        for _ = 1, 10 do
            Run("show")
            Run("hide")
        end
        AssertFalse(addon.mainWindow.frame:IsShown())
        AssertEqual(addon.MainWindow.created, 1)
    end)
    
    it("prints localized texts", function()
        helpers.SetLocale("deDE")
        local output = helpers.Joined(Run("help"))
        AssertTrue(output:find(addon.L_deDE.SLASH_CONFIG, 1, true) ~= nil, output)
        
        output = helpers.Joined(Run("nonsense"))
        AssertTrue(output:find("Unbekannter Befehl: nonsense", 1, true) ~= nil, output)
    end)
end)

-- ============================================================================
-- Minimap button
-- ============================================================================

local minimapLibs

TestRunner:Describe("Minimap button", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("degrades gracefully when the libraries are missing", function()
        AssertFalse(addon.MinimapButton.Init())
        AssertFalse(addon.MinimapButton.Refresh())
    end)
    
    it("registers one launcher with LibDBIcon", function()
        minimapLibs = NewLibraries()
        
        AssertTrue(addon.MinimapButton.Init())
        AssertTrue(addon.MinimapButton.Init())
        
        AssertEqual(#minimapLibs.registered, 1)
        local entry = minimapLibs.registered[1]
        AssertEqual(entry.name, "SlowedDownInviteTool")
        AssertEqual(entry.object.type, "launcher")
        AssertEqual(entry.db, addon.SettingsManager:GetMinimapConfig())
        AssertFalse(entry.db.hide)
    end)
    
    it("opens the main window on left click and toggles it", function()
        local onClick = minimapLibs.objects["SlowedDownInviteTool"].OnClick
        
        onClick(nil, "LeftButton")
        AssertTrue(addon.mainWindow.frame:IsShown())
        onClick(nil, "LeftButton")
        AssertFalse(addon.mainWindow.frame:IsShown())
    end)
    
    it("opens the configuration on right click", function()
        local onClick = minimapLibs.objects["SlowedDownInviteTool"].OnClick
        local spy = Spy(ConfigUI, "OpenConfig")
        
        onClick(nil, "RightButton")
        onClick(nil, "MiddleButton")
        spy.restore()
        AssertEqual(spy.calls, 1)
    end)
    
    it("shows title, version and hint in the tooltip", function()
        local lines = {}
        local tooltip = { AddLine = function(_, text) table.insert(lines, text) end }
        
        minimapLibs.objects["SlowedDownInviteTool"].OnTooltipShow(tooltip)
        AssertEqual(lines[1], "SlowedDownInviteTool v0.1.0")
        AssertTrue(lines[2]:find(addon.L_enUS.MINIMAP_BUTTON_HINT, 1, true) ~= nil, lines[2])
        
        helpers.SetLocale("deDE")
        lines = {}
        minimapLibs.objects["SlowedDownInviteTool"].OnTooltipShow(tooltip)
        AssertTrue(lines[2]:find(addon.L_deDE.MINIMAP_BUTTON_HINT, 1, true) ~= nil, lines[2])
    end)
    
    it("hides and shows the button when the setting changes", function()
        helpers.InstallLibStub({ ["LibDBIcon-1.0"] = minimapLibs.LibDBIcon, ["LibDataBroker-1.1"] = minimapLibs.LibDataBroker })
        minimapLibs.shown = {}
        
        ConfigUI:SetMinimapButton(nil, false)
        AssertFalse(ConfigUI:GetMinimapButton())
        AssertTrue(addon.SettingsManager:GetMinimapConfig().hide)
        AssertFalse(minimapLibs.shown[1].visible)
        
        ConfigUI:SetMinimapButton(nil, true)
        AssertTrue(ConfigUI:GetMinimapButton())
        AssertFalse(addon.SettingsManager:GetMinimapConfig().hide)
        AssertTrue(minimapLibs.shown[2].visible)
        AssertEqual(minimapLibs.shown[2].name, "SlowedDownInviteTool")
    end)
end)

-- ============================================================================
-- Command router
-- ============================================================================

TestRunner:Describe("Command router", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("listens for ADDON_LOADED", function()
        AssertNotNil(routerFrame)
        AssertTrue(routerFrame:IsEventRegistered("ADDON_LOADED"))
    end)
    
    it("ignores other addons", function()
        local sentinel = function() end
        SlashCmdList["SDIT"] = sentinel
        
        routerFrame:Fire("ADDON_LOADED", "SomeOtherAddon")
        AssertEqual(SlashCmdList["SDIT"], sentinel)
        AssertTrue(routerFrame:IsEventRegistered("ADDON_LOADED"))
    end)
    
    it("re-registers /sdit after all files are loaded", function()
        SlashCmdList["SDIT"] = function() end
        SLASH_SDIT2 = "/sloweddowninvitetool"
        local initSpy = Spy(addon.MinimapButton, "Init")
        helpers.loggedIn = true
        
        routerFrame:Fire("ADDON_LOADED", "SlowedDownInviteTool")
        initSpy.restore()
        
        AssertEqual(SlashCmdList["SDIT"], ProcessCommand)
        AssertEqual(SLASH_SDIT2, "/sdit")
        AssertEqual(SLASH_SDIT4, "/sloweddowninvitetool")
        AssertEqual(initSpy.calls, 1)
        AssertFalse(routerFrame:IsEventRegistered("ADDON_LOADED"))
    end)
    
    it("initializes the minimap button after PLAYER_LOGIN", function()
        routerFrame:RegisterEvent("ADDON_LOADED")
        local initSpy = Spy(addon.MinimapButton, "Init")
        local configSpy = Spy(ConfigUI, "Init")
        local framesBefore = #helpers.createdFrames
        
        routerFrame:Fire("ADDON_LOADED", "SlowedDownInviteTool")
        AssertEqual(initSpy.calls, 0)
        
        local loginFrame = helpers.createdFrames[framesBefore + 1]
        AssertTrue(loginFrame:IsEventRegistered("PLAYER_LOGIN"))
        
        loginFrame:Fire("PLAYER_LOGIN")
        initSpy.restore()
        configSpy.restore()
        
        AssertEqual(initSpy.calls, 1)
        AssertEqual(configSpy.calls, 1)
        AssertFalse(loginFrame:IsEventRegistered("PLAYER_LOGIN"))
    end)
end)

-- ============================================================================
-- Event manager
-- ============================================================================

TestRunner:Describe("Event manager", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("delivers events with arguments to every listener", function()
        local received = {}
        addon.events:RegisterEvent("TEST_EVENT", function(event, a, b) table.insert(received, { event, a, b }) end)
        addon.events:RegisterEvent("TEST_EVENT", function(event, a) table.insert(received, { "second", a }) end)
        
        addon.events:FireEvent("TEST_EVENT", 1, 2)
        AssertEqual(#received, 2)
        AssertEqual(received[1][1], "TEST_EVENT")
        AssertEqual(received[1][3], 2)
        AssertEqual(received[2][2], 1)
    end)
    
    it("unregisters listeners", function()
        local count = 0
        local function listener() count = count + 1 end
        addon.events:RegisterEvent("TEST_UNREGISTER", listener)
        addon.events:FireEvent("TEST_UNREGISTER")
        
        addon.events:UnregisterEvent("TEST_UNREGISTER", listener)
        addon.events:UnregisterEvent("NEVER_REGISTERED", listener)
        addon.events:FireEvent("TEST_UNREGISTER")
        AssertEqual(count, 1)
    end)
    
    it("isolates failing listeners", function()
        local reached = false
        addon.events:RegisterEvent("TEST_ERROR", function() error("boom") end)
        addon.events:RegisterEvent("TEST_ERROR", function() error({ code = 1 }) end)
        addon.events:RegisterEvent("TEST_ERROR", function() reached = true end)
        
        addon.events:FireEvent("TEST_ERROR")
        AssertTrue(reached)
    end)
    
    it("ignores events without listeners", function()
        addon.events:FireEvent("NOBODY_LISTENS", 1)
    end)
    
    it("exposes the same API through addon.core.events", function()
        local count = 0
        local function listener() count = count + 1 end
        addon.core.events.RegisterEvent("TEST_CORE", listener)
        addon.core.events.FireEvent("TEST_CORE")
        addon.core.events.UnregisterEvent("TEST_CORE", listener)
        addon.core.events.FireEvent("TEST_CORE")
        AssertEqual(count, 1)
    end)
    
    it("translates WoW events into addon events", function()
        local wowFrame
        for _, frame in ipairs(helpers.createdFrames) do
            if frame.events.GROUP_ROSTER_UPDATE then
                wowFrame = frame
            end
        end
        AssertNotNil(wowFrame)
        
        local fired = {}
        for _, name in ipairs({ "GROUP_CHANGED", "GUILD_ROSTER_CHANGED", "PLAYER_ZONE_CHANGED" }) do
            addon.events:RegisterEvent(name, function() table.insert(fired, name) end)
        end
        
        wowFrame:Fire("GROUP_ROSTER_UPDATE")
        wowFrame:Fire("RAID_ROSTER_UPDATE")
        wowFrame:Fire("GUILD_ROSTER_UPDATE")
        wowFrame:Fire("PLAYER_ENTERING_WORLD")
        AssertEqual(table.concat(fired, ","), "GROUP_CHANGED,GROUP_CHANGED,GUILD_ROSTER_CHANGED,PLAYER_ZONE_CHANGED")
    end)
end)

TestRunner:Describe("Event throttling", function(it, suite)
    local timers, now
    
    suite.beforeEach = function()
        ResetEnvironment()
        timers, now = {}, 100
        _G.GetTime = function() return now end
        _G.C_Timer.NewTimer = function(delay, fn)
            local timer = { delay = delay, fn = fn, cancelled = false }
            function timer:Cancel() self.cancelled = true end
            table.insert(timers, timer)
            return timer
        end
    end
    
    local function FireTimers()
        for _, timer in ipairs(timers) do
            if not timer.cancelled then
                timer.fn()
            end
        end
        timers = {}
    end
    
    it("runs a throttled function immediately and collapses repeated calls", function()
        local calls = 0
        local function run() calls = calls + 1 end
        
        addon.core.events.Throttle("t1", run, 5)
        AssertEqual(calls, 1)
        
        now = 101
        addon.core.events.Throttle("t1", run, 5)
        addon.core.events.Throttle("t1", run, 5)
        AssertEqual(calls, 1)
        AssertEqual(#timers, 1)
        AssertEqual(timers[1].delay, 4)
        
        now = 105
        FireTimers()
        AssertEqual(calls, 2)
        
        now = 106
        addon.core.events.Throttle("t1", run, 5)
        AssertEqual(#timers, 1)
    end)
    
    it("debounces to a single call after the last trigger", function()
        local calls = 0
        local function run() calls = calls + 1 end
        
        addon.core.events.Debounce("d1", run, 2)
        addon.core.events.Debounce("d1", run, 2)
        addon.core.events.Debounce("d1", run, 2)
        AssertEqual(calls, 0)
        AssertEqual(#timers, 3)
        AssertTrue(timers[1].cancelled and timers[2].cancelled)
        
        FireTimers()
        AssertEqual(calls, 1)
        
        addon.core.events.Debounce("d1", run, 2)
        FireTimers()
        AssertEqual(calls, 2)
    end)
end)

-- ============================================================================
-- Addon lifecycle
-- ============================================================================

TestRunner:Describe("Addon lifecycle", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    local coreFrame
    for _, frame in ipairs(helpers.createdFrames) do
        if frame.events.PLAYER_LOGIN and frame.events.ADDON_LOADED and not frame.events.GROUP_ROSTER_UPDATE and frame ~= routerFrame then
            coreFrame = frame
        end
    end
    
    it("registers for ADDON_LOADED and PLAYER_LOGIN", function()
        AssertNotNil(coreFrame)
    end)
    
    it("is not initialized before the addon is loaded", function()
        AssertFalse(addon.core.state.IsLoaded())
        AssertFalse(addon.core.state.IsInitialized())
        
        coreFrame:Fire("ADDON_LOADED", "SomeOtherAddon")
        AssertFalse(addon.core.state.IsLoaded())
    end)
    
    it("initializes configuration and data once the player is logged in", function()
        coreFrame:Fire("ADDON_LOADED", "SlowedDownInviteTool")
        AssertTrue(addon.core.state.IsLoaded())
        AssertFalse(addon.core.state.IsInitialized())
        
        coreFrame:Fire("PLAYER_LOGIN")
        AssertTrue(addon.core.state.IsPlayerLoggedIn())
        AssertTrue(addon.core.state.IsInitialized())
        
        AssertEqual(SDIT_Config.window.width, 680)
        AssertNotNil(SDIT_Data.members)
        AssertNotNil(SDIT_WindowState.expandedCategories)
    end)
    
    it("prints the status without errors", function()
        addon.core.PrintStatus()
    end)
end)

_G.RunPhase8Tests = function()
    TestRunner:Run()
end

if select("#", ...) == 0 then
    _G.RunPhase8Tests()
end
