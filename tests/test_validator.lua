-- SlowedDownInviteTool - Validator Unit Tests
-- Tests for src/utils/validator.lua

local testFramework = require("tests.test_framework")
local TestRunner = testFramework.TestRunner
local Assert = testFramework.Assert
local AssertEqual = testFramework.AssertEqual
local AssertNil = testFramework.AssertNil
local AssertNotNil = testFramework.AssertNotNil
local AssertTrue = testFramework.AssertTrue
local AssertFalse = testFramework.AssertFalse

-- Mock WoW globals
_G.GetTime = function() return 0 end
_G.C_Timer = { After = function() end }

-- Load modules
local Validator = require("src.utils.validator")

-- ============================================================================
-- Basic Validator Tests
-- ============================================================================

TestRunner:Describe("Validator - Basic Validation", function(it)
    
    it("should validate string fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateString("test", "value"))
        AssertFalse(validator:ValidateString("test", 123))
        AssertFalse(validator:ValidateString("test", nil))
    end)
    
    it("should validate number fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateNumber("test", 42))
        AssertTrue(validator:ValidateNumber("test", 3.14))
        AssertFalse(validator:ValidateNumber("test", "123"))
        AssertFalse(validator:ValidateNumber("test", nil))
    end)
    
    it("should validate boolean fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateBoolean("test", true))
        AssertTrue(validator:ValidateBoolean("test", false))
        AssertFalse(validator:ValidateBoolean("test", 1))
        AssertFalse(validator:ValidateBoolean("test", nil))
    end)
    
    it("should validate table/object fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateTable("test", {}))
        AssertTrue(validator:ValidateTable("test", {a = 1}))
        AssertFalse(validator:ValidateTable("test", "not a table"))
        AssertFalse(validator:ValidateTable("test", nil))
    end)
    
    it("should allow nil values when optional", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateString("test", nil, true))
        AssertFalse(validator:ValidateString("test", nil, false))
    end)
end)

-- ============================================================================
-- Object Validation Tests
-- ============================================================================

TestRunner:Describe("Validator - Object Validation", function(it)
    
    it("should validate simple object", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
            {name = "age", type = "number"},
        }
        local obj = {name = "John", age = 30}
        
        AssertTrue(validator:ValidateObject(obj, schema))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should report missing required fields", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
            {name = "age", type = "number"},
        }
        local obj = {name = "John"}
        
        AssertFalse(validator:ValidateObject(obj, schema))
        AssertNotNil(validator.errors[1])
    end)
    
    it("should validate nested objects", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
            {
                name = "address",
                type = "table",
                schema = {
                    {name = "street", type = "string"},
                    {name = "city", type = "string"},
                }
            }
        }
        local obj = {
            name = "John",
            address = {
                street = "Main St",
                city = "NYC"
            }
        }
        
        AssertTrue(validator:ValidateObject(obj, schema))
    end)
    
    it("should allow optional fields", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
            {name = "note", type = "string", optional = true},
        }
        local obj = {name = "John"}
        
        AssertTrue(validator:ValidateObject(obj, schema))
    end)
end)

-- ============================================================================
-- Array Validation Tests
-- ============================================================================

TestRunner:Describe("Validator - Array Validation", function(it)
    
    it("should validate array of strings", function()
        local validator = Validator:new()
        local arr = {"hello", "world", "test"}
        
        AssertTrue(validator:ValidateArray(arr, "string"))
    end)
    
    it("should validate array of numbers", function()
        local validator = Validator:new()
        local arr = {1, 2, 3, 4, 5}
        
        AssertTrue(validator:ValidateArray(arr, "number"))
    end)
    
    it("should report invalid array items", function()
        local validator = Validator:new()
        local arr = {1, "not a number", 3}
        
        AssertFalse(validator:ValidateArray(arr, "number"))
        AssertNotNil(validator.errors[1])
    end)
    
    it("should allow empty arrays", function()
        local validator = Validator:new()
        local arr = {}
        
        AssertTrue(validator:ValidateArray(arr, "string"))
    end)
end)

-- ============================================================================
-- WoW-Specific Validator Tests
-- ============================================================================

TestRunner:Describe("Validator - WoW Specific", function(it)
    
    it("should validate role values", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateRole("Tank"))
        AssertTrue(validator:ValidateRole("Heal"))
        AssertTrue(validator:ValidateRole("DPS"))
        AssertFalse(validator:ValidateRole("Invalid"))
    end)
    
    it("should validate status values", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateStatus("active"))
        AssertTrue(validator:ValidateStatus("bank"))
        AssertTrue(validator:ValidateStatus("late"))
        AssertFalse(validator:ValidateStatus("invalid"))
    end)
    
    it("should validate Discord ID format", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateDiscordId("231797826022146048"))
        AssertFalse(validator:ValidateDiscordId("not-a-number"))
        AssertFalse(validator:ValidateDiscordId(""))
    end)
end)

-- ============================================================================
-- WoWValidators Tests
-- ============================================================================

TestRunner:Describe("Validator - WoWValidators", function(it)
    
    it("should validate event object", function()
        local validator = Validator:new()
        local WoWValidators = require("src.utils.validator").WoWValidators
        
        local event = {
            name = "Raid",
            instance = "Molten Core"
        }
        
        AssertTrue(WoWValidators:ValidateEvent(event, validator))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should validate member object", function()
        local validator = Validator:new()
        local WoWValidators = require("src.utils.validator").WoWValidators
        
        local member = {
            char = "Warrior",
            discord = {
                name = "Player | Username",
                id = "231797826022146048"
            },
            class = "Warrior",
            spec = "Protection",
            role = "Tank",
            status = "active",
            note = nil
        }
        
        AssertTrue(WoWValidators:ValidateMember(member, validator))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should validate member with null char", function()
        local validator = Validator:new()
        local WoWValidators = require("src.utils.validator").WoWValidators
        
        local member = {
            char = nil,
            discord = {
                name = "Player | Username",
                id = "231797826022146048"
            },
            class = "Mage",
            spec = "Fire",
            role = "DPS",
            status = "active",
            note = "Some note"
        }
        
        AssertTrue(WoWValidators:ValidateMember(member, validator))
    end)
end)

-- ============================================================================
-- Error Reporting Tests
-- ============================================================================

TestRunner:Describe("Validator - Error Reporting", function(it)
    
    it("should collect multiple errors", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
            {name = "age", type = "number"},
            {name = "active", type = "boolean"},
        }
        local obj = {name = 123}  -- Wrong type, missing age and active
        
        validator:ValidateObject(obj, schema)
        AssertTrue(#validator.errors > 0)
    end)
    
    it("should provide error messages", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
        }
        local obj = {name = 123}
        
        validator:ValidateObject(obj, schema)
        AssertNotNil(validator.errors[1])
        AssertTrue(type(validator.errors[1]) == "string")
    end)
    
    it("should clear errors between validations", function()
        local validator = Validator:new()
        local schema = {
            {name = "name", type = "string"},
        }
        
        -- First validation fails
        validator:ValidateObject({name = 123}, schema)
        AssertTrue(#validator.errors > 0)
        
        -- Clear and validate success
        validator:Clear()
        AssertEqual(#validator.errors, 0)
        
        AssertTrue(validator:ValidateObject({name = "John"}, schema))
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
