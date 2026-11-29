-- SlowedDownInviteTool - Phase 4 UI Tests
-- Tests for table system components

local addonName = "SlowedDownInviteTool"
local addon = _G[addonName]

-- ============================================================================
-- Test Framework Setup
-- ============================================================================

local TestRunner = {}
TestRunner.__index = TestRunner

function TestRunner:new()
    local self = setmetatable({}, TestRunner)
    self.tests = {}
    self.passed = 0
    self.failed = 0
    self.results = {}
    return self
end

function TestRunner:test(name, fn)
    table.insert(self.tests, { name = name, fn = fn })
end

function TestRunner:runAll()
    print("\n" .. string.rep("=", 70))
    print("PHASE 4 TABLE SYSTEM TESTS")
    print(string.rep("=", 70) .. "\n")
    
    for _, testCase in ipairs(self.tests) do
        local success, err = pcall(testCase.fn)
        
        if success then
            self.passed = self.passed + 1
            print("✓ " .. testCase.name)
        else
            self.failed = self.failed + 1
            print("✗ " .. testCase.name)
            print("  Error: " .. tostring(err))
        end
        
        table.insert(self.results, { name = testCase.name, success = success, error = err })
    end
    
    print("\n" .. string.rep("=", 70))
    print(string.format("Results: %d passed, %d failed out of %d tests", 
        self.passed, self.failed, self.passed + self.failed))
    print(string.rep("=", 70) .. "\n")
    
    return self.failed == 0
end

local runner = TestRunner:new()

-- ============================================================================
-- Mock WoW API (if not already loaded)
-- ============================================================================

if not _G.CreateFrame then
    _G.CreateFrame = function(frameType, name, parent, template)
        local frame = {}
        frame.width = 100
        frame.height = 100
        frame.x = 0
        frame.y = 0
        frame.shown = true
        frame.children = {}
        
        function frame:SetSize(w, h)
            self.width = w
            self.height = h
        end
        
        function frame:SetWidth(w)
            self.width = w
        end
        
        function frame:SetHeight(h)
            self.height = h
        end
        
        function frame:GetWidth()
            return self.width
        end
        
        function frame:GetHeight()
            return self.height
        end
        
        function frame:SetPoint(point, relativeTo, relativePoint, x, y)
            self.point = point
            self.x = x or 0
            self.y = y or 0
        end
        
        function frame:EnableMouse(enabled)
            self.mouseEnabled = enabled
        end
        
        function frame:SetScript(scriptType, fn)
            self[scriptType] = fn
        end
        
        function frame:SetBackdrop(backdrop)
            self.backdrop = backdrop
        end
        
        function frame:SetBackdropColor(r, g, b, a)
            self.backdropColor = {r, g, b, a}
        end
        
        function frame:SetBackdropBorderColor(r, g, b, a)
            self.backdropBorderColor = {r, g, b, a}
        end
        
        function frame:CreateFontString(name, layer, template)
            local fontString = {}
            fontString.text = ""
            fontString.r = 1
            fontString.g = 1
            fontString.b = 1
            fontString.a = 1
            
            function fontString:SetPoint(point, relativeTo, relativePoint, x, y)
            end
            
            function fontString:SetWidth(w)
                self.width = w
            end
            
            function fontString:SetJustifyH(align)
                self.justifyH = align
            end
            
            function fontString:SetText(text)
                self.text = text or ""
            end
            
            function fontString:GetText()
                return self.text
            end
            
            function fontString:SetTextColor(r, g, b, a)
                self.r = r
                self.g = g
                self.b = b
                self.a = a or 1
            end
            
            function fontString:Show()
                self.shown = true
            end
            
            function fontString:Hide()
                self.shown = false
            end
            
            function fontString:IsShown()
                return self.shown
            end
            
            return fontString
        end
        
        function frame:Show()
            self.shown = true
        end
        
        function frame:Hide()
            self.shown = false
        end
        
        function frame:IsShown()
            return self.shown
        end
        
        return frame
    end
end

-- ============================================================================
-- Character Row Tests
-- ============================================================================

runner:test("CharacterRow: Create with member data", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = {
        char = "Baturios",
        discord = { name = "Baturios | Micha", id = "123456" },
        class = "Shaman",
        role = "Heal",
        status = "active",
        note = "Test note"
    }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    
    assert(charRow ~= nil, "CharacterRow should be created")
    assert(charRow.memberData == memberData, "MemberData should be stored")
    assert(charRow.height > 0, "Height should be set")
end)

