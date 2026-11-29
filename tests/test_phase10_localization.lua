-- SlowedDownInviteTool - Phase 10: Localization Tests
-- Tests for advanced localization, formatting, and pluralization

local TestRunner = require("tests/test_framework")
local test = TestRunner:Create("Phase 10: Localization")

local addonName, addon = ...

-- ============================================================================
-- Setup: Load localization modules
-- ============================================================================

-- Mock WoW GetLocale() if not available
if not GetLocale then
    _G.GetLocale = function()
        return "deDE"  -- Default to German for testing
    end
end

-- Load localization
require("src/locales/deDE")
require("src/locales/enUS")
require("src/locales/locale")
require("src/utils/localization_helper")

-- ============================================================================
-- Tests: Basic Localization
-- ============================================================================

test:Section("Basic Localization - German (deDE)")

test("deDE strings loaded", function(assert)
    assert(addon.L_deDE ~= nil, "deDE table should exist")
    assert(addon.L_deDE.ADDON_NAME == "SlowedDownInviteTool", "ADDON_NAME exists")
    assert(addon.L_deDE.WINDOW_TITLE == "InviteList", "WINDOW_TITLE exists")
end)

test("deDE key coverage", function(assert)
    local keys = {
        "BUTTON_IMPORT", "BUTTON_INVITE", "BUTTON_MINIMIZE", "BUTTON_CLOSE",
        "CATEGORY_ACTIVE", "CATEGORY_BANK", "CATEGORY_LATE",
        "ROLE_TANK", "ROLE_HEAL", "ROLE_DPS",
        "ERROR_NOT_LEADER", "ERROR_NO_DATA", "ERROR_GUILD_NOT_FOUND",
        "INFO_NO_MEMBERS", "INFO_NO_GUILD_MEMBERS",
        "VALIDATION_MISSING_EVENT", "VALIDATION_MISSING_MEMBERS"
    }
    
    for _, key in ipairs(keys) do
        assert(addon.L_deDE[key] ~= nil, "Missing key: " .. key)
        assert(type(addon.L_deDE[key]) == "string", "Key should be string: " .. key)
    end
end)

test:Section("Basic Localization - English (enUS)")

test("enUS strings loaded", function(assert)
    assert(addon.L_enUS ~= nil, "enUS table should exist")
    assert(addon.L_enUS.ADDON_NAME == "SlowedDownInviteTool", "ADDON_NAME exists")
    assert(addon.L_enUS.WINDOW_TITLE == "InviteList", "WINDOW_TITLE exists")
end)

test("enUS key coverage", function(assert)
    local keys = {
        "BUTTON_IMPORT", "BUTTON_INVITE", "BUTTON_MINIMIZE", "BUTTON_CLOSE",
        "CATEGORY_ACTIVE", "CATEGORY_BANK", "CATEGORY_LATE",
        "ROLE_TANK", "ROLE_HEAL", "ROLE_DPS",
        "ERROR_NOT_LEADER", "ERROR_NO_DATA", "ERROR_GUILD_NOT_FOUND",
        "INFO_NO_MEMBERS", "INFO_NO_GUILD_MEMBERS",
        "VALIDATION_MISSING_EVENT", "VALIDATION_MISSING_MEMBERS"
    }
    
    for _, key in ipairs(keys) do
        assert(addon.L_enUS[key] ~= nil, "Missing key: " .. key)
        assert(type(addon.L_enUS[key]) == "string", "Key should be string: " .. key)
    end
end)

-- ============================================================================
-- Tests: Localization Parity
-- ============================================================================

test:Section("Localization Parity")

test("All deDE keys exist in enUS", function(assert)
    for key, _ in pairs(addon.L_deDE) do
        assert(addon.L_enUS[key] ~= nil, "Missing enUS key: " .. key)
    end
end)

test("All enUS keys exist in deDE", function(assert)
    for key, _ in pairs(addon.L_enUS) do
        assert(addon.L_deDE[key] ~= nil, "Missing deDE key: " .. key)
    end
end)

test("Configuration keys complete", function(assert)
    local configKeys = {
        "CONFIG_MINIMAP_BUTTON", "CONFIG_WINDOW_WIDTH", "CONFIG_WINDOW_HEIGHT",
        "CONFIG_BORDER_WIDTH", "CONFIG_BACKGROUND_COLOR", "CONFIG_FONT",
        "CONFIG_FONT_SIZE", "CONFIG_PROFILE", "CONFIG_SAVE_WINDOW_STATE",
        "CONFIG_AUTO_MINIMIZE", "CONFIG_CONFIRM_BEFORE_INVITE", "CONFIG_SHOW_TOOLTIPS"
    }
    
    for _, key in ipairs(configKeys) do
        assert(addon.L_deDE[key] ~= nil, "Missing deDE: " .. key)
        assert(addon.L_enUS[key] ~= nil, "Missing enUS: " .. key)
    end
end)

