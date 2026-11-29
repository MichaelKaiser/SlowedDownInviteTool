#!/usr/bin/env lua
-- SlowedDownInviteTool - Master Test Runner
-- Runs all unit tests for Phase 2

local function RunTests()
    print("\n")
    print("╔══════════════════════════════════════════════════════════╗")
    print("║      SlowedDownInviteTool - Unit Test Suite              ║")
    print("║                    Phase 2 Utilities                     ║")
    print("╚══════════════════════════════════════════════════════════╝")
    
    -- Add current directory to Lua path
    package.path = package.path .. ";?/init.lua;?.lua"
    
    -- Create minimal mock for WoW globals
    _G.GetTime = function() return os.time() / 1000 end
    _G.C_Timer = {
        After = function(delay, func)
            -- In tests, execute immediately
            func()
        end
    }
    
    local testResults = {}
    
    -- Run JSON tests
    print("\n▶ Running JSON Parser Tests...\n")
    local jsonSuccess, jsonErr = pcall(require, "tests.test_json")
    if not jsonSuccess then
        print("✗ JSON tests failed to load: " .. tostring(jsonErr))
        testResults.json = false
    else
        testResults.json = true
    end
    
    -- Run TableUtils tests
    print("\n▶ Running Table Utils Tests...\n")
    local tableSuccess, tableErr = pcall(require, "tests.test_table_utils")
    if not tableSuccess then
        print("✗ TableUtils tests failed to load: " .. tostring(tableErr))
        testResults.table = false
    else
        testResults.table = true
    end
    
    -- Run Validator tests
    print("\n▶ Running Validator Tests...\n")
    local validatorSuccess, validatorErr = pcall(require, "tests.test_validator")
    if not validatorSuccess then
        print("✗ Validator tests failed to load: " .. tostring(validatorErr))
        testResults.validator = false
    else
        testResults.validator = true
    end
    
    -- Summary
    print("\n╔══════════════════════════════════════════════════════════╗")
    print("║                    Test Summary                           ║")
    print("╚══════════════════════════════════════════════════════════╝")
    
    local allPassed = true
    for name, passed in pairs(testResults) do
        local status = passed and "✓ PASS" or "✗ FAIL"
        print(string.format("%-20s %s", name, status))
        if not passed then allPassed = false end
    end
    
    if allPassed then
        print("\n✓ All test suites passed!\n")
        return 0
    else
        print("\n✗ Some test suites failed!\n")
        return 1
    end
end

-- Run tests if executed directly
if arg and arg[0] then
    os.exit(RunTests())
else
    RunTests()
end
