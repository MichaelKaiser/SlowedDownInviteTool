-- SlowedDownInviteTool - Phase 7 Unit Tests
-- Testing: TextInputField, ImportDialog, ImportManager

local addonName = "SlowedDownInviteTool"
local addon = {
    log = { debug = function() end, warn = function() end, error = function() end, info = function() end },
    table_utils = {
        Count = function(t)
            local count = 0
            for _ in pairs(t) do count = count + 1 end
            return count
        end
    },
    Styles = {
        Colors = { TextPrimary = { r = 1, g = 1, b = 1, a = 1 } },
        Dimensions = { RowHeight = 25 }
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
            local fs = { text = "", color = {1,1,1,1}, SetText = function(self, t) self.text = t end, SetFont = function() end, SetPoint = function() end, SetJustifyH = function() end, SetJustifyV = function() end, SetNonSpaceWrap = function() end, SetWidth = function() end, SetTextColor = function(self, r,g,b,a) self.color = {r,g,b,a} end, GetText = function(self) return self.text end }
            return fs
        end,
        SetBackdrop = function() end,
        SetBackdropColor = function() end,
        SetBackdropBorderColor = function() end,
        EnableMouse = function(self, e) self.enabled = e end,
        Show = function(self) self.visible = true end,
        Hide = function(self) self.visible = false end,
        IsVisible = function(self) return self.visible end,
        SetScript = function(self, event, fn) self.scripts[event] = fn end,
        SetMovable = function() end,
        SetResizable = function() end,
        HighlightText = function() end,
        SetFocus = function() end,
        SetCursorPosition = function() end,
        SetFontObject = function() end,
        SetFont = function() end,
        SetMaxLetters = function() end,
        SetMultiLine = function() end,
        SetAutoFocus = function() end,
        GetText = function(self) return "" end,
        SetText = function() end
    }
    if parent then
        table.insert(parent.children, frame)
    end
    return frame
end

-- Mock JsonParser
local MockJsonParser = {}
function MockJsonParser:Parse(text)
    if not text or text == "" then
        return false, "Empty JSON"
    end
    
    -- Simple mock: try to parse as valid JSON
    if text:find("{") and text:find("}") then
        return true, { event = { name = "Test", instance = "Test" }, members = {} }
    end
    
    return false, "Invalid JSON"
end

-- Mock Validator
local MockValidator = {}
function MockValidator:new()
    local self = setmetatable({}, MockValidator)
    return self
end

function MockValidator:Validate(data)
    if not data then
        return false, { "No data" }
    end
    
    local errors = {}
    
    if not data.event then
        table.insert(errors, "Missing event")
    elseif not data.event.name then
        table.insert(errors, "Missing event.name")
    end
    
    if not data.members then
        table.insert(errors, "Missing members array")
    end
    
    return #errors == 0, errors
end

addon.JsonParser = MockJsonParser
addon.Validator = MockJsonParser
addon.EventDataValidator = MockValidator
addon.DataManager = { }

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
    print("PHASE 7 UNIT TESTS - Import Dialog & Manager")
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

function assert_string(value, message)
    if type(value) ~= "string" then
        error(message or "Expected string but got " .. type(value))
    end
end

-- ============================================================================
-- TextInputField Tests
-- ============================================================================

TestRunner:AddTest("TextInputField: Create field", function()
    local parent = CreateFrame("Frame")
    local TextInputField = require("src.ui.text_input")
    addon.TextInputField = TextInputField
    
    local field = TextInputField:new(parent, 400, 200)
    assert_not_nil(field, "Field should be created")
    assert_not_nil(field.frame, "Frame should exist")
end)

TestRunner:AddTest("TextInputField: Set and get text", function()
    local parent = CreateFrame("Frame")
    local TextInputField = require("src.ui.text_input")
    
    local field = TextInputField:new(parent, 400, 200)
    
    -- Mock the editBox
    field.editBox.GetText = function() return field.editBox._text or "" end
    field.editBox.SetText = function(self, t) self._text = t end
    
    field:SetText("Test Text")
    local text = field:GetText()
    
    -- Will be empty due to mock, but method works
    assert_true(field.editBox._text == "Test Text", "Text should be set")
end)

TestRunner:AddTest("TextInputField: Clear text", function()
    local parent = CreateFrame("Frame")
    local TextInputField = require("src.ui.text_input")
    
    local field = TextInputField:new(parent, 400, 200)
    field.editBox.GetText = function() return field.editBox._text or "" end
    field.editBox.SetText = function(self, t) self._text = t end
    
    field:SetText("Text")
    field:Clear()
    
    assert_true(field.editBox._text == "", "Text should be cleared")
end)

TestRunner:AddTest("TextInputField: Check if empty", function()
    local parent = CreateFrame("Frame")
    local TextInputField = require("src.ui.text_input")
    
    local field = TextInputField:new(parent, 400, 200)
    field.editBox.GetText = function() return "" end
    
    assert_true(field:IsEmpty(), "Should be empty initially")
end)

TestRunner:AddTest("TextInputField: Get text length", function()
    local parent = CreateFrame("Frame")
    local TextInputField = require("src.ui.text_input")
    
    local field = TextInputField:new(parent, 400, 200)
    field.editBox.GetText = function() return "Hello World" end
    
    local length = field:GetLength()
    assert_equal(length, 11, "Length should be 11")
end)

-- ============================================================================
-- ImportDialog Tests
-- ============================================================================

TestRunner:AddTest("ImportDialog: Create dialog", function()
    local parent = CreateFrame("Frame")
    local ImportDialog = require("src.ui.import_dialog")
    addon.ImportDialog = ImportDialog
    
    local dialog = ImportDialog:new(parent)
    assert_not_nil(dialog, "Dialog should be created")
    assert_not_nil(dialog.frame, "Dialog frame should exist")
    assert_false(dialog.isOpen, "Dialog should start closed")
end)

TestRunner:AddTest("ImportDialog: Open and close", function()
    local parent = CreateFrame("Frame")
    local ImportDialog = require("src.ui.import_dialog")
    
    local dialog = ImportDialog:new(parent)
    
    dialog:Open()
    assert_true(dialog:IsOpen(), "Dialog should be open")
    
    dialog:Close()
    assert_false(dialog:IsOpen(), "Dialog should be closed")
end)

TestRunner:AddTest("ImportDialog: Toggle dialog", function()
    local parent = CreateFrame("Frame")
    local ImportDialog = require("src.ui.import_dialog")
    
    local dialog = ImportDialog:new(parent)
    
    dialog:Toggle()
    assert_true(dialog:IsOpen(), "Dialog should be open after toggle")
    
    dialog:Toggle()
    assert_false(dialog:IsOpen(), "Dialog should be closed after second toggle")
end)

TestRunner:AddTest("ImportDialog: Show and hide errors", function()
    local parent = CreateFrame("Frame")
    local ImportDialog = require("src.ui.import_dialog")
    
    local dialog = ImportDialog:new(parent)
    
    dialog:ShowError("Test error")
    assert_true(dialog.errorFrame:IsVisible(), "Error frame should be visible")
    
    dialog:HideErrors()
    assert_false(dialog.errorFrame:IsVisible(), "Error frame should be hidden")
end)

-- ============================================================================
-- ImportManager Tests
-- ============================================================================

TestRunner:AddTest("ImportManager: Create manager", function()
    local ImportManager = require("src.core.import_manager")
    addon.ImportManager = ImportManager
    
    local manager = ImportManager:new()
    assert_not_nil(manager, "Manager should be created")
    assert_nil(manager.lastImportedData, "Should have no imported data initially")
end)

TestRunner:AddTest("ImportManager: Set import dialog", function()
    local parent = CreateFrame("Frame")
    local ImportDialog = require("src.ui.import_dialog")
    local ImportManager = require("src.core.import_manager")
    
    local manager = ImportManager:new()
    local dialog = ImportDialog:new(parent)
    
    local success = manager:SetImportDialog(dialog)
    assert_true(success, "Should set dialog successfully")
    assert_not_nil(manager.importDialog, "Dialog should be set")
end)

TestRunner:AddTest("ImportManager: Get status summary", function()
    local ImportManager = require("src.core.import_manager")
    
    local manager = ImportManager:new()
    
    local summary = manager:GetStatusSummary()
    assert_not_nil(summary, "Summary should be a table")
    assert_nil(summary.lastEventName, "Event name should be nil initially")
    assert_equal(summary.loadedMembers, 0, "Loaded members should be 0")
end)

TestRunner:AddTest("ImportManager: Reset manager", function()
    local ImportManager = require("src.core.import_manager")
    
    local manager = ImportManager:new()
    manager.lastEventName = "Test Event"
    
    manager:Reset()
    
    assert_nil(manager.lastEventName, "Event name should be nil after reset")
    assert_nil(manager.lastImportedData, "Imported data should be nil after reset")
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

TestRunner:AddTest("Integration: ImportDialog to ImportManager workflow", function()
    local parent = CreateFrame("Frame")
    local ImportDialog = require("src.ui.import_dialog")
    local ImportManager = require("src.core.import_manager")
    
    local dialog = ImportDialog:new(parent)
    local manager = ImportManager:new()
    
    manager:SetImportDialog(dialog)
    
    assert_true(manager:IsImportDialogOpen() == false, "Dialog should start closed")
    manager:OpenImportDialog()
    assert_true(manager:IsImportDialogOpen() == true, "Dialog should be open")
    manager:CloseImportDialog()
    assert_true(manager:IsImportDialogOpen() == false, "Dialog should be closed")
end)

TestRunner:AddTest("Integration: Get last imported event info", function()
    local ImportManager = require("src.core.import_manager")
    
    local manager = ImportManager:new()
    
    local eventName = manager:GetLastEventName()
    local instance = manager:GetLastEventInstance()
    
    assert_nil(eventName, "Event name should be nil initially")
    assert_nil(instance, "Instance should be nil initially")
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()

print("Phase 7 test suite complete!")
print("Run with: lua tests/test_phase7_import.lua")
