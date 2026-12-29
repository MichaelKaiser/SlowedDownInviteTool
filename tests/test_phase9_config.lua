-- SlowedDownInviteTool - Phase 9 Unit Tests
-- Tests for configuration: SettingsManager, ConfigUI (options, getters, setters, dialog)

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local AssertEqual = framework.AssertEqual
local AssertNil = framework.AssertNil
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

helpers.InstallWoWMocks()

-- Font objects record every SetFont call; paths listed in `rejected` fail like unloadable font files.
local rejectedFonts = {}
_G.CreateFont = function(name)
    local font = { name = name, calls = {} }
    function font:CopyFontObject(template) self.template = template end
    function font:SetFont(path, size, flags)
        table.insert(self.calls, { path = path, size = size, flags = flags })
        return not rejectedFonts[path]
    end
    _G[name] = font
    return font
end

local addon = helpers.Load(
    "src.core.settings_manager",
    "src.core.config",
    "src.core.events",
    "src.core.config_ui",
    "src.core.ui_registry",
    "src.core.modules",
    "src.core.slash_commands",
    "src.ui.fonts",
    "src.core.roles",
    "src.ui.styles",
    "src.ui.settings_window",
    "src.modules.invite.window_access",
    "src.modules.invite.module"
)
addon.Modules:Start()

local Settings = addon.SettingsManager
local ConfigUI = addon.ConfigUI

local function ResetEnvironment()
    helpers.SetLocale("enUS")
    helpers.RemoveLibStub()
    addon.mainWindow = nil
    addon.MainWindow = nil
    addon.DEBUG = false
    _G.SDIT_Config = nil
    _G.SDIT_Data = nil
    _G.SDIT_WindowState = nil
end

local function NewWindow()
    local window = { frame = CreateFrame("Frame", "FakeMainWindow", nil, "BackdropTemplate") }
    function window:SetSize(width, height) self.frame:SetSize(width, height) end
    window.frame:SetBackdrop({ edgeSize = 16 })
    addon.mainWindow = window
    return window
end
local function NewAceLibraries(withBlizzardOptions)
    local libs = { registered = {}, opened = {}, closed = {}, blizzard = {} }
    libs.AceConfig = {
        RegisterOptionsTable = function(_, name, options) table.insert(libs.registered, { name = name, options = options }) end,
    }
    libs.AceConfigDialog = {
        Open = function(_, name) table.insert(libs.opened, name) end,
        Close = function(_, name) table.insert(libs.closed, name) end,
    }
    if withBlizzardOptions then
        libs.AceConfigDialog.AddToBlizOptions = function(_, name, title)
            table.insert(libs.blizzard, { name = name, title = title })
            return { name = title }, "SDIT_CATEGORY"
        end
    end
    helpers.InstallLibStub({ ["AceConfig-3.0"] = libs.AceConfig, ["AceConfigDialog-3.0"] = libs.AceConfigDialog })
    return libs
end

-- Visits every setting of the options table as (key, option); the module overview is no setting.
local function EachOption(options, fn)
    for groupKey, group in pairs(options.args) do
        if groupKey ~= "modules" then
            for key, option in pairs(group.args) do
                fn(key, option)
            end
        end
    end
end

-- ============================================================================
-- SettingsManager
-- ============================================================================