runner:test("CharacterRow: Get display name from character", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = {
        char = "Baturios",
        discord = { name = "Discord Name" },
        class = "Shaman"
    }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    local displayName = charRow:GetDisplayName()
    
    assert(displayName == "Baturios", "Should return character name")
end)

runner:test("CharacterRow: Get display name from discord when char is null", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = {
        char = nil,
        discord = { name = "Discord User" },
        class = "Shaman"
    }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    local displayName = charRow:GetDisplayName()
    
    assert(displayName == "Discord User", "Should return discord name when char is null")
end)

runner:test("CharacterRow: Checkbox default checked state", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = { char = "Test", class = "Warrior", role = "Tank" }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    
    assert(charRow.isChecked == true, "Checkbox should be checked by default")
    assert(charRow.isInGroup == false, "Should not be in group by default")
end)

runner:test("CharacterRow: Toggle checkbox state", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = { char = "Test", class = "Warrior" }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    
    charRow:ToggleChecked()
    assert(charRow.isChecked == false, "Checkbox should be unchecked after toggle")
    
    charRow:ToggleChecked()
    assert(charRow.isChecked == true, "Checkbox should be checked after second toggle")
end)

runner:test("CharacterRow: Cannot toggle when in group", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = { char = "Test", class = "Warrior" }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    charRow:SetInGroup(true)
    
    charRow:ToggleChecked()
    assert(charRow.isChecked == true, "Cannot toggle when in group")
end)

runner:test("CharacterRow: Set checked state", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = { char = "Test", class = "Warrior" }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    charRow:SetChecked(false)
    
    assert(charRow.isChecked == false, "Should be unchecked")
    assert(charRow:IsChecked() == false, "IsChecked() should return false")
end)

runner:test("CharacterRow: Mark as in group", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = { char = "Test", class = "Warrior" }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    charRow:SetInGroup(true)
    
    assert(charRow:IsInGroup() == true, "Should be marked as in group")
end)

runner:test("CharacterRow: Get member data", function()
    local parentFrame = CreateFrame("Frame")
    local memberData = { char = "Test", class = "Warrior", role = "Tank" }
    
    local charRow = addon.CharacterRow:new(parentFrame, memberData)
    local retrieved = charRow:GetMemberData()
    
    assert(retrieved == memberData, "Should return stored member data")
end)

-- ============================================================================
-- Category Row Tests (from previous phase)
-- ============================================================================

runner:test("CategoryRow: Create category row", function()
    local parentFrame = CreateFrame("Frame")
    
    local catRow = addon.CategoryRow:new(parentFrame, "Angemeldet", "Tank")
    
    assert(catRow ~= nil, "CategoryRow should be created")
    assert(catRow.categoryName == "Angemeldet", "Category name should be set")
    assert(catRow.roleType == "Tank", "Role type should be set")
end)

runner:test("CategoryRow: Add child row", function()
    local parentFrame = CreateFrame("Frame")
    
    local catRow = addon.CategoryRow:new(parentFrame, "Angemeldet", "Tank")
    local charRow = addon.CharacterRow:new(parentFrame, { char = "Test" })
    
    catRow:AddChild(charRow)
    
    assert(catRow:GetChildCount() == 1, "Should have one child")
end)

runner:test("CategoryRow: Expand and collapse", function()
    local parentFrame = CreateFrame("Frame")
    
    local catRow = addon.CategoryRow:new(parentFrame, "Angemeldet", "Tank")
    local charRow = addon.CharacterRow:new(parentFrame, { char = "Test" })
    catRow:AddChild(charRow)
    
    catRow:SetExpanded(false)
    assert(catRow.isExpanded == false, "Should be collapsed")
    
    catRow:SetExpanded(true)
    assert(catRow.isExpanded == true, "Should be expanded")
end)

-- ============================================================================
-- Table Container Tests
-- ============================================================================

runner:test("TableContainer: Create container", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    
    assert(container ~= nil, "TableContainer should be created")
    assert(container.width > 0, "Width should be set")
    assert(container.height > 0, "Height should be set")
end)

runner:test("TableContainer: Initialize default categories", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    assert(container.categories["Angemeldet"] ~= nil, "Should have Angemeldet category")
    assert(container.categories["Bank"] ~= nil, "Should have Bank category")
    assert(container.categories["Später"] ~= nil, "Should have Später category")
end)

