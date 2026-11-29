-- SlowedDownInviteTool - Phase 6 Unit Tests
-- Testing: Checkbox, PartyGroupAPI, InviteSystem, FeedbackDisplay

local addonName = "SlowedDownInviteTool"
local addon = {
    log = { debug = function() end, warn = function() end, error = function() end },
    table_utils = {
        Count = function(t)
            local count = 0
            for _ in pairs(t) do count = count + 1 end
            return count
        end
    },
    Styles = {
        Colors = {
            TextPrimary = { r = 1, g = 1, b = 1, a = 1 },
            TextSecondary = { r = 0.7, g = 0.7, b = 0.7, a = 1 },
            BorderDefault = { r = 0.4, g = 0.4, b = 0.4, a = 1 },
            Success = { r = 0.2, g = 1.0, b = 0.2, a = 1 }
        },
        Dimensions = {
            RowHeight = 25
        },
        ApplyTextStyle = function() end
    },
    ui = {},
    utils = {},
    core = {}
}

-- Mock WoW API
_G.CreateFrame = function(type, name, parent, template)
    local frame = {
        children = {},
        scripts = {},
        size = { 100, 100 },
        point = { "TOPLEFT", 0, 0 },
        visible = true,
        enabled = true,
        SetSize = function(self, w, h) self.size = {w, h} end,
        SetPoint = function(self, p, rel, relp, x, y) self.point = {p, rel, relp, x, y} end,
        SetWidth = function(self, w) self.size[1] = w end,
        SetHeight = function(self, h) self.size[2] = h end,
        GetWidth = function(self) return self.size[1] end,
        GetHeight = function(self) return self.size[2] end,
        CreateFrame = function(self, t, n, p, temp) return CreateFrame(t, n, self, temp) end,
        CreateFontString = function(self, n, l, temp)
            local fs = { text = "", color = {1,1,1,1}, font = "default", size = 12, SetText = function(self, t) self.text = t end, SetFont = function(self, f, s, o) self.font = f; self.size = s end, SetPoint = function() end, SetJustifyH = function() end, SetJustifyV = function() end, SetNonSpaceWrap = function() end, SetWidth = function() end, SetTextColor = function(self, r,g,b,a) self.color = {r,g,b,a} end, SetShadowColor = function() end, SetShadowOffset = function() end, GetText = function(self) return self.text end }
            return fs
        end,
        SetBackdrop = function() end,
        SetBackdropColor = function() end,
        SetBackdropBorderColor = function() end,
        EnableMouse = function(self, e) self.enabled = e end,
        Show = function(self) self.visible = true end,
        Hide = function(self) self.visible = false end,
        IsVisible = function(self) return self.visible end,
        SetScript = function(self, event, fn) self.scripts[event] = fn end
    }
    if parent then
        table.insert(parent.children, frame)
    end
    return frame
end

_G.GetNumGroupMembers = function() return 0 end
_G.GetRaidRosterInfo = function() return nil end
_G.GetNumPartyMembers = function() return 0 end
_G.UnitName = function() return "TestPlayer" end
_G.UnitGroupRolesAssigned = function() return "TANK" end
_G.GetZoneText = function() return "Stormwind" end
_G.GetInstanceInfo = function() return nil, nil, nil, nil, 10 end
_G.IsInRaid = function() return false end
_G.InviteToRaid = function() end
_G.InviteUnit = function() end
_G.ConvertToRaid = function() end

-- ============================================================================
-- Test Framework
-- ============================================================================

local TestRunner = {}
TestRunner.tests = {}
TestRunner.passed = 0
TestRunner.failed = 0

function TestRunner:AddTest(name, testFn)
    table.insert(self.tests, { name = name, fn = testFn })
end