TestRunner:Describe("SettingsManager defaults", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("provides defaults for every configurable option", function()
        local config = Settings:InitializeConfig()
        
        AssertTrue(config.minimap.show)
        AssertEqual(config.window.width, 680)
        AssertEqual(config.window.height, 560)
        AssertEqual(config.window.borderWidth, 2)
        AssertEqual(config.window.opacity, 0.9)
        AssertFalse(config.window.locked)
        AssertEqual(config.appearance.backgroundColor.a, 0.9)
        AssertEqual(config.appearance.fontName, "Friz Quadrata TT")
        AssertEqual(config.appearance.fontPath, "Fonts\\FRIZQT__.TTF")
        AssertEqual(config.appearance.fontSize, 12)
        AssertTrue(config.profilePerChar)
    end)
    
    it("keeps saved values and fills in the missing ones", function()
        SDIT_Config = { window = { width = 800 }, minimap = { show = false } }
        
        local config = Settings:InitializeConfig()
        AssertEqual(config.window.width, 800)
        AssertEqual(config.window.height, 560)
        AssertFalse(config.minimap.show)
    end)
    
    it("replaces the former default window sizes but keeps custom sizes", function()
        SDIT_Config = { window = { width = 400, height = 600 } }
        local config = Settings:InitializeConfig()
        AssertEqual(config.window.width, 680)
        AssertEqual(config.window.height, 560)
        
        SDIT_Config = { window = { width = 680, height = 640 } }
        config = Settings:InitializeConfig()
        AssertEqual(config.window.width, 680)
        AssertEqual(config.window.height, 560)
        
        SDIT_Config = { window = { width = 400, height = 700 } }
        config = Settings:InitializeConfig()
        AssertEqual(config.window.width, 400)
        AssertEqual(config.window.height, 700)
    end)
    
    it("converts settings of former releases only once", function()
        SDIT_Config = { window = { width = 400, height = 600 }, appearance = { fontName = "skurri" } }
        local config = Settings:InitializeConfig()
        AssertEqual(config.schema, 1)
        AssertEqual(config.appearance.fontName, "Skurri")
        
        -- The player picks a former default size on purpose; a restart must keep it
        config.window.width, config.window.height = 400, 600
        config = Settings:InitializeConfig()
        AssertEqual(config.window.width, 400)
        AssertEqual(config.window.height, 600)
    end)
    
    it("retries a failed conversion and leaves a newer schema alone", function()
        SDIT_Config = { window = "broken" }
        AssertFalse(Settings:Migrate(SDIT_Config))
        AssertNil(SDIT_Config.schema)
        
        SDIT_Config = { schema = 99, window = { width = 400, height = 600 } }
        local config = Settings:InitializeConfig()
        AssertEqual(config.schema, 99)
        AssertEqual(config.window.width, 400)
    end)
    
    it("keeps keys written by older versions", function()
        SDIT_Config = { showMinimapButton = true, windowWidth = 450 }
        
        local config = Settings:InitializeConfig()
        AssertEqual(config.windowWidth, 450)
        AssertEqual(config.window.width, 680)
    end)
    
    it("initializes lazily through GetConfig", function()
        AssertNil(SDIT_Config)
        AssertEqual(Settings:GetConfig().window.width, 680)
        
        SDIT_Config = { showMinimapButton = true }
        AssertEqual(Settings:GetConfig().appearance.fontSize, 12)
    end)
    
    it("leaves data and window state to their own managers", function()
        Settings:InitializeConfig()
        AssertNil(SDIT_Data)
        AssertNil(SDIT_WindowState)
    end)
    
    it("never shares default tables between resets", function()
        Settings:ResetToDefaults().appearance.backgroundColor.r = 1
        AssertEqual(Settings:ResetToDefaults().appearance.backgroundColor.r, 0.1)
    end)
end)

