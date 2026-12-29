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

local uiHelpers = require("tests.ui_helpers")
local addon = require("tests.bootstrap").addon

uiHelpers.InstallWoWMock()
-- Character assignments belong to a guild, so the player is a plain member of one
_G.IsInGuild = function() return true end
_G.GetGuildInfo = function() return "Test Guild", "Member", 2 end
require("src.core.events")
require("src.core.roles")
require("src.core.ui_registry")
require("src.utils.guild_api")
require("src.utils.table_utils")
require("src.ui.styles")
require("src.ui.window_manager")
require("src.modules.invite.main_window")
require("src.ui.checkbox")
require("src.ui.text_input")
require("src.utils.json")
require("src.core.character_database")
require("src.core.comm")
require("src.core.tag_database")
require("src.core.modules")
require("src.core.character_sync")
require("src.core.character_data")
require("src.ui.settings_window")
require("src.modules.guild.mapping_import")
require("src.modules.guild.settings_tabs")
require("src.core.professions")
require("src.modules.guild.professions_tab")
require("src.modules.guild.character_tags_tab")
addon.GuildManagement.RegisterSettingsTabs()

-- Runs fn while the player counts as guild master, so guild management is permitted.
local function AsGuildMaster(fn)
    local previousIsInGuild, previousIsLeader = _G.IsInGuild, _G.UnitIsGuildLeader
    _G.IsInGuild = function() return true end
    _G.UnitIsGuildLeader = function() return true end
    local ok, err = pcall(fn)
    _G.IsInGuild, _G.UnitIsGuildLeader = previousIsInGuild, previousIsLeader
    if not ok then
        error(err, 0)
    end