function TestRunner:Run()
    print("\n" .. string.rep("=", 70))
    print("PHASE 6 UNIT TESTS - Checkboxes & Invite System")
    print(string.rep("=", 70) .. "\n")
    
    for _, test in ipairs(self.tests) do
        local success, err = xpcall(test.fn, debug.traceback)
        
        if success then
            print("✓ " .. test.name)
            self.passed = self.passed + 1
        else
            print("✗ " .. test.name)
            print("  Error: " .. err)
            self.failed = self.failed + 1
        end
    end
    
    print("\n" .. string.rep("=", 70))
    print(string.format("Results: %d passed, %d failed / %d total",
        self.passed, self.failed, self.passed + self.failed))
    print(string.rep("=", 70) .. "\n")
end

function assert_equal(actual, expected, message)
    if actual ~= expected then
        error(string.format("%s (expected %s, got %s)", message or "Assertion failed", tostring(expected), tostring(actual)))
    end
end

function assert_true(condition, message)
    if not condition then
        error(message or "Expected true but got false")
    end
end

function assert_false(condition, message)
    if condition then
        error(message or "Expected false but got true")
    end
end

function assert_nil(value, message)
    if value ~= nil then
        error(message or "Expected nil but got " .. tostring(value))
    end
end

function assert_not_nil(value, message)
    if value == nil then
        error(message or "Expected non-nil value")
    end
end

function assert_table(value, message)
    if type(value) ~= "table" then
        error(message or "Expected table but got " .. type(value))
    end
end

-- ============================================================================
-- Checkbox Tests
-- ============================================================================

TestRunner:AddTest("Checkbox: Create checkbox with initial state", function()
    local parent = CreateFrame("Frame")
    local Checkbox = require("src.ui.checkbox")
    addon.Checkbox = Checkbox
    
    local checkbox = Checkbox:new(parent, 0, 0, 20)
    assert_not_nil(checkbox, "Checkbox should be created")
    assert_not_nil(checkbox.frame, "Checkbox frame should exist")
    assert_equal(checkbox:GetState(), Checkbox.STATE_UNCHECKED, "Initial state should be unchecked")
end)

TestRunner:AddTest("Checkbox: Toggle between checked and unchecked", function()
    local parent = CreateFrame("Frame")
    local Checkbox = require("src.ui.checkbox")
    
    local checkbox = Checkbox:new(parent, 0, 0, 20)
    
    checkbox:Toggle()
    assert_equal(checkbox:GetState(), Checkbox.STATE_CHECKED, "After toggle, should be checked")
    
    checkbox:Toggle()
    assert_equal(checkbox:GetState(), Checkbox.STATE_UNCHECKED, "After second toggle, should be unchecked")
end)

TestRunner:AddTest("Checkbox: Set state directly", function()
    local parent = CreateFrame("Frame")
    local Checkbox = require("src.ui.checkbox")
    
    local checkbox = Checkbox:new(parent, 0, 0, 20)
    
    checkbox:SetState(Checkbox.STATE_CHECKED)
    assert_equal(checkbox:GetState(), Checkbox.STATE_CHECKED, "State should be checked")
    
    checkbox:SetState(Checkbox.STATE_CHECKED_NOCLICK)
    assert_equal(checkbox:GetState(), Checkbox.STATE_CHECKED_NOCLICK, "State should be checked_noclick")
end)

TestRunner:AddTest("Checkbox: IsChecked() reflects state", function()
    local parent = CreateFrame("Frame")
    local Checkbox = require("src.ui.checkbox")
    
    local checkbox = Checkbox:new(parent, 0, 0, 20)
    
    assert_false(checkbox:IsChecked(), "Initially not checked")
    
    checkbox:SetChecked(true)
    assert_true(checkbox:IsChecked(), "Should be checked after SetChecked(true)")
    
    checkbox:SetChecked(false)
    assert_false(checkbox:IsChecked(), "Should not be checked after SetChecked(false)")
end)

