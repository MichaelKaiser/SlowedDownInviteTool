-- SlowedDownInviteTool - Phase 10: Localization Tests
-- Tests for enUS/deDE completeness, locale lookup, formatting and pluralization

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local AssertEqual = framework.AssertEqual
local AssertNotEqual = framework.AssertNotEqual
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

helpers.InstallWoWMocks()
local addon = helpers.Load("src.utils.localization_helper")

local L = addon.L
local enUS = addon.L_enUS
local deDE = addon.L_deDE
local helper = addon.LocalizationHelper

local function ResetLocale()
    helpers.SetLocale("enUS")
end

local function SortedKeys(strings)
    local keys = {}
    for key in pairs(strings) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

-- The TOC lists every source file, so it doubles as the file list for the key scan.
local function ReadSourceFiles()
    local toc = assert(io.open("SlowedDownInviteTool.toc", "r"))
    local files = {}
    
    for line in toc:lines() do
        local path = line:match("^(src/[%w_/]+%.lua)%s*$")
        if path and not path:find("^src/locales/") then
            local file = assert(io.open(path, "r"), "cannot open " .. path)
            files[path] = file:read("*a")
            file:close()
        end
    end
    toc:close()
    return files
end

-- Collects every localization key referenced from the source files: L.KEY, L["KEY"], L("KEY") and
-- the key arguments of the localization helper functions.
local function CollectUsedKeys()
    local used = {}
    
    local function add(key, path)
        used[key] = used[key] or path
    end
    
    for path, content in pairs(ReadSourceFiles()) do
        for key in content:gmatch("%f[%w_]L%.([A-Z][A-Z0-9_]*)%f[^%w_]") do add(key, path) end
        for key in content:gmatch("%f[%w_]L%[%s*[\"']([^\"']+)[\"']%s*%]") do add(key, path) end
        for key in content:gmatch("%f[%w_]L%(%s*[\"']([A-Z][A-Z0-9_]*)[\"']%s*%)") do add(key, path) end
        for key in content:gmatch("FormatLocale%(%s*[\"']([^\"']+)[\"']") do add(key, path) end
        for key in content:gmatch("LocalizeFormat%(%s*[\"']([^\"']+)[\"']") do add(key, path) end
        
        for arguments in content:gmatch("FormatCount%w*%(([^)]*)%)") do
            for key in arguments:gmatch("[\"']([A-Z][A-Z0-9_]*)[\"']") do add(key, path) end
        end
        for arguments in content:gmatch("GetPlural%(([^)]*)%)") do
            for key in arguments:gmatch("[\"']([A-Z][A-Z0-9_]*)[\"']") do add(key, path) end
        end
    end
    return used
end

local function FormatSpecifiers(text)
    local specifiers = {}
    for specifier in text:gsub("%%%%", ""):gmatch("%%[%-%d%.]*[sdfgxXc]") do
        table.insert(specifiers, specifier)
    end
    return table.concat(specifiers, " ")
end

-- ============================================================================
-- Locale tables
-- ============================================================================

