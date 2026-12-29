local framework = require("tests.test_framework")
local helpers = require("tests.ui_helpers")
local equal, truth, falsity = framework.AssertEqual, framework.AssertTrue, framework.AssertFalse
local addon = require("tests.bootstrap").addon

helpers.InstallWoWMock()
require("src.core.events")
require("src.core.settings_manager")
require("src.utils.guild_api")
require("src.utils.json")
require("src.ui.styles")
require("src.ui.dropdown")
require("src.ui.checkbox")
require("src.ui.text_input")
require("src.core.roles")
require("src.core.ui_registry")
require("src.core.character_database")
require("src.core.comm")
require("src.core.tag_database")
require("src.core.character_sync")
require("src.core.character_data")
require("src.core.version_communication")
require("src.modules.guild.manual_character_editor")
require("src.modules.guild.settings_tabs")
require("src.core.professions")
require("src.modules.guild.professions_tab")
require("src.ui.settings_window")
addon.GuildManagement.RegisterSettingsTabs()

local ID1, ID2, ID3 = "231797826022146048", "331797826022146049", "431797826022146040"
local roster, messages, inGuild, editor, window, requested, officer

local function Reset()
    if editor then editor:Hide() end
    _G.SDIT_CharacterDB = nil
    inGuild, officer, requested, messages = true, true, 0, {}
    roster = {
        { "Ada First-Realm", "Member", 2, 60, "Mage", "Zone", "", "", true, 0, "MAGE" },
        { "Bob Second-Realm", "Member", 2, 50, "Mage", "Zone", "", "", false, 0, "MAGE" },
        { "Carla Third", "Member", 2, 40, "Mage", "Zone", "", "", true, 0, "MAGE" },
        { "Dana Fourth", "Member", 2, 30, "Mage", "Zone", "", "", true, 0, "MAGE" },
    }
    _G.IsInGuild = function() return inGuild end
    _G.GetGuildInfo = function() return inGuild and "Test Guild" or nil, "Member", 2 end
    _G.GetNumGuildMembers = function() return #roster end
    _G.GetGuildRosterInfo = function(index) return unpack(roster[index]) end
    _G.UnitName = function() return "Officer Name" end
    _G.C_GuildInfo = {
        GuildRoster = function() requested = requested + 1 end,
        IsGuildOfficer = function() return officer end,
    }
    _G.C_ChatInfo = {
        RegisterAddonMessagePrefix = function() return true end,
        SendAddonMessage = function(prefix, message, channel)
            messages[#messages + 1] = { prefix = prefix, message = message, channel = channel }
            return true
        end,
    }
    addon.Comm.outbox, addon.Comm.pumping = {}, false
    addon.CharacterDatabase:ImportMappings({
        [ID1] = { discordName = "Micha", characters = { "Ada First" } },
    })
    addon.CharacterDatabase:AddUnconfirmed(ID2, "Anna", "Carla Third")
    window = addon.SettingsWindow:new()
    window.frame:Show()
    window:SelectTab("characters")
    window.tabs.characters.controller.manualAddButton.scripts.OnClick()
    editor = window.tabs.characters.controller.manualEditor
end

local function SelectCharacter(name)
    truth(editor.characterDropdown:SetSelectedByName(name))
end

framework.TestRunner:Describe("Manual character editor", function(it, suite)
    suite.beforeEach = Reset

    it("opens from the assignment tab and offers only unassigned guild members including offline characters", function()
        truth(editor.frame:IsShown())
        equal(window.tabs.characters.controller.manualAddButton.points[1][1], "BOTTOMLEFT")
        equal(window.tabs.characters.controller.applyButton.points[1][1], "BOTTOMRIGHT")
        equal(requested, 1)
        local options = editor.characterDropdown:GetOptions()
        equal(#options, 2)
        equal(options[1].name, "Bob Second")
        equal(options[2].name, "Dana Fourth")
        editor.characterDropdown:Open()
        equal(editor.characterDropdown.menuItems[1].text, "None")
    end)

    it("saves a typed assignment as unconfirmed, broadcasts it and resets the form", function()
        SelectCharacter("Bob Second")
        editor.nameInput:SetText("New Discord")
        editor.idInput:SetText(ID3)
        truth(editor:Apply())
        truth(addon.CharacterDatabase:HasAssignment(ID3, "Bob Second"))
        local rows = addon.CharacterDatabase:GetRows()
        equal(rows[3].status, "unconfirmed")
        equal(rows[3].discordName, "New Discord")
        equal(#messages, 1)
        equal(messages[1].channel, "GUILD")
        truth(messages[1].message:match("^DBA:") ~= nil)
        equal(editor.characterDropdown:GetSelected(), nil)
        equal(editor.nameInput:GetText(), "")
        equal(editor.idInput:GetText(), "")
        equal(editor.status.text, addon.L("MANUAL_ADD_SUCCESS"))
        equal(#editor.characterDropdown:GetOptions(), 1)
    end)

    it("selects known names by ID, locks the ID and restores typed values when None is chosen", function()
        editor.nameInput:SetText("Draft")
        editor.idInput:SetText(ID3)
        editor.searchButton.scripts.OnClick()
        truth(editor.discordDropdown:IsShown())
        falsity(editor.nameBackground:IsShown())
        equal(editor.discordDropdown.menuItems[1].text, "None")
        editor.discordDropdown.menuItems[2].frame.scripts.OnClick()
        equal(editor.idInput:GetText(), ID2)
        falsity(editor.idInput.keyboardEnabled)
        falsity(editor.idInput.mouseEnabled)
        editor.discordDropdown:Open()
        editor.discordDropdown.menuItems[1].frame.scripts.OnClick()
        falsity(editor.discordDropdown:IsShown())
        truth(editor.nameBackground:IsShown())
        truth(editor.idInput.keyboardEnabled)
        truth(editor.idInput.mouseEnabled)
        equal(editor.nameInput:GetText(), "Draft")
        equal(editor.idInput:GetText(), ID3)
    end)

    it("adds a character to an existing Discord ID without renaming it", function()
        SelectCharacter("Bob Second")
        editor.searchButton.scripts.OnClick()
        editor.discordDropdown.menuItems[3].frame.scripts.OnClick()
        equal(editor.idInput:GetText(), ID1)
        truth(editor:Apply())
        truth(addon.CharacterDatabase:HasAssignment(ID1, "Bob Second"))
        equal(addon.CharacterDatabase:GetRows()[3].status, "unconfirmed")
        equal(editor.nameInput:GetText(), "")
        truth(editor.idInput.keyboardEnabled)
    end)

    it("distinguishes known Discord accounts with the same name", function()
        addon.CharacterDatabase:AddUnconfirmed(ID3, "Anna", "Not In Roster")
        editor.searchButton.scripts.OnClick()
        local options = editor.discordDropdown:GetOptions()
        equal(options[1].name, "Anna")
        equal(options[2].name, "Anna")
        truth(options[1].displayName:find(ID2, 1, true) ~= nil)
        truth(options[2].displayName:find(ID3, 1, true) ~= nil)
        editor.discordDropdown.menuItems[3].frame.scripts.OnClick()
        equal(editor.idInput:GetText(), ID3)
    end)

    it("rejects invalid input, conflicting IDs and characters assigned after selection", function()
        SelectCharacter("Bob Second")
        editor.nameInput:SetText("Other")
        editor.idInput:SetText("invalid")
        falsity(editor:Apply())
        equal(editor.status.text, addon.L("MANUAL_INVALID_ID"))
        editor.idInput:SetText(ID1)
        falsity(editor:Apply())
        equal(editor.status.text, addon.L("MANUAL_ID_MISMATCH"))
        addon.CharacterDatabase:AddUnconfirmed(ID3, "Other", "bob second")
        falsity(editor:Apply())
        equal(editor.status.text, addon.L("MANUAL_INVALID_CHARACTER"))
        equal(#addon.CharacterDatabase:GetRows(), 3)
    end)

    it("refuses to add once the officer rank is lost", function()
        SelectCharacter("Bob Second")
        editor.nameInput:SetText("New Discord")
        editor.idInput:SetText(ID3)
        officer = false
        falsity(editor:Apply())
        equal(editor.status.text, addon.L("GUILD_FORBIDDEN"))
        falsity(addon.CharacterDatabase:HasAssignment(ID3, "Bob Second"))
        equal(#messages, 0)
    end)

    it("refreshes the available characters after an asynchronous roster update", function()
        roster[#roster + 1] = {
            "Eve Fifth", "Member", 2, 20, "Mage", "Zone", "", "", false, 0, "MAGE",
        }
        addon.events:FireEvent("GUILD_ROSTER_CHANGED")
        equal(#editor.characterDropdown:GetOptions(), 3)
        SelectCharacter("Eve Fifth")
        inGuild = false
        falsity(editor:Apply())
        equal(editor.status.text, addon.L("MANUAL_NOT_IN_GUILD"))
    end)

    it("keeps all dropdown entries reachable in a large guild", function()
        for i = 1, 25 do
            roster[#roster + 1] = {
                "Member " .. i, "Member", 2, 30, "Mage", "Zone", "", "", false, 0, "MAGE",
            }
        end
        editor.characterDropdown:Open()
        local dropdown = editor.characterDropdown
        equal(dropdown.menuFrame.height, 8 * dropdown:GetItemHeight())
        truth(dropdown.menuContent.height > dropdown.menuScroll.height)
        dropdown.menuScroll.scripts.OnMouseWheel(dropdown.menuScroll, -1)
        truth(dropdown.menuScroll:GetVerticalScroll() > 0)
        dropdown.menuItems[#dropdown.menuItems].frame.scripts.OnClick()
        truth(dropdown.selectedValue ~= nil)
    end)
end)

framework.TestRunner:Run()
