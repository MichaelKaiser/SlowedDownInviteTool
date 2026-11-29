-- SlowedDownInviteTool - Phase 5 Tests
-- Guild API, Dropdown, and Member Selection Manager tests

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
    print("PHASE 5 CHARACTER SELECTION & GUILD INTEGRATION TESTS")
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
        
        function frame:SetSize(w, h) self.width = w; self.height = h end
        function frame:SetWidth(w) self.width = w end
        function frame:SetHeight(h) self.height = h end
        function frame:GetWidth() return self.width end
        function frame:GetHeight() return self.height end
        function frame:SetPoint(point, relativeTo, relativePoint, x, y)
            self.point = point
            self.x = x or 0
            self.y = y or 0
        end
        function frame:EnableMouse(enabled) self.mouseEnabled = enabled end
        function frame:SetScript(scriptType, fn) self[scriptType] = fn end
        function frame:SetBackdrop(backdrop) self.backdrop = backdrop end
        function frame:SetBackdropColor(r, g, b, a) self.backdropColor = {r, g, b, a} end
        function frame:SetBackdropBorderColor(r, g, b, a) self.backdropBorderColor = {r, g, b, a} end
        function frame:CreateFontString(name, layer, template)
            local fs = {}
            fs.text = ""
            fs.r = 1; fs.g = 1; fs.b = 1; fs.a = 1
            fs.shown = true
            function fs:SetPoint(point, relativeTo, relativePoint, x, y) end
            function fs:SetWidth(w) self.width = w end
            function fs:SetJustifyH(align) self.justifyH = align end
            function fs:SetText(text) self.text = text or "" end
            function fs:GetText() return self.text end
            function fs:SetTextColor(r, g, b, a) self.r = r; self.g = g; self.b = b; self.a = a or 1 end
            function fs:Show() self.shown = true end
            function fs:Hide() self.shown = false end
            function fs:IsShown() return self.shown end
            return fs
        end
        function frame:Show() self.shown = true end
        function frame:Hide() self.shown = false end
        function frame:IsShown() return self.shown end
        return frame
    end
end

if not _G.IsInGuild then
    _G.IsInGuild = function() return true end
end

if not _G.GetNumGuildMembers then
    _G.GetNumGuildMembers = function() return 0 end
end

if not _G.UnitName then
    _G.UnitName = function(unit) return "TestPlayer" end
end

if not _G.UnitClass then
    _G.UnitClass = function(unit) return "Warrior", "WARRIOR" end
end

if not _G.GetMinimapZoneText then
    _G.GetMinimapZoneText = function() return "Stormwind" end
end

if not _G.UnitLevel then
    _G.UnitLevel = function(unit) return 60 end
end

if not _G.GetTime then
    _G.GetTime = function() return os.time() / 1000 end
end

-- ============================================================================
-- Guild Member API Tests
-- ============================================================================

runner:test("GuildMemberAPI: Create instance", function()
    local api = addon.GuildMemberAPI:new()
    
    assert(api ~= nil, "GuildMemberAPI should be created")
    assert(api.memberCache ~= nil, "Member cache should exist")
    assert(api.onlineStatus ~= nil, "Online status should exist")
end)

runner:test("GuildMemberAPI: Get player name", function()
    local api = addon.GuildMemberAPI:new()
    local name = api:GetPlayerName()
    
    assert(name ~= nil, "Player name should be returned")
    assert(name ~= "", "Player name should not be empty")
end)

runner:test("GuildMemberAPI: Get player class", function()
    local api = addon.GuildMemberAPI:new()
    local class = api:GetPlayerClass()
    
    assert(class == "WARRIOR", "Player class should be WARRIOR")
end)

runner:test("GuildMemberAPI: Get player zone", function()
    local api = addon.GuildMemberAPI:new()
    local zone = api:GetPlayerZone()
    
    assert(zone ~= nil, "Player zone should be returned")
end)

runner:test("GuildMemberAPI: Get player level", function()
    local api = addon.GuildMemberAPI:new()
    local level = api:GetPlayerLevel()
    
    assert(level == 60, "Player level should be 60")
end)

