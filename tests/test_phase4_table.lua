-- SlowedDownInviteTool - Phase 4 UI Tests
-- Tests for table system components (character rows, category rows, table container)

local testFramework = require("tests.test_framework")
local TestRunner = testFramework.TestRunner
local Assert = testFramework.Assert
local AssertEqual = testFramework.AssertEqual
local AssertNotEqual = testFramework.AssertNotEqual
local AssertNotNil = testFramework.AssertNotNil
local AssertNil = testFramework.AssertNil
local AssertTrue = testFramework.AssertTrue
local AssertFalse = testFramework.AssertFalse

local uiHelpers = require("tests.ui_helpers")
local addon = require("tests.bootstrap").addon

uiHelpers.InstallWoWMock()

-- Same order as the TOC
require("src.ui.styles")
require("src.ui.styles_extended")
require("src.ui.icon_handler")
require("src.ui.checkbox")
require("src.ui.dropdown")
require("src.modules.invite.category_row")
require("src.modules.invite.character_row")
require("src.modules.invite.table_container")

local function NewParent()
    local parent = CreateFrame("Frame")
    parent:SetSize(580, 400)
    return parent
end

local function NewMember(char, role, status, discordName)
    return {
        char = char,
        discord = discordName and { name = discordName } or nil,
        class = "Warrior",
        role = role,
        status = status,
    }
end

-- ============================================================================
-- Character Row Tests
-- ============================================================================

