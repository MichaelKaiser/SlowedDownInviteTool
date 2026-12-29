#!/usr/bin/env lua
-- SlowedDownInviteTool - Phase 4 Test Runner

local function RunTests()
    print("\n")
    print("╔══════════════════════════════════════════════════════════╗")
    print("║    SlowedDownInviteTool - Phase 4 Table System Tests     ║")
    print("╚══════════════════════════════════════════════════════════╝")
    
    -- Add current directory to Lua path
    package.path = package.path .. ";?/init.lua;?.lua;tests/?.lua"
    
    -- Create minimal mock for WoW globals
    _G.GetTime = function() return os.time() / 1000 end
    _G.GetUnitName = function() return "PlayerName" end
    _G.GetRealmName = function() return "RealmName" end
    _G.print = print  -- Use Lua print
    
    _G.C_Timer = {
        After = function(delay, func)
            func()
        end
    }
    
    -- Create addon namespace
    _G.SlowedDownInviteTool = {
        core = {},
        ui = {},
        utils = {},
        log = {
            debug = function(msg, ...) print("[DEBUG] " .. string.format(msg, ...)) end,
            info = function(msg, ...) print("[INFO] " .. string.format(msg, ...)) end,
            warn = function(msg, ...) print("[WARN] " .. string.format(msg, ...)) end,
            error = function(msg, ...) print("[ERROR] " .. string.format(msg, ...)) end,
        }
    }
    
    local addon = _G.SlowedDownInviteTool
    
    -- Load UI styles first
    print("▶ Loading UI Styles...\n")
    local stylesSuccess, stylesErr = pcall(function()
        require("src.ui.styles")
    end)
    
    if not stylesSuccess then
        print("✗ Failed to load styles: " .. tostring(stylesErr))
        return false
    end
    
    -- Load CategoryRow
    print("▶ Loading CategoryRow component...\n")
    local catRowSuccess, catRowErr = pcall(function()
        require("src.modules.invite.category_row")
    end)
    
    if not catRowSuccess then
        print("✗ Failed to load CategoryRow: " .. tostring(catRowErr))
        return false
    end
    
    -- Load CharacterRow
    print("▶ Loading CharacterRow component...\n")
    local charRowSuccess, charRowErr = pcall(function()
        require("src.modules.invite.character_row")
    end)
    
    if not charRowSuccess then
        print("✗ Failed to load CharacterRow: " .. tostring(charRowErr))
        return false
    end
    
    -- Load TableContainer
    print("▶ Loading TableContainer component...\n")
    local tableContainerSuccess, tableContainerErr = pcall(function()
        require("src.modules.invite.table_container")
    end)
    
    if not tableContainerSuccess then
        print("✗ Failed to load TableContainer: " .. tostring(tableContainerErr))
        return false
    end
    
    -- Run Phase 4 tests
    print("\n▶ Running Table System Tests...\n")
    local testSuccess, testErr = pcall(function()
        require("tests.test_phase4_table")
    end)
    
    if not testSuccess then
        print("✗ Phase 4 tests failed: " .. tostring(testErr))
        return false
    end
    
    return true
end

-- Run tests
local success = RunTests()

print("\n" .. string.rep("=", 70))
if success then
    print("✓ All Phase 4 tests completed successfully!")
else
    print("✗ Phase 4 tests encountered errors")
end
print(string.rep("=", 70) .. "\n")

os.exit(success and 0 or 1)
