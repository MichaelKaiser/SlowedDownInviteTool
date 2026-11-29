-- SlowedDownInviteTool - Validator Unit Tests
-- Tests for src/utils/validator.lua

local testFramework = require("tests.test_framework")
local TestRunner = testFramework.TestRunner
local AssertEqual = testFramework.AssertEqual
local AssertTrue = testFramework.AssertTrue
local AssertFalse = testFramework.AssertFalse

-- Mock WoW globals
_G.GetTime = function() return 0 end
_G.C_Timer = { After = function() end }

-- Load modules (the module exports { Validator = ..., WoWValidators = ... })
local validatorModule = require("src.utils.validator")
local Validator = validatorModule.Validator
local WoWValidators = validatorModule.WoWValidators

-- ============================================================================
-- Basic Validator Tests (ValidateField)
-- ============================================================================

TestRunner:Describe("Validator - Basic Validation", function(it)
    
    it("should validate string fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateField("test", "value", {type = "string"}))
        AssertFalse(validator:ValidateField(123, "value", {type = "string"}))
        AssertEqual(#validator.errors, 1)
    end)
    
    it("should validate string constraints", function()
        local validator = Validator:new()
        AssertFalse(validator:ValidateField("", "v", {type = "string", minLength = 1}))
        AssertFalse(validator:ValidateField("abcdef", "v", {type = "string", maxLength = 3}))
        AssertFalse(validator:ValidateField("abc", "v", {type = "string", pattern = "^%d+$"}))
        AssertFalse(validator:ValidateField("x", "v", {type = "string", enum = {"a", "b"}}))
        AssertTrue(validator:ValidateField("a", "v", {type = "string", enum = {"a", "b"}}))
        AssertEqual(#validator.errors, 4)
    end)
    
    it("should validate number fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateField(42, "n", {type = "number"}))
        AssertTrue(validator:ValidateField(3.14, "n", {type = "number"}))
        AssertFalse(validator:ValidateField("123", "n", {type = "number"}))
        AssertFalse(validator:ValidateField(5, "n", {type = "number", min = 10}))
        AssertFalse(validator:ValidateField(50, "n", {type = "number", max = 10}))
        AssertFalse(validator:ValidateField(1.5, "n", {type = "number", integer = true}))
    end)
    
    it("should validate boolean fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateField(true, "b", {type = "boolean"}))
        AssertTrue(validator:ValidateField(false, "b", {type = "boolean"}))
        AssertFalse(validator:ValidateField(1, "b", {type = "boolean"}))
    end)
    
    it("should validate table/object fields", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateField({}, "t", {type = "table"}))
        AssertTrue(validator:ValidateField({a = 1}, "t", {type = "table"}))
        AssertFalse(validator:ValidateField("not a table", "t", {type = "table"}))
        AssertFalse(validator:ValidateField({1, 2, 3}, "t", {type = "table", maxLength = 2}))
    end)
    
    it("should require non-nil values unless optional", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateField(nil, "v", {type = "string", optional = true}))
        AssertFalse(validator:ValidateField(nil, "v", {type = "string"}))
        AssertEqual(#validator.errors, 1)
    end)
end)

-- ============================================================================
-- Object Validation Tests
-- ============================================================================

TestRunner:Describe("Validator - Object Validation", function(it)
    
    it("should validate simple object", function()
        local validator = Validator:new()
        local schema = {
            name = {type = "string"},
            age = {type = "number"},
        }
        
        AssertTrue(validator:ValidateObject({name = "John", age = 30}, schema))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should report missing required fields", function()
        local validator = Validator:new()
        local schema = {
            name = {type = "string"},
            age = {type = "number"},
        }
        
        AssertFalse(validator:ValidateObject({name = "John"}, schema))
        AssertEqual(#validator.errors, 1)
        AssertTrue(string.find(validator.errors[1], "age", 1, true) ~= nil)
    end)
    
    it("should reject nil and non-table objects", function()
        local validator = Validator:new()
        AssertFalse(validator:ValidateObject(nil, {}))
        AssertFalse(validator:ValidateObject("text", {}))
        AssertEqual(#validator.errors, 2)
    end)
    
    it("should validate nested objects", function()
        local validator = Validator:new()
        local schema = {
            name = {type = "string"},
            address = {
                type = "table",
                properties = {
                    street = {type = "string"},
                    city = {type = "string"},
                }
            }
        }
        
        AssertTrue(validator:ValidateObject({
            name = "John",
            address = {street = "Main St", city = "NYC"}
        }, schema))
        
        AssertFalse(validator:ValidateObject({
            name = "John",
            address = {street = "Main St"}
        }, schema))
        AssertTrue(string.find(validator.errors[1], "address.city", 1, true) ~= nil)
    end)
    
    it("should allow optional fields", function()
        local validator = Validator:new()
        local schema = {
            name = {type = "string"},
            note = {type = "string", optional = true},
        }
        
        AssertTrue(validator:ValidateObject({name = "John"}, schema))
    end)
end)

-- ============================================================================
-- Array Validation Tests
-- ============================================================================

TestRunner:Describe("Validator - Array Validation", function(it)
    local function listSchema(itemType)
        return {list = {type = "table", items = {type = itemType}}}
    end
    
    it("should validate array of strings", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateObject({list = {"hello", "world", "test"}}, listSchema("string")))
    end)
    
    it("should validate array of numbers", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateObject({list = {1, 2, 3, 4, 5}}, listSchema("number")))
    end)
    
    it("should report invalid array items", function()
        local validator = Validator:new()
        AssertFalse(validator:ValidateObject({list = {1, "not a number", 3}}, listSchema("number")))
        AssertEqual(#validator.errors, 1)
        AssertTrue(string.find(validator.errors[1], "list[2]", 1, true) ~= nil)
    end)
    
    it("should allow empty arrays", function()
        local validator = Validator:new()
        AssertTrue(validator:ValidateObject({list = {}}, listSchema("string")))
    end)
end)

-- ============================================================================
-- WoW-Specific Validator Tests
-- ============================================================================

TestRunner:Describe("Validator - WoW Specific", function(it)
    
    it("should validate role values", function()
        AssertTrue(WoWValidators:ValidateRole("Tank"))
        AssertTrue(WoWValidators:ValidateRole("Heal"))
        AssertTrue(WoWValidators:ValidateRole("DD"))
        AssertTrue(WoWValidators:ValidateRole("DPS"))  -- alias for DD
        AssertFalse(WoWValidators:ValidateRole("Invalid"))
        AssertFalse(WoWValidators:ValidateRole(nil))
    end)
    
    it("should validate status values", function()
        AssertTrue(WoWValidators:ValidateStatus("active"))
        AssertTrue(WoWValidators:ValidateStatus("bank"))
        AssertTrue(WoWValidators:ValidateStatus("late"))
        AssertFalse(WoWValidators:ValidateStatus("invalid"))
    end)
    
    it("should validate Discord ID format", function()
        AssertTrue(WoWValidators:ValidateDiscordId("231797826022146048"))
        AssertFalse(WoWValidators:ValidateDiscordId("not-a-number"))
        AssertFalse(WoWValidators:ValidateDiscordId("123"))
        AssertFalse(WoWValidators:ValidateDiscordId(""))
        AssertFalse(WoWValidators:ValidateDiscordId(231797826022146048))
        AssertFalse(WoWValidators:ValidateDiscordId(nil))
    end)
end)

-- ============================================================================
-- WoWValidators Tests
-- ============================================================================

TestRunner:Describe("Validator - WoWValidators", function(it)
    
    local function newMember(overrides)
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
        }
        for key, value in pairs(overrides or {}) do
            member[key] = value
        end
        return member
    end
    
    it("should validate event object", function()
        local validator = Validator:new()
        local event = {
            name = "Raid",
            instance = "Molten Core"
        }
        
        AssertTrue(WoWValidators:ValidateEventObject(event, validator))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should reject event without name or instance", function()
        local validator = Validator:new()
        AssertFalse(WoWValidators:ValidateEventObject({name = "Raid"}, validator))
        AssertFalse(WoWValidators:ValidateEventObject({instance = "MC", name = ""}, validator))
        AssertEqual(#validator.errors, 2)
    end)
    
    it("should validate member object", function()
        local validator = Validator:new()
        AssertTrue(WoWValidators:ValidateMemberObject(newMember(), validator))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should validate member with null char", function()
        local validator = Validator:new()
        local member = newMember({char = nil, class = "Mage", spec = "Fire", role = "DD", note = "Some note"})
        member.char = nil
        
        AssertTrue(WoWValidators:ValidateMemberObject(member, validator))
        AssertEqual(#validator.errors, 0)
    end)
    
    it("should create its own validator when none is given", function()
        AssertTrue(WoWValidators:ValidateMemberObject(newMember()))
        AssertFalse(WoWValidators:ValidateMemberObject(newMember({role = "Healer"})))
    end)
    
    it("should reject invalid role, status and Discord data", function()
        local validator = Validator:new()
        AssertFalse(WoWValidators:ValidateMemberObject(newMember({role = "Healer"}), validator))
        AssertFalse(WoWValidators:ValidateMemberObject(newMember({status = "away"}), validator))
        AssertFalse(WoWValidators:ValidateMemberObject(newMember({discord = {name = "P", id = "abc"}}), validator))
        AssertFalse(WoWValidators:ValidateMemberObject(newMember({discord = false}), validator))
        AssertFalse(WoWValidators:ValidateMemberObject(newMember({discord = {id = "231797826022146048"}}), validator))
        AssertTrue(#validator.errors >= 5)
    end)
end)

-- ============================================================================
-- Error Reporting Tests
-- ============================================================================

TestRunner:Describe("Validator - Error Reporting", function(it)
    local nameSchema = {name = {type = "string"}}
    
    it("should collect multiple errors", function()
        local validator = Validator:new()
        local schema = {
            name = {type = "string"},
            age = {type = "number"},
            active = {type = "boolean"},
        }
        
        AssertFalse(validator:ValidateObject({name = 123}, schema))
        AssertEqual(validator:GetErrorCount(), 3)
    end)
    
    it("should provide error messages", function()
        local validator = Validator:new()
        
        validator:ValidateObject({name = 123}, nameSchema)
        AssertTrue(type(validator:GetErrors()[1]) == "string")
        AssertTrue(string.find(validator:GetErrorsSummary(), "root.name", 1, true) ~= nil)
        AssertEqual(Validator:new():GetErrorsSummary(), "Valid")
    end)
    
    it("should clear errors between validations", function()
        local validator = Validator:new()
        
        AssertFalse(validator:ValidateObject({name = 123}, nameSchema))
        AssertTrue(#validator.errors > 0)
        
        validator:ClearErrors()
        AssertEqual(#validator.errors, 0)
        
        AssertTrue(validator:ValidateObject({name = "John"}, nameSchema))
    end)
    
    it("should keep errors separate per validator instance", function()
        local first, second = Validator:new(), Validator:new()
        first:ValidateObject({name = 1}, nameSchema)
        AssertEqual(#second.errors, 0)
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