TestRunner:AddTest("Checkbox: SetAlreadyInGroup disables interaction", function()
    local parent = CreateFrame("Frame")
    local Checkbox = require("src.ui.checkbox")
    
    local checkbox = Checkbox:new(parent, 0, 0, 20)
    checkbox:SetAlreadyInGroup()
    
    assert_equal(checkbox:GetState(), Checkbox.STATE_CHECKED_NOCLICK, "State should be CHECKED_NOCLICK")
    assert_false(checkbox.enabled, "Checkbox should be disabled")
end)

-- ============================================================================
-- PartyGroupAPI Tests
-- ============================================================================

TestRunner:AddTest("PartyGroupAPI: Initialize API", function()
    local PartyGroupAPI = require("src.utils.party_group_api")
    addon.PartyGroupAPI = PartyGroupAPI
    
    local api = PartyGroupAPI:new()
    assert_not_nil(api, "API should be created")
    assert_false(api:IsInRaid(), "Should not be in raid initially")
    assert_false(api:IsInParty(), "Should not be in party initially")
end)

TestRunner:AddTest("PartyGroupAPI: Get group size", function()
    local PartyGroupAPI = require("src.utils.party_group_api")
    
    local api = PartyGroupAPI:new()
    local size = api:GetGroupSize()
    assert_equal(size, 0, "Group size should be 0 initially")
end)

TestRunner:AddTest("PartyGroupAPI: Get max group size", function()
    local PartyGroupAPI = require("src.utils.party_group_api")
    
    local api = PartyGroupAPI:new()
    local maxSize = api:GetMaxGroupSize()
    assert_equal(maxSize, 10, "Max raid size should be 10")
end)

TestRunner:AddTest("PartyGroupAPI: Can add more to empty group", function()
    local PartyGroupAPI = require("src.utils.party_group_api")
    
    local api = PartyGroupAPI:new()
    assert_true(api:CanAddMore(), "Should be able to add to empty group")
end)

TestRunner:AddTest("PartyGroupAPI: Character not in group initially", function()
    local PartyGroupAPI = require("src.utils.party_group_api")
    
    local api = PartyGroupAPI:new()
    assert_false(api:IsCharacterInGroup("TestChar"), "Character should not be in group initially")
end)

-- ============================================================================
-- InviteSystem Tests
-- ============================================================================

TestRunner:AddTest("InviteSystem: Initialize system", function()
    local PartyGroupAPI = require("src.utils.party_group_api")
    local MemberSelectionManager = require("src.core.member_selection")
    local InviteSystem = require("src.core.invite_system")
    
    addon.PartyGroupAPI = PartyGroupAPI
    addon.MemberSelectionManager = MemberSelectionManager:new()
    addon.InviteSystem = InviteSystem
    
    local system = InviteSystem:new()
    assert_not_nil(system, "InviteSystem should be created")
    assert_false(system:IsInviting(), "Should not be inviting initially")
end)

TestRunner:AddTest("InviteSystem: Queue invites", function()
    local InviteSystem = require("src.core.invite_system")
    
    local system = InviteSystem:new()
    
    local queued = system:QueueInvite("TestChar1")
    assert_true(queued, "Should queue character")
    assert_equal(system:GetQueueSize(), 1, "Queue size should be 1")
    
    system:QueueInvite("TestChar2")
    assert_equal(system:GetQueueSize(), 2, "Queue size should be 2")
end)

TestRunner:AddTest("InviteSystem: Cannot queue duplicate", function()
    local InviteSystem = require("src.core.invite_system")
    
    local system = InviteSystem:new()
    
    system:QueueInvite("TestChar1")
    local second = system:QueueInvite("TestChar1")
    
    assert_false(second, "Should not queue duplicate")
    assert_equal(system:GetQueueSize(), 1, "Queue size should still be 1")
end)