TestRunner:Describe("SettingsManager access", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("reads settings with fallbacks and respects false", function()
        AssertEqual(Settings:GetSetting("window", "width", 1), 680)
        AssertEqual(Settings:GetSetting("window", "nothing", "fallback"), "fallback")
        AssertEqual(Settings:GetSetting("nothing", "key", "fallback"), "fallback")
        
        Settings:SetSetting("minimap", "show", false)
        AssertFalse(Settings:GetSetting("minimap", "show", true))
    end)
    
    it("creates categories on demand", function()
        Settings:SetSetting("custom", "value", 5)
        AssertEqual(Settings:GetSetting("custom", "value"), 5)
    end)
    
    it("saves window size, state, appearance and minimap position", function()
        Settings:SaveWindowSize(640, 480)
        Settings:SaveWindowState({ locked = true })
        Settings:SaveAppearance({ fontSize = 16 })
        Settings:SaveMinimapPosition(10, 20, true)
        
        AssertEqual(Settings:GetWindowConfig().width, 640)
        AssertEqual(Settings:GetWindowConfig().height, 480)
        AssertTrue(Settings:GetWindowConfig().locked)
        AssertEqual(Settings:GetAppearanceConfig().fontSize, 16)
        AssertEqual(Settings:GetMinimapConfig().position.x, 10)
        AssertEqual(Settings:GetMinimapConfig().position.y, 20)
        AssertTrue(Settings:GetMinimapConfig().position.minimized)
    end)
    
    it("exports, imports and resets the configuration", function()
        Settings:SetSetting("window", "width", 700)
        AssertEqual(Settings:ExportConfig().window.width, 700)
        
        AssertTrue(Settings:ImportConfig({ window = { height = 900 } }))
        AssertEqual(SDIT_Config.window.height, 900)
        AssertEqual(SDIT_Config.window.width, 680)
        
        AssertFalse(Settings:ImportConfig(nil))
        AssertFalse(Settings:ImportConfig("text"))
        AssertEqual(SDIT_Config.window.height, 900)
        
        Settings:ResetToDefaults()
        AssertEqual(SDIT_Config.window.height, 560)
    end)
    
    it("resets a single category", function()
        Settings:SetSetting("window", "width", 700)
        Settings:SetSetting("appearance", "fontSize", 20)
        
        AssertTrue(Settings:ResetCategory("window"))
        AssertEqual(Settings:GetSetting("window", "width"), 680)
        AssertEqual(Settings:GetSetting("appearance", "fontSize"), 20)
        AssertFalse(Settings:ResetCategory("unknown"))
    end)
    
    it("corrects out-of-range values when validating", function()
        local ok, issues = Settings:ValidateConfig()
        AssertTrue(ok)
        AssertEqual(#issues, 0)
        
        Settings:SaveWindowState({ width = 50, height = 5000, borderWidth = 0, opacity = 3 })
        Settings:SaveAppearance({ fontSize = "big" })
        ok, issues = Settings:ValidateConfig()
        
        AssertFalse(ok)
        AssertEqual(#issues, 5)
        AssertEqual(Settings:GetSetting("window", "width"), 680)
        AssertEqual(Settings:GetSetting("window", "height"), 560)
        AssertEqual(Settings:GetSetting("window", "borderWidth"), 2)
        AssertEqual(Settings:GetSetting("window", "opacity"), 0.9)
        AssertEqual(Settings:GetSetting("appearance", "fontSize"), 12)
    end)
end)

-- ============================================================================
-- ConfigManager facade, data and window state
-- ============================================================================

TestRunner:Describe("Config, data and window state managers", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("initializes the configuration through addon.config", function()
        addon.config:Init()
        AssertEqual(SDIT_Config.window.width, 680)
        AssertEqual(addon.config:Get("profilePerChar"), true)
        AssertEqual(addon.config:GetAll(), SDIT_Config)
    end)
    
    it("sets and resets top-level values", function()
        addon.config:Set("custom", 1)
        AssertEqual(addon.config:Get("custom"), 1)
        
        addon.config:Reset()
        AssertNil(addon.config:Get("custom"))
        AssertEqual(addon.config:Get("window").width, 680)
    end)
    
    it("stores event data and tolerates missing arguments", function()
        addon.data:Init()
        AssertEqual(#addon.data:GetAllMembers(), 0)
        
        addon.data:LoadEventData(nil, nil, nil)
        AssertEqual(addon.data:GetEventData().eventName, "")
        
        local members = { { char = "Thrall" }, { char = "Jaina" } }
        addon.data:LoadEventData("Raid", "Molten Core", members)
        local event = addon.data:GetEventData()
        AssertEqual(event.eventName, "Raid")
        AssertEqual(event.instance, "Molten Core")
        AssertEqual(#event.members, 2)
        AssertEqual(addon.data:GetMember(2).char, "Jaina")
        
        addon.data:UpdateMember(1, { note = "late" })
        AssertEqual(addon.data:GetMember(1).note, "late")
        addon.data:UpdateMember(9, { note = "ignored" })
        
        addon.data:ClearEventData()
        AssertEqual(#addon.data:GetAllMembers(), 0)
        AssertEqual(addon.data:GetEventData().eventName, "")
    end)
    
    it("repairs partially saved data", function()
        SDIT_Data = { eventName = "Old" }
        addon.data:Init()
        AssertEqual(SDIT_Data.eventName, "Old")
        AssertNotNil(SDIT_Data.members)
        AssertNotNil(SDIT_Data.selectedMembers)
    end)
    
    it("tracks expanded categories and roles", function()
        AssertFalse(addon.windowState:IsCategoryExpanded("Bank"))
        AssertTrue(addon.windowState:ToggleCategory("Bank"))
        AssertTrue(addon.windowState:IsCategoryExpanded("Bank"))
        AssertFalse(addon.windowState:ToggleCategory("Bank"))
        
        AssertFalse(addon.windowState:IsRoleExpanded("Tank"))
        AssertTrue(addon.windowState:ToggleRole("Tank"))
        AssertTrue(addon.windowState:IsRoleExpanded("Tank"))
    end)
end)

-- ============================================================================
-- Options table
-- ============================================================================

TestRunner:Describe("Config options", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("offers every option required by the spec", function()
        local found = {}
        EachOption(ConfigUI.CreateOptions(), function(key, option) found[key] = option end)
        
        AssertEqual(found.minimapButton.type, "toggle")
        AssertEqual(found.windowWidth.type, "range")
        AssertEqual(found.windowHeight.type, "range")
        AssertEqual(found.borderWidth.type, "range")
        AssertEqual(found.backgroundColor.type, "color")
        AssertEqual(found.fontName.type, "select")
        AssertEqual(found.fontSize.type, "range")
        AssertNotNil(found.windowOpacity)
        AssertNotNil(found.windowLocked)
        AssertNotNil(found.debugMode)
        AssertNotNil(found.profilePerChar)
    end)
    
    it("binds every option to existing getter and setter methods", function()
        EachOption(ConfigUI.CreateOptions(), function(key, option)
            AssertEqual(type(ConfigUI[option.get]), "function", key .. " getter")
            AssertEqual(type(ConfigUI[option.set]), "function", key .. " setter")
        end)
    end)
    
    it("returns defaults that fit the option constraints", function()
        EachOption(ConfigUI.CreateOptions(), function(key, option)
            local value = ConfigUI[option.get](ConfigUI)
            
            if option.type == "range" then
                AssertEqual(type(value), "number", key)
                AssertTrue(value >= option.min and value <= option.max, key .. " default out of range")
            elseif option.type == "toggle" then
                AssertEqual(type(value), "boolean", key)
            elseif option.type == "select" then
                local values = type(option.values) == "function" and option.values() or option.values
                AssertNotNil(values[value], key)
            end
        end)
    end)
    
    it("uses localized names and descriptions", function()
        EachOption(ConfigUI.CreateOptions(), function(key, option)
            AssertFalse(option.name:match("^[A-Z]+_[A-Z_]+$") ~= nil, key .. " name is an unresolved key")
            AssertFalse(option.desc:match("^[A-Z]+_[A-Z_]+$") ~= nil, key .. " desc is an unresolved key")
        end)
        
        local options = ConfigUI.CreateOptions()
        AssertEqual(options.args.window.args.windowWidth.name, addon.L_enUS.CONFIG_WINDOW_WIDTH)
        
        helpers.SetLocale("deDE")
        options = ConfigUI.CreateOptions()
        AssertEqual(options.args.window.args.windowWidth.name, addon.L_deDE.CONFIG_WINDOW_WIDTH)
        AssertEqual(options.args.general.name, addon.L_deDE.CONFIG_GROUP_GENERAL)
        AssertEqual(options.args.appearance.args.fontName.name, addon.L_deDE.CONFIG_FONT)
    end)
    
    it("offers selectable fonts that map to font files", function()
        local options = ConfigUI.CreateOptions()
        local fonts = options.args.appearance.args.fontName.values()
        AssertNotNil(fonts["Friz Quadrata TT"])
        for fontName in pairs(fonts) do
            AssertNotNil(addon.FontManager:ResolvePath(fontName), fontName)
        end
    end)
    
    it("lists every font registered in LibSharedMedia", function()
        helpers.InstallLibStub({ ["LibSharedMedia-3.0"] = {
            List = function() return { "Expressway", "Friz Quadrata TT" } end,
            Fetch = function() return "Fonts\\X.TTF" end,
        } })
        
        local fonts = ConfigUI.CreateOptions().args.appearance.args.fontName.values()
        AssertEqual(fonts.Expressway, "Expressway")
        AssertEqual(fonts["Friz Quadrata TT"], "Friz Quadrata TT")
        AssertNil(fonts.Skurri)
    end)
end)

-- ============================================================================
-- Getters and setters
-- ============================================================================

TestRunner:Describe("Config getters and setters", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("returns the defaults", function()
        AssertTrue(ConfigUI:GetMinimapButton())
        AssertFalse(ConfigUI:GetWindowLocked())
        AssertFalse(ConfigUI:GetDebugMode())
        AssertEqual(ConfigUI:GetWindowWidth(), 680)
        AssertEqual(ConfigUI:GetWindowHeight(), 560)
        AssertEqual(ConfigUI:GetBorderWidth(), 2)
        AssertEqual(ConfigUI:GetWindowOpacity(), 0.9)
        AssertEqual(ConfigUI:GetFontSize(), 12)
        AssertEqual(ConfigUI:GetFontName(), "Friz Quadrata TT")
        AssertTrue(ConfigUI:GetProfilePerChar())
        
        local r, g, b, a = ConfigUI:GetBackgroundColor()
        AssertEqual(r, 0.1)
        AssertEqual(g, 0.1)
        AssertEqual(b, 0.1)
        AssertEqual(a, 0.9)
    end)
    
    it("stores every setter value so that the getter returns it", function()
        ConfigUI:SetMinimapButton(nil, false)
        ConfigUI:SetWindowLocked(nil, true)
        ConfigUI:SetDebugMode(nil, true)
        ConfigUI:SetWindowWidth(nil, 800)
        ConfigUI:SetWindowHeight(nil, 900)
        ConfigUI:SetBorderWidth(nil, 5)
        ConfigUI:SetWindowOpacity(nil, 0.5)
        ConfigUI:SetFontSize(nil, 18)
        ConfigUI:SetProfilePerChar(nil, false)
        ConfigUI:SetBackgroundColor(nil, 0.2, 0.3, 0.4, 0.5)
        
        AssertFalse(ConfigUI:GetMinimapButton())
        AssertTrue(ConfigUI:GetWindowLocked())
        AssertTrue(ConfigUI:GetDebugMode())
        AssertEqual(ConfigUI:GetWindowWidth(), 800)
        AssertEqual(ConfigUI:GetWindowHeight(), 900)
        AssertEqual(ConfigUI:GetBorderWidth(), 5)
        AssertEqual(ConfigUI:GetWindowOpacity(), 0.5)
        AssertEqual(ConfigUI:GetFontSize(), 18)
        AssertFalse(ConfigUI:GetProfilePerChar())
        
        local r, g, b, a = ConfigUI:GetBackgroundColor()
        AssertEqual(r, 0.2)
        AssertEqual(g, 0.3)
        AssertEqual(b, 0.4)
        AssertEqual(a, 0.5)
    end)
    
    it("persists settings in SDIT_Config", function()
        ConfigUI:SetWindowWidth(nil, 777)
        ConfigUI:SetMinimapButton(nil, false)
        AssertEqual(SDIT_Config.window.width, 777)
        AssertFalse(SDIT_Config.minimap.show)
    end)
    
    it("stores the font together with its file path", function()
        ConfigUI:SetFontName(nil, "Skurri")
        AssertEqual(ConfigUI:GetFontName(), "Skurri")
        AssertEqual(SDIT_Config.appearance.fontPath, "Fonts\\skurri.ttf")
        
        ConfigUI:SetFontName(nil, "custom")
        AssertEqual(ConfigUI:GetFontName(), "custom")
        AssertEqual(SDIT_Config.appearance.fontPath, "Fonts\\skurri.ttf")
    end)
    
    it("migrates font keys of earlier versions to LibSharedMedia names", function()
        SDIT_Config = { appearance = { fontName = "arialnarrow" } }
        Settings:InitializeConfig()
        AssertEqual(ConfigUI:GetFontName(), "Arial Narrow")
        
        SDIT_Config = { appearance = { fontName = "Expressway" } }
        Settings:InitializeConfig()
        AssertEqual(ConfigUI:GetFontName(), "Expressway")
    end)
    
    it("re-lays out the main window when the font size changes", function()
        local window = NewWindow()
        local relayouts = 0
        function window:OnFontChanged() relayouts = relayouts + 1 end
        
        ConfigUI:SetFontSize(nil, 16)
        AssertEqual(relayouts, 1)
    end)
    
    it("keeps the close button's X at a fixed, larger size", function()
        ConfigUI:SetFontSize(nil, 20)
        local close = _G.SDIT_FontClose
        AssertEqual(close.calls[#close.calls].size, 30)
    end)
    
    it("applies the chosen font and size to the shared font objects", function()
        helpers.InstallLibStub({ ["LibSharedMedia-3.0"] = {
            List = function() return { "Expressway" } end,
            Fetch = function(_, _, name) return name == "Expressway" and "Interface\\AddOns\\Other\\Expressway.ttf" or nil end,
        } })
        
        ConfigUI:SetFontSize(nil, 14)
        ConfigUI:SetFontName(nil, "Expressway")
        
        local normal, small, large = _G.SDIT_FontNormal, _G.SDIT_FontSmall, _G.SDIT_FontLarge
        local last = normal.calls[#normal.calls]
        AssertEqual(last.path, "Interface\\AddOns\\Other\\Expressway.ttf")
        AssertEqual(last.size, 14)
        AssertEqual(small.calls[#small.calls].size, 12)
        AssertEqual(large.calls[#large.calls].size, 18)
        AssertEqual(SDIT_Config.appearance.fontPath, "Interface\\AddOns\\Other\\Expressway.ttf")
    end)
    
    it("falls back to the default font when a font file cannot be loaded", function()
        helpers.InstallLibStub({ ["LibSharedMedia-3.0"] = {
            Fetch = function() return "Broken.ttf" end,
        } })
        rejectedFonts["Broken.ttf"] = true
        
        ConfigUI:SetFontName(nil, "Broken")
        rejectedFonts["Broken.ttf"] = nil
        
        local normal = _G.SDIT_FontNormal
        AssertEqual(normal.calls[#normal.calls].path, addon.FontManager.DEFAULT_PATH)
    end)
    
    it("re-applies the saved font once its addon registers it", function()
        ConfigUI:SetFontName(nil, "Late Font")
        local normal = _G.SDIT_FontNormal
        AssertEqual(normal.calls[#normal.calls].path, addon.FontManager.DEFAULT_PATH)
        
        helpers.InstallLibStub({ ["LibSharedMedia-3.0"] = {
            Fetch = function() return "Interface\\AddOns\\Late\\Late.ttf" end,
        } })
        addon.FontManager:OnMediaRegistered("LibSharedMedia_Registered", "sound", "Late Font")
        AssertEqual(normal.calls[#normal.calls].path, addon.FontManager.DEFAULT_PATH)
        
        addon.FontManager:OnMediaRegistered("LibSharedMedia_Registered", "font", "Late Font")
        AssertEqual(normal.calls[#normal.calls].path, "Interface\\AddOns\\Late\\Late.ttf")
    end)
    
    it("keeps working without a main window", function()
        ConfigUI:SetWindowWidth(nil, 500)
        ConfigUI:SetWindowHeight(nil, 500)
        ConfigUI:SetBorderWidth(nil, 3)
        ConfigUI:SetWindowOpacity(nil, 0.8)
        ConfigUI:SetWindowLocked(nil, true)
        ConfigUI:SetBackgroundColor(nil, 1, 1, 1, 1)
    end)
end)

TestRunner:Describe("Config applied to the main window", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    -- The window size setting is the room of the invite list; sidebar and header come on top
    it("resizes the window", function()
        local window = addon.SettingsWindow:new()
        ConfigUI:SetWindowWidth(nil, 700)
        AssertEqual(window.frame:GetWidth(), 696 + 184)
        AssertEqual(window.frame:GetHeight(), 524 + 48)
        
        ConfigUI:SetWindowHeight(nil, 900)
        AssertEqual(window.frame:GetWidth(), 696 + 184)
        AssertEqual(window.frame:GetHeight(), 864 + 48)
    end)
    
    it("applies border width, opacity and background color", function()
        local window = addon.SettingsWindow:new()
        
        ConfigUI:SetBorderWidth(nil, 6)
        AssertEqual(window.frame:GetBackdrop().edgeSize, 6)
        AssertEqual(addon.Styles.Backdrops.Window.edgeSize, 16)
        
        ConfigUI:SetWindowOpacity(nil, 0.4)
        AssertEqual(window.frame:GetAlpha(), 0.4)
        
        ConfigUI:SetBackgroundColor(nil, 0.5, 0.6, 0.7, 0.8)
        AssertEqual(window.frame.backdropColor[1], 0.5)
        AssertEqual(window.frame.backdropColor[4], 0.8)
    end)
    
    it("locks and unlocks dragging", function()
        local window = addon.SettingsWindow:new()
        
        ConfigUI:SetWindowLocked(nil, true)
        AssertFalse(window.frame:IsMovable())
        ConfigUI:SetWindowLocked(nil, false)
        AssertTrue(window.frame:IsMovable())
    end)
    
    it("applies all saved settings to a new window", function()
        ConfigUI:SetWindowWidth(nil, 640)
        ConfigUI:SetWindowHeight(nil, 480)
        ConfigUI:SetWindowOpacity(nil, 0.7)
        ConfigUI:SetWindowLocked(nil, true)
        ConfigUI:SetBackgroundColor(nil, 0.1, 0.2, 0.3, 0.4)
        
        local window = addon.SettingsWindow:new()
        AssertEqual(window.frame:GetWidth(), 636 + 184)
        AssertEqual(window.frame:GetHeight(), 444 + 48)
        AssertEqual(window.frame:GetAlpha(), 0.7)
        AssertFalse(window.frame:IsMovable())
        AssertEqual(window.frame.backdropColor[3], 0.3)
    end)
end)

-- ============================================================================
-- Configuration dialog
-- ============================================================================

TestRunner:Describe("Config dialog", function(it, suite)
    suite.beforeEach = ResetEnvironment
    
    it("reports missing libraries instead of failing", function()
        local output = helpers.Joined(helpers.CapturePrint(function()
            AssertFalse(ConfigUI:OpenConfig())
        end))
        AssertTrue(output:find(addon.L_enUS.CONFIG_UNAVAILABLE, 1, true) ~= nil, output)
        AssertFalse(ConfigUI:CloseConfig())
        AssertFalse(ConfigUI:Init())
    end)
    
    it("registers the options and opens the dialog", function()
        local libs = NewAceLibraries()
        
        AssertTrue(ConfigUI:Init())
        AssertTrue(ConfigUI:OpenConfig())
        AssertEqual(#libs.registered, 1)
        AssertEqual(libs.registered[1].name, "SlowedDownInviteTool")
        AssertEqual(libs.registered[1].options.handler, ConfigUI)
        AssertEqual(libs.opened[1], "SlowedDownInviteTool")
        
        AssertTrue(ConfigUI:CloseConfig())
        AssertEqual(libs.closed[1], "SlowedDownInviteTool")
    end)
    
    it("registers in the Blizzard options tree and opens that category", function()
        local libs = NewAceLibraries(true)
        local openedCategory
        local previousSettings = _G.Settings
        _G.Settings = { OpenToCategory = function(category) openedCategory = category end }
        
        local ok, err = pcall(function()
            AssertTrue(ConfigUI:Init())
            AssertEqual(#libs.blizzard, 1)
            AssertEqual(libs.blizzard[1].name, "SlowedDownInviteTool")
            
            AssertTrue(ConfigUI:OpenConfig())
            AssertEqual(openedCategory, "SDIT_CATEGORY")
            AssertEqual(#libs.opened, 0)
            AssertEqual(#libs.blizzard, 1, "panel must only be registered once")
        end)
        _G.Settings = previousSettings
        if not ok then error(err, 0) end
    end)
    
    it("falls back to the legacy interface options frame", function()
        local libs = NewAceLibraries(true)
        local opened = {}
        local previousSettings, previousLegacy = _G.Settings, _G.InterfaceOptionsFrame_OpenToCategory
        _G.Settings = nil
        _G.InterfaceOptionsFrame_OpenToCategory = function(frame) table.insert(opened, frame) end
        
        local ok, err = pcall(function()
            AssertTrue(ConfigUI:OpenConfig())
            AssertEqual(#opened, 2)
            AssertEqual(#libs.opened, 0)
        end)
        _G.Settings, _G.InterfaceOptionsFrame_OpenToCategory = previousSettings, previousLegacy
        if not ok then error(err, 0) end
    end)
    
    it("is reachable via /sdit config", function()
        local libs = NewAceLibraries()
        
        helpers.CapturePrint(function()
            SlashCmdList["SDIT"]("config")
            SlashCmdList["SDIT"]("config")
            SlashCmdList["SDIT"]("help")
        end)
        AssertEqual(#libs.opened, 2)
    end)
    
    it("registers the options in the active language", function()
        local libs = NewAceLibraries()
        helpers.SetLocale("deDE")
        
        ConfigUI:OpenConfig()
        AssertEqual(libs.registered[1].options.args.window.name, addon.L_deDE.CONFIG_GROUP_WINDOW)
    end)
end)

_G.RunPhase9Tests = function()
    TestRunner:Run()
end

if select("#", ...) == 0 then
    _G.RunPhase9Tests()
end