runner:test("TableContainer: Add member to container", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    local memberData = {
        char = "Baturios",
        discord = { name = "Baturios | Micha" },
        class = "Shaman",
        role = "Heal",
        status = "active"
    }
    
    local success = container:AddMember(memberData)
    
    assert(success == true, "Member should be added successfully")
end)

runner:test("TableContainer: Get category for status", function()
    local parentFrame = CreateFrame("Frame")
    local container = addon.TableContainer:new(parentFrame)
    
    assert(container:GetCategoryForStatus("active") == "Angemeldet", "active should map to Angemeldet")
    assert(container:GetCategoryForStatus("bank") == "Bank", "bank should map to Bank")
    assert(container:GetCategoryForStatus("late") == "Später", "late should map to Später")
end)

runner:test("TableContainer: Get role display name", function()
    local parentFrame = CreateFrame("Frame")
    local container = addon.TableContainer:new(parentFrame)
    
    assert(container:GetRoleDisplayName("Tank") == "Tank", "Tank should stay Tank")
    assert(container:GetRoleDisplayName("Heal") == "Heiler", "Heal should map to Heiler")
    assert(container:GetRoleDisplayName("DPS") == "DD", "DPS should map to DD")
end)

runner:test("TableContainer: Get member count", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    local memberData = {
        char = "Test",
        discord = { name = "Test" },
        class = "Warrior",
        role = "Heal",
        status = "active"
    }
    
    container:AddMember(memberData)
    
    assert(container:GetMemberCount() >= 1, "Should have at least one member")
end)

runner:test("TableContainer: Get checked members", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    local memberData = {
        char = "Test",
        discord = { name = "Test" },
        class = "Warrior",
        role = "Tank",
        status = "active"
    }
    
    container:AddMember(memberData)
    
    local checked = container:GetCheckedMembers()
    
    assert(type(checked) == "table", "Should return table of checked members")
end)

runner:test("TableContainer: Clear members", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    local memberData = {
        char = "Test",
        discord = { name = "Test" },
        class = "Warrior",
        role = "Tank",
        status = "active"
    }
    
    container:AddMember(memberData)
    local countBefore = container:GetMemberCount()
    
    container:ClearMembers()
    local countAfter = container:GetMemberCount()
    
    assert(countBefore > 0, "Should have members before clear")
    assert(countAfter == 0, "Should have no members after clear")
end)

runner:test("TableContainer: Set category expanded", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    local success = container:SetCategoryExpanded("Angemeldet", "Tank", false)
    
    assert(success == true, "Should set category expanded state")
end)

runner:test("TableContainer: Set size", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:SetSize(800, 600)
    
    assert(container.width == 800, "Width should be updated")
    assert(container.height == 600, "Height should be updated")
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

runner:test("Integration: Full member workflow", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    -- Add multiple members
    local members = {
        { char = "Warrior1", class = "Warrior", role = "Tank", status = "active" },
        { char = "Healer1", class = "Priest", role = "Heal", status = "active" },
        { char = nil, discord = { name = "LateUser" }, class = "Mage", role = "DPS", status = "late" }
    }
    
    for _, memberData in ipairs(members) do
        container:AddMember(memberData)
    end
    
    assert(container:GetMemberCount() >= 3, "Should have at least 3 members")
    
    -- Verify category organization
    assert(container.categories["Angemeldet"] ~= nil, "Should have Angemeldet members")
    assert(container.categories["Später"] ~= nil, "Should have Senare members")
end)

runner:test("Integration: Mixed char/discord names", function()
    local parentFrame = CreateFrame("Frame")
    
    local container = addon.TableContainer:new(parentFrame)
    container:InitializeDefaultCategories()
    
    -- Add member with char name
    local member1 = { char = "CharName", discord = { name = "DiscordName" }, class = "Warrior", role = "Tank", status = "active" }
    local success1 = container:AddMember(member1)
    
    -- Add member without char name
    local member2 = { char = nil, discord = { name = "OnlyDiscord" }, class = "Mage", role = "DPS", status = "active" }
    local success2 = container:AddMember(member2)
    
    assert(success1 == true, "Should add member with char name")
    assert(success2 == true, "Should add member without char name")
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

local allPassed = runner:runAll()

return {
    passed = runner.passed,
    failed = runner.failed,
    total = runner.passed + runner.failed,
    results = runner.results,
    success = allPassed
}