TestRunner:Describe("Phase 4 - Character Row", function(it)

    it("should create with member data", function()
        local memberData = {
            char = "Baturios",
            discord = { name = "Baturios | Micha", id = "123456" },
            class = "Shaman",
            role = "Heal",
            status = "active",
            note = "Test note"
        }

        local charRow = addon.CharacterRow:new(NewParent(), memberData)

        AssertNotNil(charRow)
        AssertTrue(charRow.memberData == memberData)
        Assert(charRow.height > 0, "Height should be set")
    end)

    it("should prefer the character name for display", function()
        local charRow = addon.CharacterRow:new(NewParent(), {
            char = "Baturios",
            discord = { name = "Discord Name" },
            class = "Shaman"
        })

        AssertEqual(charRow:GetDisplayName(), "Baturios")
    end)

    it("should fall back to the discord name when char is nil", function()
        local charRow = addon.CharacterRow:new(NewParent(), {
            char = nil,
            discord = { name = "Discord User" },
            class = "Shaman"
        })

        AssertEqual(charRow:GetDisplayName(), "Discord User")
    end)

    it("should be checked and not in group by default", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))

        AssertTrue(charRow.isChecked)
        AssertFalse(charRow.isInGroup)
    end)

    it("should toggle the checked state", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))

        charRow:ToggleChecked()
        AssertFalse(charRow.isChecked)

        charRow:ToggleChecked()
        AssertTrue(charRow.isChecked)
    end)

    it("should not toggle when in group", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:SetInGroup(true)

        charRow:ToggleChecked()
        AssertTrue(charRow.isChecked)
        AssertFalse(charRow:IsChecked())
    end)

    it("should set the checked state", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:SetChecked(false)

        AssertFalse(charRow.isChecked)
        AssertFalse(charRow:IsChecked())
    end)

    it("should mark as in group", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:SetInGroup(true)

        AssertTrue(charRow:IsInGroup())
    end)

    it("should return the member data", function()
        local memberData = NewMember("Test", "Tank", "active")
        local charRow = addon.CharacterRow:new(NewParent(), memberData)

        AssertTrue(charRow:GetMemberData() == memberData)
    end)

    it("should build content with a checked checkbox", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:CreateFrame(0)
        charRow:CreateContent()

        AssertEqual(charRow.frame.template, "BackdropTemplate")
        AssertEqual(charRow.nameText.text, "Test")
        AssertEqual(charRow.checkBox:GetState(), addon.Checkbox.STATE_CHECKED)
    end)

    it("should sync the checkbox with the row state", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:CreateFrame(0)
        charRow:CreateContent()

        charRow:ToggleChecked()
        AssertEqual(charRow.checkBox:GetState(), addon.Checkbox.STATE_UNCHECKED)

        charRow:SetInGroup(true)
        AssertEqual(charRow.checkBox:GetState(), addon.Checkbox.STATE_CHECKED_NOCLICK)

        charRow:SetInGroup(false)
        AssertEqual(charRow.checkBox:GetState(), addon.Checkbox.STATE_UNCHECKED)
        AssertTrue(charRow.checkBox.enabled)

        charRow:SetChecked(true)
        AssertEqual(charRow.checkBox:GetState(), addon.Checkbox.STATE_CHECKED)
    end)

    it("should show group membership changes on the row checkbox", function()
        local tableContainer = addon.TableContainer:new(NewParent())
        tableContainer.contentFrame = tableContainer.parent
        tableContainer:InitializeDefaultCategories()
        tableContainer.memberSelection = {
            groupAPI = {
                isInGroup = false,
                RefreshGroupStatus = function(self) end,
                IsCharacterInGroup = function(self, name)
                    return self.isInGroup and name == "Test"
                end,
            },
            ResolveFinalCharacterName = function(self, memberData) return memberData.char end,
            ResolveCharacterZone = function(self) return "Orgrimmar" end,
        }
        tableContainer:AddMember(NewMember("Test", "Tank", "active"))

        local row = tableContainer.categories["Angemeldet"].Tank.children[1]
        row:CreateFrame(0)
        row:CreateContent()

        tableContainer.memberSelection.groupAPI.isInGroup = true
        tableContainer:RefreshMemberStatuses()
        AssertEqual(row.checkBox:GetState(), addon.Checkbox.STATE_CHECKED_NOCLICK)

        tableContainer.memberSelection.groupAPI.isInGroup = false
        tableContainer:RefreshMemberStatuses()
        AssertEqual(row.checkBox:GetState(), addon.Checkbox.STATE_CHECKED)
    end)

    it("should display the resolved zone for a known character left aligned in the dropdown column", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow.memberSelection = {
            ResolveCharacterZone = function(self, memberData)
                AssertEqual(memberData.char, "Test")
                return "Orgrimmar"
            end,
        }
        charRow:CreateFrame(0)
        charRow:CreateContent()

        AssertEqual(charRow.zoneText:GetText(), "Orgrimmar")
        AssertEqual(charRow.zoneText.points[1][1], "LEFT")
        AssertEqual(charRow.zoneText.points[1][4], 24 + 130 + 8 + 80 + 8)
    end)

    it("should show no zone text while the zone is unknown", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow.memberSelection = { ResolveCharacterZone = function() return nil end }
        charRow:CreateFrame(0)
        charRow:CreateContent()

        AssertEqual(charRow.zoneText:GetText(), "")
    end)

    it("should follow clicks on the checkbox", function()
        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:CreateFrame(0)
        charRow:CreateContent()

        charRow.checkBox.frame.scripts.OnClick(charRow.checkBox.frame, "LeftButton", false)

        AssertFalse(charRow:IsChecked())
    end)

    it("should show character name and class in the class color", function()
        local previousColors = _G.RAID_CLASS_COLORS
        _G.RAID_CLASS_COLORS = {
            WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
            HUNTER = { r = 0.67, g = 0.83, b = 0.45 },
        }

        local charRow = addon.CharacterRow:new(NewParent(), NewMember("Test", "Tank", "active"))
        charRow:CreateFrame(0)
        charRow:CreateContent()
        AssertEqual(charRow.nameText.color[1], 0.78)
        AssertEqual(charRow.classText.color[3], 0.43)

        -- German guild roster names and class tokens resolve to the same colors
        charRow:UpdateData({ char = "Test", class = "Jägerin", role = "DD", status = "active" })
        AssertEqual(charRow.nameText.color[2], 0.83)
        charRow:UpdateData({ char = "Test", class = "Whatever", classFile = "HUNTER", role = "DD", status = "active" })
        AssertEqual(charRow.classText.color[1], 0.67)

        -- Without a character name only the class is colored; unknown classes stay neutral
        charRow:UpdateData({ discord = { name = "OnlyDiscord" }, class = "Warrior", role = "DD", status = "active" })
        AssertEqual(charRow.classText.color[1], 0.78)
        AssertNotEqual(charRow.nameText.color[1], 0.78)
        charRow:UpdateData({ char = "Test", class = "Unknown", role = "DD", status = "active" })
        AssertNotEqual(charRow.classText.color[1], 0.78)
        AssertNotEqual(charRow.nameText.color[1], 0.78)

        _G.RAID_CLASS_COLORS = previousColors
    end)
