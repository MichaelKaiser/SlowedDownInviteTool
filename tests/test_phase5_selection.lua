-- SlowedDownInviteTool - Phase 5 Tests
-- Guild API, Dropdown, and Member Selection Manager tests

local helpers = require("tests.phase56_helpers")
local framework = require("tests.test_framework")

local addon = helpers.addon
local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual
local AssertNil = framework.AssertNil
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

local function SetupGuild()
    helpers.setGuildRoster({
        { name = "Alice", level = 60, class = "Warrior", classFile = "WARRIOR", zone = "Orgrimmar", online = true },
        { name = "Bob", level = 55, class = "Mage", classFile = "MAGE", zone = "Stormwind", online = true },
        { name = "Carol", level = 60, class = "Priest", classFile = "PRIEST", zone = "Ironforge", online = false },
        { name = "Dave", level = 42, class = "Rogue", classFile = "ROGUE", zone = "Barrens", online = true },
    })
end

local function OptionNames(options)
    local names = {}
    for _, option in ipairs(options) do
        table.insert(names, option.name)
    end
    return table.concat(names, ",")
end

-- ============================================================================
-- Guild Member API Tests
-- ============================================================================

TestRunner:Describe("GuildMemberAPI", function(it, suite)
    suite.beforeEach = function()
        helpers.reset()
        SetupGuild()
    end

    it("creates an instance with empty caches", function()
        local api = addon.GuildMemberAPI:new()

        AssertNotNil(api.memberCache, "Member cache should exist")
        AssertNotNil(api.onlineStatus, "Online status should exist")
        AssertEqual(#api.memberCache, 0)
    end)

    it("returns the player character info", function()
        local api = addon.GuildMemberAPI:new()

        AssertEqual(api:GetPlayerName(), "TestPlayer")
        AssertEqual(api:GetPlayerClass(), "WARRIOR")
        AssertEqual(api:GetPlayerZone(), "Stormwind")
        AssertEqual(api:GetPlayerLevel(), 60)
    end)

    it("recognizes guild masters and officers through the client APIs", function()
        local api = addon.GuildMemberAPI:new()
        local previousLeader = _G.UnitIsGuildLeader
        local previousOfficer = _G.UnitIsGuildOfficer

        _G.UnitIsGuildLeader = function() return true end
        _G.UnitIsGuildOfficer = function() return false end
        AssertTrue(api:IsPlayerGuildMaster())
        AssertTrue(api:IsPlayerGuildOfficer())

        _G.UnitIsGuildLeader = function() return false end
        _G.UnitIsGuildOfficer = function() return true end
        AssertFalse(api:IsPlayerGuildMaster())
        AssertTrue(api:IsPlayerGuildOfficer())

        _G.UnitIsGuildLeader = previousLeader
        _G.UnitIsGuildOfficer = previousOfficer
    end)

    it("reads the roster and strips realm names", function()
        local api = addon.GuildMemberAPI:new()
        local members = api:GetGuildMembers()

        AssertEqual(#members, 4)
        AssertEqual(members[1].name, "Alice")
        AssertEqual(members[1].level, 60)
        AssertEqual(members[1].classFileName, "WARRIOR")
        AssertEqual(members[1].isOnline, true)
        AssertEqual(members[3].isOnline, false)
    end)

    it("returns an empty list when not in a guild", function()
        local api = addon.GuildMemberAPI:new()
        local original = _G.IsInGuild
        _G.IsInGuild = function() return false end

        local members = api:GetGuildMembers()
        _G.IsInGuild = original

        AssertEqual(#members, 0)
    end)

    it("serves cached members until forced to refresh", function()
        local api = addon.GuildMemberAPI:new()
        AssertEqual(#api:GetGuildMembers(), 4)

        helpers.setGuildRoster({ { name = "Eve", online = true } })

        AssertEqual(#api:GetGuildMembers(), 4, "Cache should still be valid")
        AssertEqual(#api:GetGuildMembers(true), 1, "Forced refresh should re-read the roster")
    end)

    it("refreshes the cache after it expired", function()
        local api = addon.GuildMemberAPI:new()
        api:GetGuildMembers()

        helpers.setGuildRoster({ { name = "Eve", online = true } })
        helpers.now = helpers.now + api.cacheExpiry + 1

        AssertEqual(#api:GetGuildMembers(), 1)
    end)

    it("clears the cache", function()
        local api = addon.GuildMemberAPI:new()
        api:GetGuildMembers()
        api:UpdateOnlineStatus(true)

        api:ClearCache()

        AssertEqual(#api.memberCache, 0)
        AssertNil(next(api.onlineStatus))
    end)

    it("lists only online members sorted by name", function()
        local api = addon.GuildMemberAPI:new()
        local online = api:GetOnlineMembers()

        AssertEqual(OptionNames(online), "Alice,Bob,Dave")
        AssertEqual(online[1].level, 60)
        AssertEqual(online[1].className, "Warrior")
        AssertEqual(online[1].class, "WARRIOR")
        AssertEqual(online[1].zone, "Orgrimmar")
    end)

    it("requests a fresh roster from the server when updating", function()
        local api = addon.GuildMemberAPI:new()
        api:UpdateOnlineStatus(true)

        AssertEqual(helpers.rosterRequests, 1)
    end)

    it("throttles status updates", function()
        local api = addon.GuildMemberAPI:new()
        AssertTrue(api:UpdateOnlineStatus())
        AssertFalse(api:UpdateOnlineStatus(), "Second update within the interval should be skipped")

        helpers.now = helpers.now + api.statusUpdateInterval + 1
        AssertTrue(api:UpdateOnlineStatus())
    end)

    it("reports online status, zone and level per character", function()
        local api = addon.GuildMemberAPI:new()

        AssertTrue(api:IsOnline("Alice"))
        AssertFalse(api:IsOnline("Carol"))
        AssertFalse(api:IsOnline("Nobody"))
        AssertFalse(api:IsOnline(nil))
        AssertEqual(api:GetCharacterZone("Bob"), "Stormwind")
        AssertEqual(api:GetCharacterLevel("Dave"), 42)
        AssertEqual(api:GetCharacterLevel("Nobody"), 0)
    end)

    it("filters online members by class, highest level first", function()
        helpers.setGuildRoster({
            { name = "Low", level = 20, classFile = "MAGE", online = true },
            { name = "High", level = 60, classFile = "MAGE", online = true },
            { name = "Off", level = 60, classFile = "MAGE", online = false },
            { name = "Other", level = 60, classFile = "ROGUE", online = true },
        })
        local api = addon.GuildMemberAPI:new()

        AssertEqual(OptionNames(api:GetOnlineMembersByClass("MAGE")), "High,Low")
    end)

    it("finds members by name", function()
        local api = addon.GuildMemberAPI:new()

        AssertEqual(api:FindMemberByName("Bob").level, 55)
        AssertNil(api:FindMemberByName("Nobody"))
        AssertTrue(api:IsMemberInGuild("Carol"))
        AssertFalse(api:IsMemberInGuild(nil))
        AssertEqual(api:GetMemberCount(), 4)
    end)
end)

-- ============================================================================
-- Dropdown Component Tests
-- ============================================================================

TestRunner:Describe("Dropdown", function(it, suite)
    suite.beforeEach = function()
        helpers.reset()
    end

    local function NewDropdown(options)
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), options or {})
        dropdown:CreateFrame()
        return dropdown
    end

    it("stores its options", function()
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {
            { name = "Option1", displayName = "Display 1" },
            { name = "Option2", displayName = "Display 2" },
        })

        AssertEqual(#dropdown.options, 2)
    end)

    it("creates its frames", function()
        local dropdown = NewDropdown()

        AssertNotNil(dropdown.frame)
        AssertNotNil(dropdown.buttonFrame)
        AssertNotNil(dropdown.buttonText)
    end)

    it("sets the selected option and updates the button text", function()
        local dropdown = NewDropdown({ { name = "Option1", displayName = "Display 1" } })

        dropdown:SetSelected(1, "Display 1")

        AssertEqual(dropdown.selectedIndex, 1)
        AssertEqual(dropdown.buttonText:GetText(), "Display 1")
    end)

    it("returns the selected index and option", function()
        local dropdown = NewDropdown({ { name = "Option1", displayName = "Display 1" } })
        dropdown:SetSelected(1, "Display 1")

        local selectedIndex, selectedValue = dropdown:GetSelected()

        AssertEqual(selectedIndex, 1)
        AssertEqual(selectedValue.name, "Option1")
    end)

    it("toggles open and closed", function()
        local dropdown = NewDropdown()

        AssertFalse(dropdown.isOpen)
        dropdown:Toggle()
        AssertTrue(dropdown.isOpen)
        dropdown:Toggle()
        AssertFalse(dropdown.isOpen)
    end)

    it("replaces its options and resets the selection", function()
        local dropdown = NewDropdown({ { name = "Old", displayName = "Old" } })
        dropdown:SetSelected(1, "Old")

        dropdown:SetOptions({
            { name = "New1", displayName = "New Display 1" },
            { name = "New2", displayName = "New Display 2" },
        })

        AssertEqual(#dropdown:GetOptions(), 2)
        AssertNil(dropdown:GetSelected())
        AssertEqual(dropdown.buttonText:GetText(), "")
    end)

    it("offers an empty choice at the top of the menu", function()
        local dropdown = NewDropdown({ { name = "Char1", displayName = "Char1 (60 Warrior)" } })
        dropdown:CreateMenu()

        AssertEqual(#dropdown.menuItems, 2)
        AssertNil(dropdown.menuItems[1].value, "First entry is the empty choice")
        AssertEqual(dropdown.menuItems[2].value, 1)
        AssertEqual(dropdown.menuItems[2].text, "Char1 (60 Warrior)")
    end)

    it("refreshes through onBeforeOpen and reuses the menu frames", function()
        local dropdown = NewDropdown()
        dropdown.onBeforeOpen = function()
            dropdown:SetOptions({ { name = "Fresh", displayName = "Fresh" } })
        end

        dropdown:Open()
        local menuFrame = dropdown.menuFrame
        local firstItemFrame = dropdown.menuItems[1].frame
        AssertEqual(#dropdown.menuItems, 2)
        AssertEqual(dropdown.menuItems[2].text, "Fresh")

        dropdown:Close()
        dropdown:Open()
        AssertTrue(dropdown.menuFrame == menuFrame)
        AssertTrue(dropdown.menuItems[1].frame == firstItemFrame)
        AssertEqual(#dropdown.menuItems, 2)
    end)

    it("clears the selection when the empty choice is clicked", function()
        local dropdown = NewDropdown({ { name = "Char1", displayName = "Char1" } })
        dropdown:CreateMenu()
        dropdown:SetSelected(1, "Char1")

        dropdown.menuItems[1].frame.scripts.OnClick()

        AssertNil(dropdown:GetSelected())
        AssertEqual(dropdown.buttonText:GetText(), "(None)")
    end)

    it("selects an option by character name", function()
        local dropdown = NewDropdown({
            { name = "Char1", displayName = "Char1 (60 Warrior)" },
            { name = "Char2", displayName = "Char2 (55 Mage)" },
        })

        AssertTrue(dropdown:SetSelectedByName("Char2"))
        AssertEqual(dropdown:GetSelected(), 2)
        AssertFalse(dropdown:SetSelectedByName("Missing"))
    end)
end)

-- ============================================================================
-- Member Selection Manager Tests
-- ============================================================================

TestRunner:Describe("MemberSelectionManager", function(it, suite)
    suite.beforeEach = function()
        helpers.reset()
        SetupGuild()
    end

    it("creates an instance with its dependencies", function()
        local manager = addon.MemberSelectionManager:new()

        AssertNotNil(manager.guildAPI)
        AssertNotNil(manager.groupAPI)
        AssertNotNil(manager.memberSelections)
    end)

    it("stores a member selection", function()
        local manager = addon.MemberSelectionManager:new()
        local memberData = { char = "TestChar", discord = { name = "TestDiscord" }, class = "Warrior" }

        AssertTrue(manager:SetMemberSelection(memberData, "SelectedChar"))
        AssertEqual(manager:GetMemberSelection(memberData), "SelectedChar")
        AssertFalse(manager:SetMemberSelection(nil, "SelectedChar"))
    end)

    it("notifies about selection changes", function()
        local manager = addon.MemberSelectionManager:new()
        local memberData = { char = "TestChar" }
        local notified

        manager.onSelectionChanged = function(member, name) notified = { member, name } end
        manager:SetMemberSelection(memberData, "SelectedChar")

        AssertEqual(notified[1], memberData)
        AssertEqual(notified[2], "SelectedChar")
    end)

    it("frees the previous character when a member changes selection", function()
        local manager = addon.MemberSelectionManager:new()
        local memberData = { char = "TestChar" }

        manager:SetMemberSelection(memberData, "First")
        manager:SetMemberSelection(memberData, "Second")

        AssertFalse(manager:IsCharacterAlreadySelected("First"))
        AssertTrue(manager:IsCharacterAlreadySelected("Second"))
    end)

    it("detects character conflicts", function()
        local manager = addon.MemberSelectionManager:new()
        local member1 = { char = "Char1" }
        local member2 = { char = "Char2" }

        manager:SetMemberSelection(member1, "SharedChar")

        AssertEqual(manager:FindConflict(member2, "SharedChar"), member1)
        AssertNil(manager:FindConflict(member1, "SharedChar"), "A member never conflicts with itself")
    end)

    it("tracks already selected characters", function()
        local manager = addon.MemberSelectionManager:new()
        manager:SetMemberSelection({ char = "TestChar" }, "SelectedChar")

        AssertTrue(manager:IsCharacterAlreadySelected("SelectedChar"))
        AssertFalse(manager:IsCharacterAlreadySelected("OtherChar"))
    end)

    it("clears a member selection", function()
        local manager = addon.MemberSelectionManager:new()
        local memberData = { char = "TestChar" }

        manager:SetMemberSelection(memberData, "SelectedChar")
        manager:ClearMemberSelection(memberData)

        AssertNil(manager:GetMemberSelection(memberData))
        AssertFalse(manager:IsCharacterAlreadySelected("SelectedChar"))
    end)

    it("clears all selections", function()
        local manager = addon.MemberSelectionManager:new()
        manager:SetMemberSelection({ char = "Char1" }, "Selected1")
        manager:SetMemberSelection({ char = "Char2" }, "Selected2")
        AssertEqual(manager:GetSelectionCount(), 2)

        manager:ClearAllSelections()

        AssertEqual(manager:GetSelectionCount(), 0)
        AssertFalse(manager:IsCharacterAlreadySelected("Selected1"))
    end)

    it("lists selected and unselected members", function()
        local manager = addon.MemberSelectionManager:new()
        local member1 = { char = "Char1" }
        local member2 = { char = "Char2" }
        manager:SetMemberSelection(member1, "Selected1")

        AssertEqual(#manager:GetSelectedMembers(), 1)
        local unselected = manager:GetUnselectedMembers({ member1, member2 })
        AssertEqual(#unselected, 1)
        AssertEqual(unselected[1], member2)
    end)

    it("moves a character on conflict resolution", function()
        local manager = addon.MemberSelectionManager:new()
        local member1 = { char = "Member1" }
        local member2 = { char = "Member2" }

        manager:SetMemberSelection(member1, "SharedChar")
        AssertEqual(manager:FindConflict(member2, "SharedChar"), member1)

        manager:ResolveConflict(member1, member2, "SharedChar")

        AssertNil(manager:GetMemberSelection(member1))
        AssertEqual(manager:GetMemberSelection(member2), "SharedChar")
    end)

    it("offers online guild members as options, sorted alphabetically", function()
        helpers.setGuildRoster({
            { name = "zed", level = 60, classFile = "MAGE", online = true },
            { name = "Bob", level = 20, classFile = "MAGE", online = true },
            { name = "Al Tsahir", level = 40, classFile = "WARLOCK", online = true },
            { name = "Carol", level = 60, classFile = "MAGE", online = false },
        })
        local manager = addon.MemberSelectionManager:new()
        local options = manager:GenerateDropdownOptions({ char = nil, discord = { name = "Disc" } })

        AssertEqual(OptionNames(options), "Al Tsahir,Bob,zed")
        AssertEqual(options[1].displayName, "Al Tsahir (40)")
        AssertEqual(options[1].level, 40)
    end)

    it("leaves out guild members who are already in the group", function()
        helpers.setGroup({ "Bob" }, false)
        local manager = addon.MemberSelectionManager:new()
        local options = manager:GenerateDropdownOptions({ discord = { name = "Disc" } })

        AssertEqual(OptionNames(options), "Alice,Dave")
    end)

    it("leaves out guild members who are already in the raid", function()
        helpers.setGroup({ "Alice", "Bob" }, true)
        local manager = addon.MemberSelectionManager:new()
        local options = manager:GenerateDropdownOptions({ discord = { name = "Disc" } })

        AssertEqual(OptionNames(options), "Dave")
    end)

    it("leaves out characters selected by other members but keeps the own one", function()
        local manager = addon.MemberSelectionManager:new()
        local member1 = { discord = { name = "One" } }
        local member2 = { discord = { name = "Two" } }
        manager:SetMemberSelection(member1, "Alice")

        AssertEqual(OptionNames(manager:GenerateDropdownOptions(member2)), "Bob,Dave")
        AssertEqual(OptionNames(manager:GenerateDropdownOptions(member1)), "Alice,Bob,Dave")
    end)

    it("registers a dropdown and fills it with options", function()
        local manager = addon.MemberSelectionManager:new()
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {})
        dropdown:CreateFrame()
        local memberData = { discord = { name = "Disc" } }

        AssertTrue(manager:RegisterDropdown(memberData, dropdown))

        AssertEqual(manager.dropdownComponents[memberData], dropdown)
        AssertEqual(#dropdown:GetOptions(), 3)
        AssertFalse(manager:RegisterDropdown(nil, dropdown))
    end)

    it("shows online character names and levels in their class color", function()
        local previousColors = _G.RAID_CLASS_COLORS
        _G.RAID_CLASS_COLORS = {
            WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
        }
        local manager = addon.MemberSelectionManager:new()
        local options = manager:GenerateDropdownOptions({ discord = { name = "Disc" } })
        _G.RAID_CLASS_COLORS = previousColors

        AssertEqual(options[1].displayName, "|cffc79c6eAlice (60)|r")
        AssertFalse(options[1].displayName:find("Warrior", 1, true) ~= nil)
    end)

    it("stores the selection made in a dropdown and clears it on the empty choice", function()
        local manager = addon.MemberSelectionManager:new()
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {})
        dropdown:CreateFrame()
        local memberData = { discord = { name = "Disc" } }
        manager:RegisterDropdown(memberData, dropdown)
        dropdown:CreateMenu()

        dropdown.menuItems[3].frame.scripts.OnClick()
        AssertEqual(manager:GetMemberSelection(memberData), "Bob")

        dropdown.menuItems[1].frame.scripts.OnClick()
        AssertNil(manager:GetMemberSelection(memberData))
    end)

    it("removes characters that joined the group from other dropdowns when updating", function()
        local manager = addon.MemberSelectionManager:new()
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {})
        dropdown:CreateFrame()
        local memberData = { discord = { name = "Disc" } }
        manager:RegisterDropdown(memberData, dropdown)
        AssertEqual(#dropdown:GetOptions(), 3)

        helpers.setGroup({ "Alice" }, false)

        AssertEqual(manager:UpdateAllDropdowns(), 1)
        AssertEqual(OptionNames(dropdown:GetOptions()), "Bob,Dave")
    end)

    it("unregisters a dropdown and drops its selection", function()
        local manager = addon.MemberSelectionManager:new()
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {})
        dropdown:CreateFrame()
        local memberData = { discord = { name = "Disc" } }
        manager:RegisterDropdown(memberData, dropdown)
        manager:SetMemberSelection(memberData, "Alice")

        AssertTrue(manager:UnregisterDropdown(memberData))

        AssertNil(manager.dropdownComponents[memberData])
        AssertNil(manager:GetMemberSelection(memberData))
    end)

    it("saves and restores selections", function()
        local manager = addon.MemberSelectionManager:new()
        local member1 = { char = "Char1", discord = { name = "Discord1" } }
        manager:SetMemberSelection(member1, "SelectedChar")

        local saved = manager:SaveSelections()

        AssertEqual(#saved, 1)
        AssertEqual(saved[1].memberIdentifier, "Char1")
        AssertEqual(saved[1].characterName, "SelectedChar")

        local restoredManager = addon.MemberSelectionManager:new()
        local sameMember = { char = "Char1", discord = { name = "Discord1" } }
        AssertEqual(restoredManager:RestoreSelections(saved, { sameMember }), 1)
        AssertEqual(restoredManager:GetMemberSelection(sameMember), "SelectedChar")
    end)

    it("resolves the final character name", function()
        local manager = addon.MemberSelectionManager:new()

        local member1 = { char = "CharName", discord = { name = "DiscordName" } }
        manager:SetMemberSelection(member1, "SelectedChar")
        AssertEqual(manager:ResolveFinalCharacterName(member1), "SelectedChar")

        local member2 = { char = "CharName", discord = { name = "DiscordName" } }
        AssertEqual(manager:ResolveFinalCharacterName(member2), "CharName")

        local member3 = { char = nil, discord = { name = "DiscordName" } }
        AssertEqual(manager:ResolveFinalCharacterName(member3), "DiscordName")

        AssertNil(manager:ResolveFinalCharacterName({}))
    end)

    it("resolves zone and level from the selected character", function()
        local manager = addon.MemberSelectionManager:new()
        AssertEqual(manager:ResolveCharacterZone({ char = "Alice" }), "Orgrimmar")

        local memberData = { char = "Unknown", discord = { name = "Disc" } }
        manager.guildAPI:UpdateOnlineStatus(true)
        manager:SetMemberSelection(memberData, "Dave")

        AssertEqual(manager:ResolveCharacterZone(memberData), "Barrens")
        AssertEqual(manager:ResolveCharacterLevel(memberData), 42)
    end)
end)

-- ============================================================================
-- Integration
-- ============================================================================

TestRunner:Describe("Selection workflow", function(it, suite)
    suite.beforeEach = function()
        helpers.reset()
        SetupGuild()
    end

    it("runs a full dropdown workflow", function()
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {
            { name = "Char1", displayName = "Char1 (60 Warrior)" },
            { name = "Char2", displayName = "Char2 (55 Mage)" },
        })
        dropdown:CreateFrame()
        dropdown:CreateMenu()

        dropdown:SetSelected(1, "Char1 (60 Warrior)")

        local selectedIndex, selectedValue = dropdown:GetSelected()
        AssertEqual(selectedIndex, 1)
        AssertEqual(selectedValue.name, "Char1")
    end)
end)

TestRunner:Run()
