-- SlowedDownInviteTool - Phase 3 UI Tests
-- Tests for main window and window manager

local testFramework = require("tests.test_framework")
local TestRunner = testFramework.TestRunner
local Assert = testFramework.Assert
local AssertEqual = testFramework.AssertEqual
local AssertNil = testFramework.AssertNil
local AssertNotNil = testFramework.AssertNotNil
local AssertTrue = testFramework.AssertTrue
local AssertFalse = testFramework.AssertFalse

-- Mock WoW globals
_G.GetTime = function() return 0 end
_G.C_Timer = { After = function() end }
_G.UIParent = {}
_G.CreateFrame = function(type, name, parent, template)
    local frame = {
        name = name,
        type = type,
        parent = parent,
        shown = true,
        width = 100,
        height = 100,
        x = 0,
        y = 0,
    }
    function frame:SetSize(w, h)
        self.width = w
        self.height = h
    end
    function frame:SetPoint(...) end
    function frame:SetFrameStrata(s) end
    function frame:SetFrameLevel(l) end
    function frame:SetMovable(b) end
    function frame:EnableMouse(b) end
    function frame:SetBackdrop(b) end
    function frame:SetBackdropColor(r, g, b, a) end
    function frame:SetBackdropBorderColor(r, g, b, a) end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:IsShown() return self.shown end
    function frame:CreateFontString(name, layer, font)
        return {
            SetPoint = function() end,
            SetText = function(self, text) self.text = text end,
            SetTextColor = function() end,
            GetFontString = function() return self end,
        }
    end
    function frame:StartMoving() end
    function frame:StopMovingOrSizing() end
    function frame:GetLeft() return self.x end
    function frame:GetTop() return self.y end
    function frame:ClearAllPoints() end
    function frame:GetFontString() return nil end
    return frame
end

-- Mock localization
_G.L = function(key) return key end

-- Load modules with mocked WoW API
local function LoadAddonMocks()
    if not _G.addon then
        _G.addon = {
            core = {},
            log = {
                debug = function() end,
                warn = function() end,
                info = function() end,
                error = function() end,
            },
            L = function(key) return key end,
        }
    end
    
    -- Mock TableUtils if needed
    if not addon.TableUtils then
        addon.TableUtils = {
            DeepClone = function(t)
                if type(t) == "table" then
                    local clone = {}
                    for k, v in pairs(t) do
                        clone[k] = addon.TableUtils.DeepClone(v)
                    end
                    return clone
                end
                return t
            end
        }
    end
end

LoadAddonMocks()

-- Note: Full integration tests would require more complete WoW API mocking
-- These tests verify the structure and basic logic

-- ============================================================================
-- Window State Manager Tests
-- ============================================================================

TestRunner:Describe("Phase 3 - Window State Manager", function(it)
    
    it("should initialize manager", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        AssertNotNil(manager)
        AssertEqual(manager:CountStates(), 0)
    end)
    
    it("should save and load state", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        local testState = {x = 100, y = 200, width = 600, height = 400}
        manager:SaveState("TestWindow", testState)
        
        local loaded = manager:LoadState("TestWindow")
        AssertNotNil(loaded)
        AssertEqual(loaded.x, 100)
        AssertEqual(loaded.y, 200)
    end)
    
    it("should save and load position separately", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SavePosition("TestWindow", 150, 250)
        local x, y = manager:LoadPosition("TestWindow")
        
        AssertEqual(x, 150)
        AssertEqual(y, 250)
    end)
    
    it("should save and load size separately", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SaveSize("TestWindow", 800, 600)
        local w, h = manager:LoadSize("TestWindow")
        
        AssertEqual(w, 800)
        AssertEqual(h, 600)
    end)
    
    it("should track minimize state", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SaveMinimizeState("TestWindow", true)
        local minimized = manager:LoadMinimizeState("TestWindow")
        
        AssertTrue(minimized)
    end)
    
    it("should delete state", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SaveState("TestWindow", {x = 100, y = 200})
        AssertTrue(manager:HasState("TestWindow"))
        
        manager:DeleteState("TestWindow")
        AssertFalse(manager:HasState("TestWindow"))
    end)
    
    it("should validate state", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        local validState = {x = 100, y = 200, width = 600, height = 400}
        local valid, err = manager:ValidateState(validState)
        AssertTrue(valid)
        AssertNil(err)
        
        local invalidState = {x = "invalid"}
        valid, err = manager:ValidateState(invalidState)
        AssertFalse(valid)
        AssertNotNil(err)
    end)
    
    it("should count saved states", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SaveState("Window1", {x = 100})
        manager:SaveState("Window2", {x = 200})
        manager:SaveState("Window3", {x = 300})
        
        AssertEqual(manager:CountStates(), 3)
    end)
    
    it("should reset single window state", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SetDefaultPosition("TestWindow", 50, 50)
        manager:SavePosition("TestWindow", 100, 100)
        AssertTrue(manager:HasState("TestWindow"))
        
        manager:ResetWindowState("TestWindow")
        AssertTrue(manager:HasState("TestWindow"))  -- Should have default state now
    end)
end)