end)

-- ============================================================================
-- Category Row Tests
-- ============================================================================

TestRunner:Describe("Phase 4 - Category Row", function(it)

    it("should create a category row", function()
        local catRow = addon.CategoryRow:new(NewParent(), "Angemeldet", "Tank")

        AssertNotNil(catRow)
        AssertEqual(catRow.categoryName, "Angemeldet")
        AssertEqual(catRow.roleType, "Tank")
    end)

    it("should add child rows", function()
        local parent = NewParent()
        local catRow = addon.CategoryRow:new(parent, "Angemeldet", "Tank")

        catRow:AddChild(addon.CharacterRow:new(parent, { char = "Test" }))

        AssertEqual(catRow:GetChildCount(), 1)
    end)

    it("should remove child rows", function()
        local parent = NewParent()
        local catRow = addon.CategoryRow:new(parent, "Angemeldet", "Tank")
        local child = addon.CharacterRow:new(parent, { char = "Test" })
        catRow:AddChild(child)

        AssertTrue(catRow:RemoveChild(child))
        AssertEqual(catRow:GetChildCount(), 0)
        AssertFalse(catRow:RemoveChild(child))
    end)

    it("should expand and collapse", function()
        local parent = NewParent()
        local catRow = addon.CategoryRow:new(parent, "Angemeldet", "Tank")
        catRow:AddChild(addon.CharacterRow:new(parent, { char = "Test" }))

        catRow:SetExpanded(false)
        AssertFalse(catRow.isExpanded)

        catRow:SetExpanded(true)
        AssertTrue(catRow.isExpanded)
    end)

    it("should build the header with matching expand symbol and count", function()
        local parent = NewParent()
        local catRow = addon.CategoryRow:new(parent, "Angemeldet", "Heiler")
        catRow:AddChild(addon.CharacterRow:new(parent, { char = "Test" }))
        catRow:CreateFrame(0)
        catRow:CreateHeader()

        AssertEqual(catRow.frame.template, "BackdropTemplate")
        AssertEqual(catRow.labelText.text, "Heiler")
        AssertEqual(catRow.countText.text, "(1)")
        AssertEqual(catRow.expandButtonText.text, "-")

        catRow:Collapse()
        AssertEqual(catRow.expandButtonText.text, "+")
    end)

    it("should hide the frames of removed and cleared children", function()
        local parent = NewParent()
        local catRow = addon.CategoryRow:new(parent, "Angemeldet", "Tank")
        local first = addon.CharacterRow:new(parent, { char = "A" })
        local second = addon.CharacterRow:new(parent, { char = "B" })
        first:CreateFrame(0)
        second:CreateFrame(0)
        catRow:AddChild(first)
        catRow:AddChild(second)

        catRow:RemoveChild(first)
        AssertFalse(first:IsShown())

        catRow:ClearChildren()
        AssertFalse(second:IsShown())
        AssertEqual(catRow:GetChildCount(), 0)
    end)

    it("should notify the owner when toggled", function()
        local catRow = addon.CategoryRow:new(NewParent(), "Angemeldet", "Tank")
        local notified = 0
        catRow.onToggled = function() notified = notified + 1 end

        catRow:Collapse()
        catRow:Expand()

        AssertEqual(notified, 2)
    end)
end)

-- ============================================================================
-- Table Container Tests
-- ============================================================================