-- ============================================================================
-- Tests: Formatting Functions
-- ============================================================================

test:Section("Number Formatting")

test("FormatNumber - German formatting", function(assert)
    -- Mock German locale
    addon.L.activeLocale = "deDE"
    
    local helper = addon.LocalizationHelper
    assert(helper.FormatNumber(1000, false):find("%.") ~= nil, "Should use dot as thousands separator")
    assert(helper.FormatNumber(1) == "1", "1 should format as '1'")
    assert(helper.FormatNumber(100) == "100", "100 should format as '100'")
end)

test("FormatNumber - English formatting", function(assert)
    -- Mock English locale
    addon.L.activeLocale = "enUS"
    
    local helper = addon.LocalizationHelper
    assert(helper.FormatNumber(1000, false):find(",") ~= nil, "Should use comma as thousands separator")
    assert(helper.FormatNumber(1) == "1", "1 should format as '1'")
    assert(helper.FormatNumber(100) == "100", "100 should format as '100'")
end)

test("FormatNumber - nil handling", function(assert)
    local helper = addon.LocalizationHelper
    assert(helper.FormatNumber(nil) == "0", "nil should return '0'")
    assert(helper.FormatNumber(0) == "0", "0 should return '0'")
end)

-- ============================================================================
-- Tests: Pluralization
-- ============================================================================

test:Section("Pluralization Support")

test("GetPluralForm - singular/plural distinction", function(assert)
    local helper = addon.LocalizationHelper
    
    assert(helper.GetPluralForm(1) == 1, "1 should be singular form (index 1)")
    assert(helper.GetPluralForm(0) == 2, "0 should be plural form (index 2)")
    assert(helper.GetPluralForm(2) == 2, "2 should be plural form (index 2)")
    assert(helper.GetPluralForm(100) == 2, "100 should be plural form (index 2)")
end)

test("FormatCountWithNoun - German plural", function(assert)
    addon.L.activeLocale = "deDE"
    local helper = addon.LocalizationHelper
    
    local singular = helper.FormatCountWithNoun(1, "MEMBER_SINGULAR", "MEMBER_PLURAL")
    local plural = helper.FormatCountWithNoun(2, "MEMBER_SINGULAR", "MEMBER_PLURAL")
    
    assert(singular:find("1") ~= nil, "Should contain '1'")
    assert(plural:find("2") ~= nil, "Should contain '2'")
end)

test("FormatCountWithNoun - English plural", function(assert)
    addon.L.activeLocale = "enUS"
    local helper = addon.LocalizationHelper
    
    local singular = helper.FormatCountWithNoun(1, "MEMBER_SINGULAR", "MEMBER_PLURAL")
    local plural = helper.FormatCountWithNoun(2, "MEMBER_SINGULAR", "MEMBER_PLURAL")
    
    assert(singular:find("1") ~= nil, "Should contain '1'")
    assert(plural:find("2") ~= nil, "Should contain '2'")
end)

test("GetPlural - returns correct form", function(assert)
    local helper = addon.LocalizationHelper
    
    local sing = helper.GetPlural("MEMBER_SINGULAR", "MEMBER_PLURAL", 1)
    local plur = helper.GetPlural("MEMBER_SINGULAR", "MEMBER_PLURAL", 2)
    
    assert(sing ~= nil, "Should return singular form")
    assert(plur ~= nil, "Should return plural form")
end)

-- ============================================================================
-- Tests: String Formatting
-- ============================================================================

test:Section("String Formatting")

test("FormatLocale - basic formatting", function(assert)
    addon.L_deDE["TEST_FORMAT"] = "Test: %s"
    addon.L["TEST_FORMAT"] = "Test: %s"
    
    local helper = addon.LocalizationHelper
    local result = helper.FormatLocale("TEST_FORMAT", "value")
    
    assert(result:find("value") ~= nil, "Should format with parameter")
end)

test("Capitalize - capitalizes first letter", function(assert)
    local helper = addon.LocalizationHelper
    
    assert(helper.Capitalize("hello") == "Hello", "Should capitalize first letter")
    assert(helper.Capitalize("") == "", "Empty string should return empty")
    assert(helper.Capitalize(nil) == "", "nil should return empty")
end)

test("Truncate - truncates long strings", function(assert)
    local helper = addon.LocalizationHelper
    
    assert(helper.Truncate("Hello World", 5):find("%.%.%.") ~= nil, "Should add ellipsis")
    assert(helper.Truncate("Hi", 5) == "Hi", "Short string should not be truncated")
end)

test("Trim - removes whitespace", function(assert)
    local helper = addon.LocalizationHelper
    
    assert(helper.Trim("  hello  ") == "hello", "Should trim spaces")
    assert(helper.Trim("test") == "test", "No spaces should return same string")
end)

-- ============================================================================
-- Tests: Duration Formatting
-- ============================================================================

test:Section("Duration Formatting")