-- ============================================================================
-- UI Styles Tests
-- ============================================================================

TestRunner:Describe("Phase 3 - UI Styles", function(it)
    
    it("should load styles module", function()
        local Styles = require("src.ui.styles")
        AssertNotNil(Styles.Colors)
        AssertNotNil(Styles.Dimensions)
        AssertNotNil(Styles.Fonts)
    end)
    
    it("should provide color palette", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.Colors.Background)
        AssertNotNil(Styles.Colors.TextPrimary)
        AssertNotNil(Styles.Colors.Tank)
        AssertNotNil(Styles.Colors.Heal)
        AssertNotNil(Styles.Colors.DPS)
    end)
    
    it("should provide role colors", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.Colors.Tank)
        AssertNotNil(Styles.Colors.Heal)
        AssertNotNil(Styles.Colors.DPS)
        
        AssertNotNil(Styles.Colors.Tank.r)
        AssertNotNil(Styles.Colors.Tank.g)
        AssertNotNil(Styles.Colors.Tank.b)
        AssertNotNil(Styles.Colors.Tank.a)
    end)
    
    it("should provide status colors", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.Colors.Active)
        AssertNotNil(Styles.Colors.Bank)
        AssertNotNil(Styles.Colors.Late)
    end)
    
    it("should provide dimensions", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.Dimensions.WindowDefaultWidth)
        AssertNotNil(Styles.Dimensions.WindowDefaultHeight)
        AssertNotNil(Styles.Dimensions.HeaderHeight)
        AssertNotNil(Styles.Dimensions.RowHeight)
    end)
    
    it("should provide font definitions", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.Fonts.Normal)
        AssertNotNil(Styles.Fonts.Normal.face)
        AssertNotNil(Styles.Fonts.Normal.size)
        
        AssertNotNil(Styles.Fonts.Header)
        AssertNotNil(Styles.Fonts.Small)
        AssertNotNil(Styles.Fonts.Large)
    end)
    
    it("should provide backdrop definitions", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.Backdrops.Window)
        AssertNotNil(Styles.Backdrops.Window.bgFile)
        AssertNotNil(Styles.Backdrops.Window.edgeFile)
        
        AssertNotNil(Styles.Backdrops.Button)
        AssertNotNil(Styles.Backdrops.Minimal)
    end)
    
    it("should have apply style functions", function()
        local Styles = require("src.ui.styles")
        
        AssertNotNil(Styles.ApplyWindowStyle)
        AssertNotNil(Styles.ApplyHeaderStyle)
        AssertNotNil(Styles.ApplyButtonStyle)
        AssertNotNil(Styles.ApplyTextStyle)
        AssertNotNil(Styles.ApplyRoleColor)
        AssertNotNil(Styles.ApplyStatusColor)
    end)
end)

-- ============================================================================
-- Main Window Tests
-- ============================================================================

TestRunner:Describe("Phase 3 - Main Window", function(it)
    
    it("should create main window instance", function()
        local MainWindow = require("src.ui.main_window")
        local window = MainWindow:new("TestWindow")
        
        AssertNotNil(window)
        AssertEqual(window.name, "TestWindow")
        AssertEqual(window.width, 600)
        AssertEqual(window.height, 400)
    end)
    
    it("should have minimize/restore capability", function()
        local MainWindow = require("src.ui.main_window")
        local window = MainWindow:new("TestWindow")
        
        AssertFalse(window.isMinimized)
        
        -- Minimize and restore would require full WoW API
        -- Just verify the properties exist
        AssertNotNil(window.ToggleMinimize)
        AssertNotNil(window.Minimize)
        AssertNotNil(window.Restore)
    end)
    
    it("should have visibility controls", function()
        local MainWindow = require("src.ui.main_window")
        local window = MainWindow:new("TestWindow")
        
        AssertNotNil(window.Show)
        AssertNotNil(window.Hide)
        AssertNotNil(window.Toggle)
        AssertNotNil(window.IsShown)
    end)
    
    it("should have size controls", function()
        local MainWindow = require("src.ui.main_window")
        local window = MainWindow:new("TestWindow")
        
        AssertNotNil(window.SetSize)
        AssertNotNil(window.SetPosition)
        
        window:SetSize(800, 600)
        AssertEqual(window.width, 800)
        AssertEqual(window.height, 600)
    end)
    
    it("should have state persistence", function()
        local MainWindow = require("src.ui.main_window")
        local window = MainWindow:new("TestWindow")
        
        AssertNotNil(window.SaveState)
        AssertNotNil(window.SavePosition)
        AssertNotNil(window.LoadState)
    end)
    
    it("should have drag and drop setup", function()
        local MainWindow = require("src.ui.main_window")
        local window = MainWindow:new("TestWindow")
        
        AssertNotNil(window.SetupDragAndDrop)
        AssertFalse(window.isDragging)
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