TestRunner:Describe("Locale tables", function(it, suite)
    suite.beforeEach = ResetLocale
    
    it("loads the enUS and deDE tables", function()
        AssertNotNil(enUS)
        AssertNotNil(deDE)
        AssertEqual(enUS.ADDON_NAME, "SlowedDownInviteTool")
        AssertEqual(deDE.ADDON_NAME, "SlowedDownInviteTool")
        AssertEqual(enUS.WINDOW_TITLE, "InviteList")
        AssertEqual(deDE.WINDOW_TITLE, "InviteList")
    end)
    
    it("has the same keys in enUS and deDE", function()
        for _, key in ipairs(SortedKeys(deDE)) do
            AssertNotNil(enUS[key], "Missing enUS key: " .. key)
        end
        for _, key in ipairs(SortedKeys(enUS)) do
            AssertNotNil(deDE[key], "Missing deDE key: " .. key)
        end
    end)
    
    it("only contains non-empty strings", function()
        for _, strings in ipairs({ enUS, deDE }) do
            for _, key in ipairs(SortedKeys(strings)) do
                AssertEqual(type(strings[key]), "string", key)
                AssertTrue(strings[key] ~= "", key .. " is empty")
            end
        end
    end)
    
    it("uses the same format specifiers in both languages", function()
        for _, key in ipairs(SortedKeys(enUS)) do
            AssertEqual(FormatSpecifiers(deDE[key]), FormatSpecifiers(enUS[key]), key)
        end
    end)
    
    it("actually translates the German texts", function()
        for _, key in ipairs({ "BUTTON_INVITE", "CATEGORY_ACTIVE", "CATEGORY_LATE", "ROLE_HEAL",
                               "ERROR_NO_DATA", "CONFIG_WINDOW_WIDTH", "SLASH_CONFIG" }) do
            AssertNotEqual(deDE[key], enUS[key], key)
        end
    end)
    
    it("covers the UI texts", function()
        for _, key in ipairs({
            "BUTTON_IMPORT", "BUTTON_INVITE", "BUTTON_MINIMIZE", "BUTTON_CLOSE",
            "CATEGORY_ACTIVE", "CATEGORY_BANK", "CATEGORY_LATE",
            "ROLE_TANK", "ROLE_HEAL", "ROLE_DPS",
            "ERROR_NOT_LEADER", "ERROR_NO_DATA", "ERROR_GUILD_NOT_FOUND",
            "INFO_NO_MEMBERS", "INFO_NO_GUILD_MEMBERS",
            "MINIMAP_BUTTON_HINT", "WINDOW_MINIMIZE_HINT", "WINDOW_CLOSE_HINT",
            "CHECKBOX_UNCHECKED_HINT", "CHECKBOX_CHECKED_HINT", "CHECKBOX_LOCKED_HINT",
            "FEEDBACK_IMPORT_OK", "FEEDBACK_IMPORT_FAIL", "FEEDBACK_INVITE_OK", "FEEDBACK_INVITE_FAIL",
        }) do
            AssertNotNil(enUS[key], "Missing enUS: " .. key)
            AssertNotNil(deDE[key], "Missing deDE: " .. key)
        end
    end)
    
    it("covers the configuration options of the spec", function()
        for _, key in ipairs({
            "CONFIG_MINIMAP_BUTTON", "CONFIG_WINDOW_WIDTH", "CONFIG_WINDOW_HEIGHT",
            "CONFIG_BORDER_WIDTH", "CONFIG_BACKGROUND_COLOR", "CONFIG_FONT", "CONFIG_FONT_SIZE",
            "CONFIG_DESC_MINIMAP_BUTTON", "CONFIG_DESC_WINDOW_WIDTH", "CONFIG_DESC_WINDOW_HEIGHT",
            "CONFIG_DESC_BORDER_WIDTH", "CONFIG_DESC_BACKGROUND_COLOR", "CONFIG_DESC_FONT",
        }) do
            AssertNotNil(enUS[key], "Missing enUS: " .. key)
            AssertNotNil(deDE[key], "Missing deDE: " .. key)
        end
    end)
    
    it("covers the validation messages", function()
        for _, key in ipairs({
            "VALIDATION_MISSING_EVENT", "VALIDATION_MISSING_MEMBERS", "VALIDATION_INVALID_ROLE",
            "VALIDATION_INVALID_STATUS", "VALIDATION_MISSING_DISCORD", "VALIDATION_MISSING_ROLE",
        }) do
            AssertNotNil(enUS[key], "Missing enUS: " .. key)
            AssertNotNil(deDE[key], "Missing deDE: " .. key)
        end
    end)
    
    it("defines every key that the source code uses", function()
        local used = CollectUsedKeys()
        
        AssertNotNil(used.IMPORT_EMPTY, "key scan found nothing in import_dialog.lua")
        AssertNotNil(used.CONFIG_WINDOW_WIDTH, "key scan found nothing in config_ui.lua")
        
        local missing = {}
        for key, path in pairs(used) do
            if enUS[key] == nil then table.insert(missing, key .. " (enUS, " .. path .. ")") end
            if deDE[key] == nil then table.insert(missing, key .. " (deDE, " .. path .. ")") end
        end
        table.sort(missing)
        AssertEqual(#missing, 0, "undefined localization keys: " .. table.concat(missing, ", "))
    end)
end)

-- ============================================================================
-- Locale lookup
-- ============================================================================

TestRunner:Describe("Locale lookup", function(it, suite)
    suite.beforeEach = ResetLocale
    
    it("resolves keys in the active locale", function()
        AssertEqual(L.BUTTON_INVITE, "Invite")
        
        helpers.SetLocale("deDE")
        AssertEqual(L.BUTTON_INVITE, "Einladen")
        AssertEqual(L.CATEGORY_LATE, deDE.CATEGORY_LATE)
    end)
    
    it("falls back to English for other locales", function()
        for _, locale in ipairs({ "enGB", "frFR", "zhCN" }) do
            helpers.SetLocale(locale)
            AssertEqual(L.BUTTON_INVITE, "Invite", locale)
        end
    end)
    
    it("returns the key itself for unknown keys", function()
        AssertEqual(L.THIS_KEY_DOES_NOT_EXIST, "THIS_KEY_DOES_NOT_EXIST")
        AssertEqual(L["Another Missing"], "Another Missing")
    end)
    
    it("can be called like a function", function()
        AssertEqual(L("BUTTON_IMPORT"), "Import")
        helpers.SetLocale("deDE")
        AssertEqual(L("BUTTON_CANCEL"), "Abbrechen")
        AssertEqual(L("UNKNOWN"), "UNKNOWN")
    end)
    
    it("is independent of the load order of the locale files", function()
        -- locale.lua is loaded before enUS.lua/deDE.lua, yet lookups already return real texts
        AssertEqual(L.ROLE_HEAL, "Healer")
        helpers.SetLocale("deDE")
        AssertEqual(L.ROLE_HEAL, "Heiler")
    end)
    
    it("exposes the active locale and the global table", function()
        AssertEqual(L.activeLocale, "enUS")
        AssertEqual(_G.SlowedDownInviteTool_L, L)
    end)
end)

-- ============================================================================
-- Number formatting
-- ============================================================================

TestRunner:Describe("Number formatting", function(it, suite)
    suite.beforeEach = ResetLocale
    
    it("uses a dot as thousands separator in German", function()
        helpers.SetLocale("deDE")
        AssertEqual(helper.FormatNumber(1000), "1.000")
        AssertEqual(helper.FormatNumber(1234567), "1.234.567")
        AssertEqual(helper.FormatNumber(999), "999")
        AssertEqual(helper.FormatNumber(100000), "100.000")
    end)
    
    it("uses a comma as thousands separator in English", function()
        AssertEqual(helper.FormatNumber(1000), "1,000")
        AssertEqual(helper.FormatNumber(1234567), "1,234,567")
        AssertEqual(helper.FormatNumber(999), "999")
        AssertEqual(helper.FormatNumber(100000), "100,000")
    end)
    
    it("formats decimals per locale", function()
        AssertEqual(helper.FormatNumber(1234.5, true), "1,234.50")
        helpers.SetLocale("deDE")
        AssertEqual(helper.FormatNumber(1234.5, true), "1.234,50")
    end)
    
    it("handles small, zero and negative numbers", function()
        AssertEqual(helper.FormatNumber(0), "0")
        AssertEqual(helper.FormatNumber(1), "1")
        AssertEqual(helper.FormatNumber(100), "100")
        AssertEqual(helper.FormatNumber(-5), "-5")
        AssertEqual(helper.FormatNumber(-1500), "-1,500")
        AssertEqual(helper.FormatNumber(-0.2), "0")
    end)
    
    it("treats missing and invalid input as zero", function()
        AssertEqual(helper.FormatNumber(nil), "0")
        AssertEqual(helper.FormatNumber("abc"), "0")
        AssertEqual(helper.FormatNumber("2500"), "2,500")
    end)
    
    it("is shared with the locale table", function()
        helpers.SetLocale("deDE")
        AssertEqual(L.FormatNumber(1500), "1.500")
    end)
end)

-- ============================================================================
-- Pluralization
-- ============================================================================

TestRunner:Describe("Pluralization", function(it, suite)
    suite.beforeEach = ResetLocale
    
    it("distinguishes singular and plural", function()
        AssertEqual(helper.GetPluralForm(1), 1)
        AssertEqual(helper.GetPluralForm(0), 2)
        AssertEqual(helper.GetPluralForm(2), 2)
        AssertEqual(helper.GetPluralForm(100), 2)
        AssertEqual(helper.GetPluralForm("1"), 1)
    end)
    
    it("formats counts with English nouns", function()
        AssertEqual(helper.FormatCountWithNoun(1, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "1 member")
        AssertEqual(helper.FormatCountWithNoun(2, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "2 members")
        AssertEqual(helper.FormatCountWithNoun(0, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "0 members")
        AssertEqual(helper.FormatCountWithNoun(1000, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "1,000 members")
    end)
    
    it("formats counts with German nouns", function()
        helpers.SetLocale("deDE")
        AssertEqual(helper.FormatCountWithNoun(1, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "1 Mitglied")
        AssertEqual(helper.FormatCountWithNoun(2, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "2 Mitglieder")
        AssertEqual(helper.FormatCountWithNoun(1000, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "1.000 Mitglieder")
    end)
    
    it("tolerates a missing count", function()
        AssertEqual(helper.FormatCountWithNoun(nil, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "0 members")
    end)
    
    it("returns the noun alone", function()
        AssertEqual(helper.GetPlural("MEMBER_SINGULAR", "MEMBER_PLURAL", 1), "member")
        AssertEqual(helper.GetPlural("MEMBER_SINGULAR", "MEMBER_PLURAL", 2), "members")
        helpers.SetLocale("deDE")
        AssertEqual(helper.GetPlural("MEMBER_SINGULAR", "MEMBER_PLURAL", 1), "Mitglied")
        AssertEqual(helper.GetPlural("MEMBER_SINGULAR", "MEMBER_PLURAL", 5), "Mitglieder")
    end)
    
    it("provides the same rules on the locale table", function()
        AssertEqual(L.FormatCount(3, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "3 members")
        AssertEqual(L.FormatCount(1, "MEMBER_SINGULAR", "MEMBER_PLURAL"), "1 member")
        AssertEqual(L.Pluralize("a", "b", 1), "a")
        AssertEqual(L.Pluralize("a", "b", 0), "b")
    end)
    
    it("has singular and plural texts for every counted noun", function()
        for _, noun in ipairs({ "MEMBER", "CHARACTER", "CATEGORY", "INVITATION" }) do
            AssertNotNil(enUS[noun .. "_SINGULAR"], noun)
            AssertNotNil(enUS[noun .. "_PLURAL"], noun)
            AssertNotNil(deDE[noun .. "_SINGULAR"], noun)
            AssertNotNil(deDE[noun .. "_PLURAL"], noun)
        end
    end)
end)

-- ============================================================================
-- String helpers
-- ============================================================================

TestRunner:Describe("String formatting", function(it, suite)
    suite.beforeEach = ResetLocale
    
    it("formats localized templates", function()
        AssertEqual(helper.FormatLocale("INVITE_SUCCESS", 5), "Invited 5 member(s) to the group")
        helpers.SetLocale("deDE")
        AssertEqual(helper.FormatLocale("INVITE_SUCCESS", 5), "5 Mitglied(er) wurden eingeladen")
        AssertEqual(helper.FormatLocale("INVITE_PARTIAL_SUCCESS", 3, 5), "3 von 5 Mitgliedern eingeladen")
    end)
    
    it("returns texts without placeholders unchanged", function()
        AssertEqual(helper.FormatLocale("BUTTON_IMPORT"), "Import")
        AssertEqual(L.LocalizeFormat("BUTTON_IMPORT"), "Import")
    end)
    
    it("returns unknown keys as they are", function()
        AssertEqual(helper.FormatLocale("NONEXISTENT_KEY"), "NONEXISTENT_KEY")
        AssertEqual(L.LocalizeFormat("NONEXISTENT_KEY"), "NONEXISTENT_KEY")
    end)
    
    it("formats through the locale table", function()
        AssertEqual(L.LocalizeFormat("IMPORT_ERROR", "bad"), "Error importing data: bad")
        helpers.SetLocale("deDE")
        AssertEqual(L.LocalizeFormat("IMPORT_ERROR", "kaputt"), "Fehler beim Import: kaputt")
    end)
    
    it("capitalizes the first letter", function()
        AssertEqual(helper.Capitalize("hello"), "Hello")
        AssertEqual(helper.Capitalize("Hello"), "Hello")
        AssertEqual(helper.Capitalize(""), "")
        AssertEqual(helper.Capitalize(nil), "")
    end)
    
    it("splits camel case", function()
        AssertEqual(helper.UnCamelCase("charName"), "Char Name")
        AssertEqual(helper.UnCamelCase("name"), "Name")
        AssertEqual(helper.UnCamelCase(nil), "")
    end)
    
    it("trims whitespace", function()
        AssertEqual(helper.Trim("  hello  "), "hello")
        AssertEqual(helper.Trim("test"), "test")
        AssertEqual(helper.Trim("   "), "")
        AssertEqual(helper.Trim(nil), "")
    end)
    
    it("truncates long strings with an ellipsis", function()
        AssertEqual(helper.Truncate("Hello World", 5), "He...")
        AssertEqual(helper.Truncate("Hi", 5), "Hi")
        AssertEqual(helper.Truncate("Exact", 5), "Exact")
        AssertEqual(helper.Truncate(nil, 5), "")
    end)
    
    it("escapes quotes and backslashes", function()
        AssertEqual(L.EscapeString('say "hi"'), 'say \\"hi\\"')
        AssertEqual(L.EscapeString("a\\b"), "a\\\\b")
    end)
end)

-- ============================================================================
-- Durations and percentages
-- ============================================================================

TestRunner:Describe("Duration and percentage formatting", function(it, suite)
    suite.beforeEach = ResetLocale
    
    it("formats durations", function()
        AssertEqual(helper.FormatDuration(3600), "1h")
        AssertEqual(helper.FormatDuration(120), "2m")
        AssertEqual(helper.FormatDuration(59), "59s")
        AssertEqual(helper.FormatDuration(5445), "1h 30m 45s")
        AssertEqual(helper.FormatDuration(90.5), "1m 30s")
        AssertEqual(helper.FormatDuration(0), "0s")
    end)
    
    it("treats invalid durations as zero", function()
        AssertEqual(helper.FormatDuration(nil), "0s")
        AssertEqual(helper.FormatDuration(-5), "0s")
    end)
    
    it("formats percentages per locale", function()
        AssertEqual(helper.FormatPercent(50.5, 1), "50.5%")
        AssertEqual(helper.FormatPercent(50), "50%")
        AssertEqual(helper.FormatPercent(nil), "0%")
        
        helpers.SetLocale("deDE")
        AssertEqual(helper.FormatPercent(50.5, 1), "50,5%")
    end)
end)

ResetLocale()
TestRunner:Run()