test("FormatDuration - seconds conversion", function(assert)
    local helper = addon.LocalizationHelper
    
    local oneHour = helper.FormatDuration(3600)
    local twoMin = helper.FormatDuration(120)
    
    assert(oneHour:find("h") ~= nil, "Should format hours")
    assert(twoMin:find("m") ~= nil, "Should format minutes")
end)

test("FormatDuration - mixed duration", function(assert)
    local helper = addon.LocalizationHelper
    
    -- 1 hour 30 minutes 45 seconds
    local duration = helper.FormatDuration(5445)
    
    assert(duration:find("h") ~= nil, "Should include hours")
    assert(duration:find("m") ~= nil, "Should include minutes")
end)

-- ============================================================================
-- Tests: Error Handling
-- ============================================================================

test:Section("Error Handling & Edge Cases")

test("Missing localization key returns key name", function(assert)
    local missing = addon.L["THIS_KEY_DOES_NOT_EXIST"]
    assert(type(missing) == "string", "Missing key should return something")
end)

test("FormatLocale - handles missing keys", function(assert)
    local helper = addon.LocalizationHelper
    local result = helper.FormatLocale("NONEXISTENT_KEY")
    
    assert(result ~= nil, "Should handle missing key gracefully")
end)

test("FormatNumber - handles invalid input", function(assert)
    local helper = addon.LocalizationHelper
    
    assert(helper.FormatNumber("abc") == "0", "Invalid input should return 0")
    assert(helper.FormatNumber(-5) == "0", "Negative should be handled")
end)

test("FormatPercent - percentage formatting", function(assert)
    local helper = addon.LocalizationHelper
    
    local result = helper.FormatPercent(50.5, 1)
    assert(result:find("%%") ~= nil, "Should include percent sign")
    assert(result:find("50") ~= nil, "Should format number")
end)

-- ============================================================================
-- Tests: Extended Localization Keys
-- ============================================================================

test:Section("Extended Localization Coverage")

test("New configuration keys exist", function(assert)
    local keys = {
        "CONFIG_DESC_MINIMAP_BUTTON", "CONFIG_DESC_WINDOW_WIDTH",
        "CONFIG_DESC_WINDOW_HEIGHT", "CONFIG_DESC_BORDER_WIDTH",
        "FEEDBACK_IMPORT_OK", "FEEDBACK_IMPORT_FAIL",
        "FEEDBACK_INVITE_OK", "FEEDBACK_INVITE_FAIL"
    }
    
    for _, key in ipairs(keys) do
        assert(addon.L_deDE[key] ~= nil, "Missing deDE: " .. key)
        assert(addon.L_enUS[key] ~= nil, "Missing enUS: " .. key)
    end
end)

test("All tooltip keys defined", function(assert)
    local tooltips = {
        "MINIMAP_BUTTON_HINT", "WINDOW_MINIMIZE_HINT", "WINDOW_CLOSE_HINT",
        "CHECKBOX_UNCHECKED_HINT", "CHECKBOX_CHECKED_HINT", "CHECKBOX_LOCKED_HINT"
    }
    
    for _, key in ipairs(tooltips) do
        assert(addon.L_deDE[key] ~= nil, "Missing deDE: " .. key)
        assert(addon.L_enUS[key] ~= nil, "Missing enUS: " .. key)
    end
end)

test("All validation messages translated", function(assert)
    local messages = {
        "VALIDATION_MISSING_EVENT", "VALIDATION_MISSING_MEMBERS",
        "VALIDATION_INVALID_ROLE", "VALIDATION_INVALID_STATUS",
        "VALIDATION_MISSING_DISCORD", "VALIDATION_MISSING_ROLE"
    }
    
    for _, key in ipairs(messages) do
        assert(addon.L_deDE[key] ~= nil, "Missing deDE: " .. key)
        assert(addon.L_enUS[key] ~= nil, "Missing enUS: " .. key)
    end
end)

-- ============================================================================
-- Tests: Locale Detection
-- ============================================================================

test:Section("Locale Detection")

test("Active locale accessible", function(assert)
    local locale = addon.L.activeLocale
    assert(locale ~= nil, "Active locale should be set")
    assert(locale == "deDE" or locale == "enUS" or locale == "enGB", 
           "Locale should be valid")
end)

test("Locale tables properly loaded", function(assert)
    assert(addon.L_deDE ~= nil, "German locale should load")
    assert(addon.L_enUS ~= nil, "English locale should load")
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

local results = test:Run()

-- Print summary
print("\n" .. string.rep("=", 70))
print("PHASE 10: LOCALIZATION TESTS - SUMMARY")
print(string.rep("=", 70))
print(string.format("Total Tests: %d", results.total))
print(string.format("Passed: %d", results.passed))
print(string.format("Failed: %d", results.failed))
print(string.format("Pass Rate: %.1f%%", (results.passed / results.total) * 100))
print(string.rep("=", 70) .. "\n")

-- Return results for addon system
return results