TestRunner:AddTest("InviteSystem: Clear queue", function()
    local InviteSystem = require("src.core.invite_system")
    
    local system = InviteSystem:new()
    
    system:QueueInvite("TestChar1")
    system:QueueInvite("TestChar2")
    assert_equal(system:GetQueueSize(), 2, "Queue size should be 2")
    
    system:ClearQueue()
    assert_equal(system:GetQueueSize(), 0, "Queue should be empty")
end)

TestRunner:AddTest("InviteSystem: Get status summary", function()
    local InviteSystem = require("src.core.invite_system")
    
    local system = InviteSystem:new()
    system:QueueInvite("TestChar1")
    
    local summary = system:GetStatusSummary()
    assert_table(summary, "Summary should be a table")
    assert_equal(summary.queued, 1, "Should have 1 queued")
    assert_false(summary.isInviting, "Should not be inviting")
end)

-- ============================================================================
-- FeedbackDisplay Tests
-- ============================================================================

TestRunner:AddTest("FeedbackDisplay: Create display", function()
    local parent = CreateFrame("Frame")
    local FeedbackDisplay = require("src.ui.feedback_display")
    addon.FeedbackDisplay = FeedbackDisplay
    
    local display = FeedbackDisplay:new(parent)
    assert_not_nil(display, "FeedbackDisplay should be created")
    assert_not_nil(display.container, "Container should exist")
end)

TestRunner:AddTest("FeedbackDisplay: Add message", function()
    local parent = CreateFrame("Frame")
    local FeedbackDisplay = require("src.ui.feedback_display")
    
    local display = FeedbackDisplay:new(parent)
    local added = display:AddMessage("success", "Test message")
    
    assert_true(added, "Message should be added")
    assert_equal(display:GetMessageCount(), 1, "Should have 1 message")
end)

TestRunner:AddTest("FeedbackDisplay: Display feedback list", function()
    local parent = CreateFrame("Frame")
    local FeedbackDisplay = require("src.ui.feedback_display")
    
    local display = FeedbackDisplay:new(parent)
    
    local feedback = {
        { type = "success", message = "✓ Character1 invited" },
        { type = "error", message = "✗ Character2: Group full" }
    }
    
    display:DisplayFeedback(feedback)
    assert_equal(display:GetMessageCount(), 2, "Should have 2 messages")
end)

TestRunner:AddTest("FeedbackDisplay: Display summary", function()
    local parent = CreateFrame("Frame")
    local FeedbackDisplay = require("src.ui.feedback_display")
    
    local display = FeedbackDisplay:new(parent)
    display:DisplaySummary(5, 2, 7)
    
    assert_equal(display:GetMessageCount(), 1, "Summary should be 1 message")
end)

TestRunner:AddTest("FeedbackDisplay: Max messages limit", function()
    local parent = CreateFrame("Frame")
    local FeedbackDisplay = require("src.ui.feedback_display")
    
    local display = FeedbackDisplay:new(parent)
    display:SetMaxMessages(3)
    
    for i = 1, 5 do
        display:AddMessage("success", "Message " .. i)
    end
    
    assert_equal(display:GetMessageCount(), 3, "Should respect max messages limit")
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

TestRunner:AddTest("Integration: Queue checked members (empty queue)", function()
    local InviteSystem = require("src.core.invite_system")
    
    local system = InviteSystem:new()
    
    local mockContainer = {
        GetCheckedMembers = function() return {} end
    }
    
    local success, count = system:QueueCheckedMembers(mockContainer)
    assert_false(success, "Should return false for empty queue")
end)

TestRunner:AddTest("Integration: Get feedback messages", function()
    local InviteSystem = require("src.core.invite_system")
    
    local system = InviteSystem:new()
    
    local feedback = system:GetFeedbackMessages()
    assert_table(feedback, "Feedback should be a table")
    assert_equal(#feedback, 0, "Should initially have no messages")
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()

print("Phase 6 test suite complete!")
print("Run with: lua tests/test_phase6_invites.lua")