runner:test("GuildMemberAPI: Cache expiry", function()
    local api = addon.GuildMemberAPI:new()
    api.cacheExpiry = 0
    
    local members1 = api:GetGuildMembers()
    
    api.cacheExpiry = 300  -- Reset to 5 minutes
    local members2 = api:GetGuildMembers()
    
    -- Both should return same (empty) list
    assert(#members1 == #members2, "Cache should work correctly")
end)

runner:test("GuildMemberAPI: Clear cache", function()
    local api = addon.GuildMemberAPI:new()
    api.memberCache = {dummy = "data"}
    
    api:ClearCache()
    
    assert(#api.memberCache == 0, "Cache should be cleared")
end)

-- ============================================================================
-- Dropdown Component Tests
-- ============================================================================

runner:test("Dropdown: Create instance", function()
    local parent = CreateFrame("Frame")
    local options = {
        { name = "Option1", displayName = "Display 1" },
        { name = "Option2", displayName = "Display 2" },
    }
    
    local dropdown = addon.Dropdown:new(parent, options)
    
    assert(dropdown ~= nil, "Dropdown should be created")
    assert(dropdown.options ~= nil, "Options should be stored")
    assert(#dropdown.options == 2, "Should have 2 options")
end)

runner:test("Dropdown: Create frame", function()
    local parent = CreateFrame("Frame")
    local dropdown = addon.Dropdown:new(parent, {})
    
    dropdown:CreateFrame()
    
    assert(dropdown.frame ~= nil, "Frame should be created")
    assert(dropdown.buttonFrame ~= nil, "Button frame should be created")
end)

runner:test("Dropdown: Set selected option", function()
    local parent = CreateFrame("Frame")
    local options = {
        { name = "Option1", displayName = "Display 1" },
    }
    
    local dropdown = addon.Dropdown:new(parent, options)
    dropdown:CreateFrame()
    
    dropdown:SetSelected(1, "Display 1")
    
    assert(dropdown.selectedIndex == 1, "Selected index should be 1")
    assert(dropdown.buttonText:GetText() == "Display 1", "Button text should be updated")
end)

runner:test("Dropdown: Get selected option", function()
    local parent = CreateFrame("Frame")
    local options = {
        { name = "Option1", displayName = "Display 1" },
    }
    
    local dropdown = addon.Dropdown:new(parent, options)
    dropdown:SetSelected(1, "Display 1")
    
    local selectedIndex, selectedValue = dropdown:GetSelected()
    
    assert(selectedIndex == 1, "Should return selected index")
    assert(selectedValue ~= nil, "Should return selected value")
end)

runner:test("Dropdown: Toggle open/close", function()
    local parent = CreateFrame("Frame")
    local dropdown = addon.Dropdown:new(parent, {})
    dropdown:CreateFrame()
    
    assert(dropdown.isOpen == false, "Should start closed")
    
    dropdown:Toggle()
    assert(dropdown.isOpen == true, "Should be open after toggle")
    
    dropdown:Toggle()
    assert(dropdown.isOpen == false, "Should be closed after second toggle")
end)

runner:test("Dropdown: Set options", function()
    local parent = CreateFrame("Frame")
    local dropdown = addon.Dropdown:new(parent, {})
    
    local newOptions = {
        { name = "New1", displayName = "New Display 1" },
        { name = "New2", displayName = "New Display 2" },
    }
    
    dropdown:SetOptions(newOptions)
    
    assert(#dropdown:GetOptions() == 2, "Options should be updated")
end)

-- ============================================================================
-- Member Selection Manager Tests
-- ============================================================================

runner:test("MemberSelectionManager: Create instance", function()
    local manager = addon.MemberSelectionManager:new()
    
    assert(manager ~= nil, "Manager should be created")
    assert(manager.guildAPI ~= nil, "Guild API should be initialized")
    assert(manager.memberSelections ~= nil, "Member selections should exist")
end)

runner:test("MemberSelectionManager: Set member selection", function()
    local manager = addon.MemberSelectionManager:new()
    local memberData = {
        char = "TestChar",
        discord = { name = "TestDiscord" },
        class = "Warrior"
    }
    
    local success = manager:SetMemberSelection(memberData, "SelectedChar")
    
    assert(success == true, "Selection should succeed")
    assert(manager:GetMemberSelection(memberData) == "SelectedChar", "Selection should be stored")
end)

runner:test("MemberSelectionManager: Character conflict detection", function()
    local manager = addon.MemberSelectionManager:new()
    
    local member1 = { char = "Char1" }
    local member2 = { char = "Char2" }
    
    manager:SetMemberSelection(member1, "SharedChar")
    
    local conflict = manager:FindConflict(member2, "SharedChar")
    
    assert(conflict == member1, "Should detect conflict")
end)

runner:test("MemberSelectionManager: Character already selected", function()
    local manager = addon.MemberSelectionManager:new()
    local memberData = { char = "TestChar" }
    
    manager:SetMemberSelection(memberData, "SelectedChar")
    
    assert(manager:IsCharacterAlreadySelected("SelectedChar") == true, "Should be already selected")
    assert(manager:IsCharacterAlreadySelected("OtherChar") == false, "Should not be selected")
end)

runner:test("MemberSelectionManager: Clear member selection", function()
    local manager = addon.MemberSelectionManager:new()
    local memberData = { char = "TestChar" }
    
    manager:SetMemberSelection(memberData, "SelectedChar")
    manager:ClearMemberSelection(memberData)
    
    assert(manager:GetMemberSelection(memberData) == nil, "Selection should be cleared")
end)

runner:test("MemberSelectionManager: Clear all selections", function()
    local manager = addon.MemberSelectionManager:new()
    
    manager:SetMemberSelection({ char = "Char1" }, "Selected1")
    manager:SetMemberSelection({ char = "Char2" }, "Selected2")
    
    manager:ClearAllSelections()
    
    assert(manager:GetSelectionCount() == 0, "All selections should be cleared")
end)

runner:test("MemberSelectionManager: Get selected members", function()
    local manager = addon.MemberSelectionManager:new()
    
    local member1 = { char = "Char1" }
    local member2 = { char = "Char2" }
    
    manager:SetMemberSelection(member1, "Selected1")
    manager:SetMemberSelection(member2, "Selected2")
    
    local selected = manager:GetSelectedMembers()
    
    assert(#selected == 2, "Should return 2 selected members")
end)

runner:test("MemberSelectionManager: Register dropdown", function()
    local manager = addon.MemberSelectionManager:new()
    local parent = CreateFrame("Frame")
    local dropdown = addon.Dropdown:new(parent, {})
    
    local memberData = { char = "TestChar" }
    
    local success = manager:RegisterDropdown(memberData, dropdown)
    
    assert(success == true, "Registration should succeed")
    assert(manager.dropdownComponents[memberData] == dropdown, "Dropdown should be registered")
end)

runner:test("MemberSelectionManager: Save selections", function()
    local manager = addon.MemberSelectionManager:new()
    
    local member1 = { char = "Char1", discord = { name = "Discord1" } }
    manager:SetMemberSelection(member1, "SelectedChar")
    
    local saved = manager:SaveSelections()
    
    assert(#saved == 1, "Should save 1 selection")
    assert(saved[1].memberIdentifier ~= nil, "Should save member identifier")
    assert(saved[1].characterName == "SelectedChar", "Should save character name")
end)

runner:test("MemberSelectionManager: Resolve final character name", function()
    local manager = addon.MemberSelectionManager:new()
    
    -- Test with selected character
    local member1 = { char = "CharName", discord = { name = "DiscordName" } }
    manager:SetMemberSelection(member1, "SelectedChar")
    
    local resolved = manager:ResolveFinalCharacterName(member1)
    assert(resolved == "SelectedChar", "Should return selected character")
    
    -- Test with char name fallback
    local member2 = { char = "CharName", discord = { name = "DiscordName" } }
    local resolved2 = manager:ResolveFinalCharacterName(member2)
    assert(resolved2 == "CharName", "Should return char name")
    
    -- Test with discord fallback
    local member3 = { char = nil, discord = { name = "DiscordName" } }
    local resolved3 = manager:ResolveFinalCharacterName(member3)
    assert(resolved3 == "DiscordName", "Should return discord name")
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

runner:test("Integration: Full dropdown workflow", function()
    local parent = CreateFrame("Frame")
    
    local options = {
        { name = "Char1", displayName = "Char1 (60 Warrior)" },
        { name = "Char2", displayName = "Char2 (55 Mage)" },
    }
    
    local dropdown = addon.Dropdown:new(parent, options)
    dropdown:CreateFrame()
    dropdown:CreateMenu()
    
    dropdown:SetSelected(1, "Char1 (60 Warrior)")
    
    local selectedIndex, selectedValue = dropdown:GetSelected()
    assert(selectedIndex == 1, "Should have selected option")
end)

runner:test("Integration: Member selection with conflict resolution", function()
    local manager = addon.MemberSelectionManager:new()
    
    local member1 = { char = "Member1" }
    local member2 = { char = "Member2" }
    
    -- Select same character for both (conflict)
    manager:SetMemberSelection(member1, "SharedChar")
    
    local conflict = manager:FindConflict(member2, "SharedChar")
    assert(conflict == member1, "Should detect conflict")
    
    -- Resolve conflict
    manager:ResolveConflict(member1, member2, "SharedChar")
    
    assert(manager:GetMemberSelection(member1) == nil, "Member1 should have no selection")
    assert(manager:GetMemberSelection(member2) == "SharedChar", "Member2 should have selection")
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