TestRunner:Describe("Phase 4 - Table Container", function(it)

    it("should create a container", function()
        local container = addon.TableContainer:new(NewParent())

        AssertNotNil(container)
        Assert(container.width > 0, "Width should be set")
        Assert(container.height > 0, "Height should be set")
    end)

    it("should initialize the default categories with all roles", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        for _, categoryName in ipairs({ "Angemeldet", "Bank", "Später" }) do
            local category = container.categories[categoryName]
            AssertNotNil(category, categoryName)
            AssertNotNil(category.Tank)
            AssertNotNil(category.Heiler)
            AssertNotNil(category.DD)
        end
    end)

    it("should add a member to the matching category row", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        local success = container:AddMember({
            char = "Baturios",
            discord = { name = "Baturios | Micha" },
            class = "Shaman",
            role = "Heal",
            status = "active"
        })

        AssertTrue(success)
        AssertEqual(container.categories["Angemeldet"].Heiler:GetChildCount(), 1)
        AssertEqual(container.categories["Angemeldet"].Tank:GetChildCount(), 0)
    end)

    it("should reject members with unknown status or role", function()
        local container = addon.TableContainer:new(NewParent())

        AssertFalse(container:AddMember(nil))
        AssertFalse(container:AddMember(NewMember("A", "Tank", "unknown")))
        AssertFalse(container:AddMember(NewMember("A", "Healer", "active")))
        AssertEqual(container:GetMemberCount(), 0)
    end)

    it("should map the status to a category", function()
        local container = addon.TableContainer:new(NewParent())

        AssertEqual(container:GetCategoryForStatus("active"), "Angemeldet")
        AssertEqual(container:GetCategoryForStatus("bank"), "Bank")
        AssertEqual(container:GetCategoryForStatus("late"), "Später")
    end)

    it("should map the role to a display name", function()
        local container = addon.TableContainer:new(NewParent())

        AssertEqual(container:GetRoleDisplayName("Tank"), "Tank")
        AssertEqual(container:GetRoleDisplayName("Heal"), "Heiler")
        AssertEqual(container:GetRoleDisplayName("DD"), "DD")
        AssertEqual(container:GetRoleDisplayName("DPS"), "DD")
    end)

    it("should count members", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        container:AddMember(NewMember("Test", "Heal", "active", "Test"))
        container:AddMember(NewMember("Other", "DPS", "bank"))

        AssertEqual(container:GetMemberCount(), 2)
    end)

    it("should return only checked members", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        container:AddMember(NewMember("Checked", "Tank", "active"))
        container:AddMember(NewMember("Unchecked", "Tank", "active"))
        container:AddMember(NewMember("InGroup", "Tank", "active"))

        local rows = container.categories["Angemeldet"].Tank.children
        rows[2]:SetChecked(false)
        rows[3]:SetInGroup(true)

        local checked = container:GetCheckedMembers()

        AssertEqual(#checked, 1)
        AssertEqual(checked[1].char, "Checked")
    end)

    it("should clear members", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()
        container:AddMember(NewMember("Test", "Tank", "active", "Test"))

        AssertEqual(container:GetMemberCount(), 1)
        container:ClearMembers()
        AssertEqual(container:GetMemberCount(), 0)
    end)

    it("should set the category expanded state", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        AssertTrue(container:SetCategoryExpanded("Angemeldet", "Tank", false))
        AssertFalse(container.categories["Angemeldet"].Tank.isExpanded)
        AssertFalse(container:SetCategoryExpanded("Unknown", "Tank", false))
        AssertFalse(container:SetCategoryExpanded("Angemeldet", "Unknown", false))
    end)

    it("should set the size", function()
        local container = addon.TableContainer:new(NewParent())
        container:SetSize(800, 600)

        AssertEqual(container.width, 800)
        AssertEqual(container.height, 600)
    end)

    it("should resize the frames once created", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()
        container:CreateFrame()

        container:SetSize(800, 600)

        AssertEqual(container.frame.width, 800)
        AssertEqual(container.scrollFrame.width, 776)
        AssertEqual(container.contentFrame.width, 776)
    end)
end)

-- ============================================================================
-- Layout Tests
-- ============================================================================

TestRunner:Describe("Phase 4 - Table Layout", function(it)

    local function NewLayoutContainer()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()
        container:CreateFrame()
        container:AddMember(NewMember("Warrior1", "Tank", "active"))
        container:AddMember(NewMember("Healer1", "Heal", "active"))
        container:AddMember(NewMember(nil, "DPS", "late", "LateUser"))
        container:RefreshLayout()
        return container
    end

    it("should render all category rows and their children", function()
        local container = NewLayoutContainer()

        -- 3 categories x 3 roles + 3 members
        AssertEqual(#container.allRows, 12)
        AssertEqual(container.categories["Später"].DD.children[1].nameText.text, "LateUser")
    end)

    it("should stack rows downwards", function()
        local container = NewLayoutContainer()
        local dimensions = addon.Styles.Dimensions

        local tankRow = container.categories["Angemeldet"].Tank
        local warrior = tankRow.children[1]
        local healRow = container.categories["Angemeldet"].Heiler

        local sectionHeight = dimensions.SectionHeaderHeight

        AssertEqual(tankRow.frame.lastY, -sectionHeight)
        AssertEqual(warrior.frame.lastY, -(sectionHeight + dimensions.RowHeadingHeight))
        AssertEqual(healRow.frame.lastY, -(sectionHeight + dimensions.RowHeadingHeight + dimensions.RowHeight))
    end)

    it("should scale row heights with the font size", function()
        local original = addon.FontManager
        addon.FontManager = { GetSize = function() return 16 end }
        local ok, err = pcall(function()
            local container = NewLayoutContainer()
            local dimensions = addon.Styles.Dimensions
            local tankRow = container.categories["Angemeldet"].Tank
            local warrior = tankRow.children[1]
            local healRow = container.categories["Angemeldet"].Heiler

            local section = dimensions.SectionHeaderHeight + 4
            local heading = dimensions.RowHeadingHeight + 4
            local row = dimensions.RowHeight + 4
            AssertEqual(tankRow.frame.height, heading)
            AssertEqual(warrior.frame.height, row)
            AssertEqual(warrior.checkBox.frame.width, dimensions.RowCheckboxSize + 4)
            AssertEqual(warrior.frame.lastY, -(section + heading))
            AssertEqual(healRow.frame.lastY, -(section + heading + row))

            -- A new size is picked up by the next layout pass
            addon.FontManager = { GetSize = function() return 10 end }
            container:RefreshLayout()
            AssertEqual(warrior.frame.height, dimensions.RowHeight - 2)
            AssertEqual(healRow.frame.lastY, -(dimensions.SectionHeaderHeight - 2 + dimensions.RowHeadingHeight - 2 + dimensions.RowHeight - 2))
        end)
        addon.FontManager = original
        if not ok then error(err, 0) end
    end)

    it("should render a header for every main category with its member count", function()
        local container = NewLayoutContainer()

        local active = container.sectionHeaders["Angemeldet"]
        AssertEqual(active.frame.lastY, 0)
        AssertEqual(active.label.text, addon.L.CATEGORY_ACTIVE)
        AssertEqual(active.count.text, "(2)")
        AssertEqual(container.sectionHeaders["Bank"].count.text, "(0)")
        AssertEqual(container.sectionHeaders["Später"].count.text, "(1)")
    end)

    it("should give members without a character a dropdown", function()
        local container = NewLayoutContainer()
        local late = container.categories["Später"].DD.children[1]
        local named = container.categories["Angemeldet"].Tank.children[1]

        AssertNil(late.dropdown)
        AssertNil(named.dropdown)

        local registered = {}
        container.memberSelection = {
            RegisterDropdown = function(_, memberData, dropdown) registered[memberData] = dropdown end,
        }
        container:AddMember(NewMember(nil, "Tank", "bank", "BankUser"))
        container:AddMember(NewMember("Named", "Tank", "bank"))
        container:RefreshLayout()

        local bankRow = container.categories["Bank"].Tank
        AssertNotNil(bankRow.children[1].dropdown)
        AssertNil(bankRow.children[2].dropdown)
        AssertTrue(registered[bankRow.children[1].memberData] == bankRow.children[1].dropdown)
    end)

    it("should report selection changes and whether anything is checked", function()
        local container = NewLayoutContainer()
        local changes = 0
        container.onSelectionChanged = function() changes = changes + 1 end
        local rows = {
            container.categories["Angemeldet"].Tank.children[1],
            container.categories["Angemeldet"].Heiler.children[1],
            container.categories["Später"].DD.children[1],
        }
        AssertTrue(container:HasCheckedMembers())

        for _, row in ipairs(rows) do
            row.checkBox.frame.scripts.OnClick(row.checkBox.frame, "LeftButton", false)
        end
        AssertEqual(changes, 3)
        AssertFalse(container:HasCheckedMembers())

        rows[2]:SetChecked(true)
        AssertEqual(changes, 4)
        AssertTrue(container:HasCheckedMembers())
    end)

    it("should show a role icon and neutral label color in category headers", function()
        local catRow = addon.CategoryRow:new(NewParent(), "Angemeldet", "Heiler")
        catRow:CreateFrame(0)
        catRow:CreateHeader()

        AssertNotNil(catRow.roleIcon)
        AssertEqual(catRow.roleIcon.texture, addon.IconHandler.GetRoleIcon("Heal"))
        AssertEqual(catRow.labelText.color[1], addon.Styles.Colors.TextPrimary.r)
    end)

    it("should relayout when a category is collapsed through its button", function()
        local container = NewLayoutContainer()
        local tankRow = container.categories["Angemeldet"].Tank

        tankRow.expandButton.scripts.OnClick()

        AssertFalse(tankRow.isExpanded)
        AssertFalse(tankRow.children[1]:IsShown())
        AssertEqual(#container.allRows, 11)

        tankRow.expandButton.scripts.OnClick()

        AssertTrue(tankRow.children[1]:IsShown())
        AssertEqual(#container.allRows, 12)
    end)

    it("should hide the rows of cleared members", function()
        local container = NewLayoutContainer()
        local warrior = container.categories["Angemeldet"].Tank.children[1]

        container:ClearMembers()

        AssertFalse(warrior:IsShown())
        container:RefreshLayout()
        AssertEqual(#container.allRows, 9)
    end)
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

TestRunner:Describe("Phase 4 - Integration", function(it)

    it("should handle a full member workflow", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        local members = {
            { char = "Warrior1", class = "Warrior", role = "Tank", status = "active" },
            { char = "Healer1", class = "Priest", role = "Heal", status = "active" },
            { char = nil, discord = { name = "LateUser" }, class = "Mage", role = "DPS", status = "late" }
        }

        for _, memberData in ipairs(members) do
            AssertTrue(container:AddMember(memberData))
        end

        AssertEqual(container:GetMemberCount(), 3)
        AssertEqual(container.categories["Angemeldet"].Tank:GetChildCount(), 1)
        AssertEqual(container.categories["Angemeldet"].Heiler:GetChildCount(), 1)
        AssertEqual(container.categories["Später"].DD:GetChildCount(), 1)
        AssertEqual(container.categories["Bank"].Tank:GetChildCount(), 0)
    end)

    it("should handle mixed char/discord names", function()
        local container = addon.TableContainer:new(NewParent())
        container:InitializeDefaultCategories()

        AssertTrue(container:AddMember({
            char = "CharName", discord = { name = "DiscordName" }, class = "Warrior", role = "Tank", status = "active"
        }))
        AssertTrue(container:AddMember({
            char = nil, discord = { name = "OnlyDiscord" }, class = "Mage", role = "DPS", status = "active"
        }))

        local tankRow = container.categories["Angemeldet"].Tank.children[1]
        local dpsRow = container.categories["Angemeldet"].DD.children[1]
        AssertEqual(tankRow:GetDisplayName(), "CharName")
        AssertEqual(dpsRow:GetDisplayName(), "OnlyDiscord")
    end)
end)

TestRunner:Run()