end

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
        local x, y = manager:LoadPosition("TestWindow")
        AssertEqual(x, 50)
        AssertEqual(y, 50)
    end)
    
    it("should reset all states to defaults", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SetDefaultPosition("A", 1, 2)
        manager:SavePosition("A", 10, 20)
        manager:SavePosition("B", 30, 40)
        
        manager:ResetAllStates()
        
        local x, y = manager:LoadPosition("A")
        AssertEqual(x, 1)
        AssertEqual(y, 2)
        AssertFalse(manager:HasState("B"))
    end)
    
    it("should return a deep copy of all states", function()
        local WindowStateManager = require("src.ui.window_manager")
        local manager = WindowStateManager:new()
        
        manager:SaveState("A", {x = 1})
        local copy = manager:GetAllStates()
        copy.A.x = 99
        
        AssertEqual(manager:LoadState("A").x, 1)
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
    
    it("should create the invite list", function()
        local MainWindow = require("src.modules.invite.main_window")
        local view = MainWindow:new("TestWindow")
        
        AssertNotNil(view)
        AssertEqual(view.name, "TestWindow")
        AssertEqual(view.width, 676)
        AssertEqual(view.height, 524)
    end)
    
    it("should create its frames inside the given parent", function()
        local MainWindow = require("src.modules.invite.main_window")
        local parent = CreateFrame("Frame")
        local view = MainWindow:new("TestWindowFrames")
        view:Initialize(parent)
        
        AssertEqual(view.frame.parent, parent)
        AssertNotNil(view.contentFrame)
        AssertNotNil(view.footerFrame)
        AssertTrue(view:IsShown())
        view:Hide()
        AssertFalse(view:IsShown())
    end)
    
    it("should resize frames", function()
        local MainWindow = require("src.modules.invite.main_window")
        local view = MainWindow:new("TestWindowResize")
        view:Initialize()
        
        view:SetSize(800, 500)
        AssertEqual(view.frame.width, 800)
        AssertEqual(view.frame.height, 500)
        AssertEqual(view.footerFrame.width, 800)
        AssertEqual(view.contentFrame.height, 500 - 40)
    end)
    
    it("should create flat footer buttons wired to handlers", function()
        local MainWindow = require("src.modules.invite.main_window")
        local view = MainWindow:new("TestWindowButtons")
        view:Initialize()
        
        AssertEqual(view.importButton.label.text, addon.L("BUTTON_IMPORT"))
        AssertEqual(view.inviteButton.label.text, addon.L("BUTTON_INVITE"))
        AssertEqual(view.guildMeetingButton.label.text, addon.L("BUTTON_GUILD_MEETING"))
        
        local importClicks, inviteClicks = 0, 0
        view.OnImportClick = function() importClicks = importClicks + 1 end
        view.OnInviteClick = function() inviteClicks = inviteClicks + 1 end
        view.importButton.scripts.OnClick()
        view.inviteButton.scripts.OnClick()
        AssertEqual(importClicks, 1)
        AssertEqual(inviteClicks, 1)
    end)

    it("populates guild meeting rows from the complete guild roster", function()
        local MainWindow = require("src.modules.invite.main_window")
        local members = {
            { name = "Online", class = "Mage", isOnline = true },
            { name = "Offline", class = "Warrior", isOnline = false },
        }
        local added = {}
        local window = MainWindow:new("TestGuildMeeting")
        window.memberSelection = {
            guildAPI = {
                GetGuildMembers = function() return members end,
            },
            ClearAllSelections = function() end,
        }
        window.tableContainer = {
            ClearMembers = function() added = {} end,
            AddMember = function(_, member) added[#added + 1] = member end,
            RefreshLayout = function() end,
            RefreshMemberStatuses = function() end,
        }
        window.UpdateInviteButton = function() end

        local populated
        AsGuildMaster(function()
            populated = window:OnGuildMeetingClick()
        end)
        AssertTrue(populated)
        AssertEqual(#added, 2)
        AssertEqual(added[1].char, "Online")
        AssertFalse(added[2].isOnline)
        AssertFalse(window:OnGuildMeetingClick(), "only the guild master may load the guild")
    end)

    it("keeps guild roster offline characters visible but unselected", function()
        local CharacterRow = require("src.modules.invite.character_row")

        AssertFalse(CharacterRow:new(nil, { char = "Offline", isOnline = false }):IsChecked())
        AssertTrue(CharacterRow:new(nil, { char = "Online" }):IsChecked())
    end)

    it("discovers addon versions through guild requests and guild replies", function()
        local sentMessages = {}
        local previousVersion = addon.VERSION
        local previousIsInGuild = _G.IsInGuild
        local previousChatInfo = _G.C_ChatInfo
        local previousRegisteredPrefix = _G.registeredAddonPrefix
        addon.VERSION = "1.0.4"
        _G.IsInGuild = function() return true end
        _G.C_ChatInfo = {
            RegisterAddonMessagePrefix = function(prefix)
                _G.registeredAddonPrefix = prefix
                return true
            end,
            SendAddonMessage = function(prefix, message, channel, target)
                sentMessages[#sentMessages + 1] = {
                    prefix = prefix, message = message, channel = channel, target = target,
                }
                return true
            end,
        }

        local communication = require("src.core.version_communication")
        communication.versions = {}
        AssertTrue(communication:RequestVersions())
        AssertEqual(_G.registeredAddonPrefix, "SDIT")
        AssertEqual(sentMessages[1].channel, "GUILD")
        AssertEqual(sentMessages[1].message, "VERSION_REQUEST")

        AssertTrue(communication:HandleMessage("SDIT", "VERSION_REQUEST", "GUILD", "Baturios Flitzeflink"))
        AssertEqual(sentMessages[2].message, "VERSION:1.0.4")
        AssertEqual(sentMessages[2].channel, "GUILD")

        -- The own answer is received like everybody else's: the player is listed once with the full name
        AssertTrue(communication:HandleMessage("SDIT", "VERSION:1.0.4", "GUILD", "Baturios Flitzeflink-Realm"))
        AssertTrue(communication:HandleMessage("SDIT", "VERSION:0.2.0", "GUILD", "Other Member"))
        local versions = communication:GetVersions()
        AssertEqual(#versions, 2)
        AssertEqual(versions[1].name, "Baturios Flitzeflink")
        AssertEqual(versions[1].version, "1.0.4")
        AssertFalse(communication:HandleMessage("SDIT", "VERSION:0.2.0", "WHISPER", "Other"))
        AssertFalse(communication:HandleMessage("SDIT", "VERSION:invalid!", "GUILD", "Other"))

        addon.VERSION = previousVersion
        _G.IsInGuild = previousIsInGuild
        _G.C_ChatInfo = previousChatInfo
        _G.registeredAddonPrefix = previousRegisteredPrefix
    end)

    it("opens settings and renders responding guild member versions as a table", function()
        local SettingsWindow = require("src.ui.settings_window")
        local communication = require("src.core.version_communication")
        local previousIsInGuild = _G.IsInGuild
        _G.IsInGuild = function() return true end
        local window
        AsGuildMaster(function()
            window = SettingsWindow:new()
            -- The previous test requested just now, which would keep its list
            communication.requestedAt = nil
            window:Show()
        end)
        AssertTrue(window.frame:IsShown())
        AssertEqual(window.tabs.versions.button.label.text, addon.L("SETTINGS_TAB_VERSIONS"))

        communication:HandleMessage("SDIT", "VERSION:0.2.0", "GUILD", "Member Name-Realm")
        communication:HandleMessage("SDIT", "VERSION:1.0.4", "GUILD", "Another Name")
        AssertEqual(window.versionRows[1].name.text, "Another Name")
        AssertEqual(window.versionRows[1].version.text, "1.0.4")
        AssertEqual(window.versionRows[2].name.text, "Member Name")
        AssertEqual(window.versionRows[2].version.text, "0.2.0")
        window:Hide()
        _G.IsInGuild = previousIsInGuild
    end)

    it("moves the settings window by its header", function()
        local SettingsWindow = require("src.ui.settings_window")
        local window = SettingsWindow:new()
        AssertTrue(window.frame.movable)

        window.header.scripts.OnMouseDown(window.header, "LeftButton")
        AssertTrue(window.frame.moving)
        window.header.scripts.OnMouseUp(window.header, "LeftButton")
        AssertFalse(window.frame.moving)

        window.header.scripts.OnMouseDown(window.header, "RightButton")
        AssertFalse(window.frame.moving)
    end)

    it("remembers the settings window position", function()
        local SettingsWindow = require("src.ui.settings_window")
        local manager = addon.windowStateManager
        manager.states = {}
        local window = SettingsWindow:new()
        window.frame.left, window.frame.top = 300, 900

        window.header.scripts.OnMouseUp(window.header, "LeftButton")
        local x, y = manager:LoadPosition("SlowedDownInviteTool_MainWindow")
        AssertEqual(x, 300)
        AssertEqual(y, 180)

        local reopened = SettingsWindow:new()
        local point = reopened.frame.points[#reopened.frame.points]
        AssertEqual(point[1], "TOPLEFT")
        AssertEqual(point[4], 300)
        AssertEqual(point[5], -180)
        manager.states = {}
    end)

    it("switches between the settings tabs", function()
        local SettingsWindow = require("src.ui.settings_window")
        local window
        AsGuildMaster(function()
            window = SettingsWindow:new()
            window:Show()
        end)

        local versions, import, characters =
            window.tabs.versions.button, window.tabs.import.button, window.tabs.characters.button
        AssertEqual(characters.label.text, addon.L("SETTINGS_TAB_MANAGE_CHARS"))
        AssertEqual(import.label.text, addon.L("SETTINGS_TAB_MAPPING_IMPORT"))
        AssertTrue(window.tabs.versions.panel:IsShown())

        import.scripts.OnClick()
        AssertFalse(window.tabs.versions.panel:IsShown())
        AssertTrue(window.tabs.import.panel:IsShown())
        AssertTrue(import:IsHighlighted())
        AssertFalse(versions:IsHighlighted())

        characters.scripts.OnClick()
        AssertTrue(window.tabs.characters.panel:IsShown())
        AssertFalse(window.tabs.import.panel:IsShown())
    end)

    it("imports character assignments from the settings tab", function()
        local SettingsWindow = require("src.ui.settings_window")
        local previousDatabase = _G.SDIT_CharacterDB
        _G.SDIT_CharacterDB = nil
        local window
        AsGuildMaster(function()
            window = SettingsWindow:new()
            window:Show()
        end)
        window.tabs.import.button.scripts.OnClick()
        local tab = window.tabs.import.controller

        tab.importInput:SetText("{broken")
        tab.importButton.scripts.OnClick()
        AssertTrue(tab.importStatus.text:find("JSON", 1, true) ~= nil)
        AssertEqual(#addon.CharacterDatabase:GetRows(), 0)

        tab.importInput:SetText('{"231797826022146048":{"discordName":"Baturios | Micha","characters":["Baturios Flitzeflink"]}}')
        tab.importButton.scripts.OnClick()
        AssertEqual(tab.importStatus.text, addon.L("GUILD_FORBIDDEN"))
        AssertEqual(#addon.CharacterDatabase:GetRows(), 0)

        AsGuildMaster(function()
            tab.importButton.scripts.OnClick()
        end)

        local rows = addon.CharacterDatabase:GetRows()
        AssertEqual(#rows, 1)
        AssertEqual(rows[1].char, "Baturios Flitzeflink")
        AssertEqual(rows[1].status, "confirmed")
        AssertEqual(tab.importInput:GetText(), "")
        AssertEqual(tab.importStatus.text, string.format(addon.L("MAPPING_IMPORT_RESULT"), 1, 0, 0))

        tab.importInput:SetText('{"event":{"name":"Raid"},"members":[]}')
        AsGuildMaster(function()
            tab.importButton.scripts.OnClick()
        end)
        AssertEqual(tab.importStatus.text, addon.L("MAPPING_IMPORT_INVALID_FORMAT"))
        _G.SDIT_CharacterDB = previousDatabase
    end)

    it("lists the assignments and applies status changes", function()
        local SettingsWindow = require("src.ui.settings_window")
        local previousDatabase = _G.SDIT_CharacterDB
        _G.SDIT_CharacterDB = nil
        local database = addon.CharacterDatabase
        database:AddUnconfirmed("231797826022146048", "Micha", "Baturios")
        database:AddUnconfirmed("331797826022146049", "Anna", "Annchen")
        local window
        AsGuildMaster(function()
            window = SettingsWindow:new()
            window:Show()
        end)
        window.tabs.characters.button.scripts.OnClick()
        local tab = window.tabs.characters.controller

        AssertEqual(tab.characterRows[1].discord.text, "Anna")
        AssertEqual(tab.characterRows[1].character.text, "Annchen")
        AssertEqual(tab.characterRows[2].discord.text, "Micha")
        AssertFalse(tab.characterRows[1].checkbox:IsChecked())

        tab.applyButton.scripts.OnClick()
        AssertEqual(tab.characterStatus.text, addon.L("MANAGE_CHARS_NO_CHANGES"))

        tab.characterRows[2].checkbox.frame.scripts.OnClick()
        AssertTrue(tab.characterRows[2].checkbox:IsChecked())
        AssertEqual(database:GetRows()[2].status, "unconfirmed")

        AsGuildMaster(function()
            tab.applyButton.scripts.OnClick()
        end)
        AssertEqual(database:GetRows()[2].status, "confirmed")
        AssertEqual(database:GetRows()[1].status, "unconfirmed")
        AssertEqual(tab.characterStatus.text, string.format(addon.L("MANAGE_CHARS_APPLIED"), 1))
        _G.SDIT_CharacterDB = previousDatabase
    end)
    
    it("should highlight the invite button only while members are selected", function()
        local MainWindow = require("src.modules.invite.main_window")
        local window = MainWindow:new("TestWindowInvite")
        window:Initialize()

        window:UpdateInviteButton()
        AssertFalse(window.inviteButton:IsHighlighted())

        local selected = false
        window.tableContainer = { HasCheckedMembers = function() return selected end }
        window:UpdateInviteButton()
        AssertFalse(window.inviteButton:IsHighlighted())

        selected = true
        window:UpdateInviteButton()
        AssertTrue(window.inviteButton:IsHighlighted())
    end)

    it("should minimize and restore the window and remember it", function()
        local SettingsWindow = require("src.ui.settings_window")
        addon.windowStateManager.states = {}
        local window = SettingsWindow:new()
        local height = window.frame.height

        window.minimizeButton.scripts.OnClick()
        AssertTrue(window.isMinimized)
        AssertEqual(window.frame.height, 32 + 4)
        AssertFalse(window.content:IsShown())
        AssertFalse(window.sidebar:IsShown())

        local reopened = SettingsWindow:new()
        AssertTrue(reopened.isMinimized)
        reopened.minimizeButton.scripts.OnClick()
        AssertFalse(reopened.isMinimized)
        AssertEqual(reopened.frame.height, height)
        AssertTrue(reopened.content:IsShown())
        addon.windowStateManager.states = {}
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
