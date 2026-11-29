-- SlowedDownInviteTool - Phase 2 Integration Tests
-- Tests JSON parsing with realistic event data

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
local JSON = require("src.utils.json")
local validatorModule = require("src.utils.validator")
local Validator = validatorModule.Validator
local WoWValidators = validatorModule.WoWValidators
local TableUtils = require("src.utils.table_utils")
local Schemas = require("src.utils.schemas")

-- ============================================================================
-- Integration Tests with Realistic Data
-- ============================================================================

TestRunner:Describe("Phase 2 Integration - JSON Import", function(it)
    
    it("should parse typical event export", function()
        local jsonString = [[{
            "event": {
                "name": "Dungeonrun Todesmine",
                "instance": "Die Todesmine"
            },
            "members": [
                {
                    "char": "Baturios Flitzeflink",
                    "discord": {
                        "name": "Baturios | Micha",
                        "id": "231797826022146048"
                    },
                    "class": "Shaman",
                    "spec": "Restoration",
                    "role": "Heal",
                    "status": "active",
                    "note": null
                }
            ]
        }]]
        
        local data = JSON.Decode(jsonString)
        AssertNotNil(data)
        AssertEqual(data.event.name, "Dungeonrun Todesmine")
        AssertEqual(data.event.instance, "Die Todesmine")
        AssertEqual(#data.members, 1)
        AssertEqual(data.members[1].char, "Baturios Flitzeflink")
    end)
    
    it("should parse event with null char names", function()
        local jsonString = [[{
            "event": {"name": "Raid", "instance": "MC"},
            "members": [
                {
                    "char": null,
                    "discord": {"name": "Player 1", "id": "123"},
                    "class": "Warrior",
                    "spec": "Protection",
                    "role": "Tank",
                    "status": "active",
                    "note": null
                }
            ]
        }]]
        
        local data = JSON.Decode(jsonString)
        AssertNil(data.members[1].char)
        AssertNotNil(data.members[1].discord.name)
    end)
    
    it("should parse multiple status types", function()
        local jsonString = [[{
            "event": {"name": "Raid", "instance": "MC"},
            "members": [
                {"char": "Tank1", "discord": {"name": "P1", "id": "1"}, "class": "Warrior", "spec": "Prot", "role": "Tank", "status": "active", "note": null},
                {"char": "Healer1", "discord": {"name": "P2", "id": "2"}, "class": "Priest", "spec": "Holy", "role": "Heal", "status": "bank", "note": "In bank"},
                {"char": "DPS1", "discord": {"name": "P3", "id": "3"}, "class": "Rogue", "spec": "Assassination", "role": "DPS", "status": "late", "note": "Will be late"}
            ]
        }]]
        
        local data = JSON.Decode(jsonString)
        AssertEqual(data.members[1].status, "active")
        AssertEqual(data.members[2].status, "bank")
        AssertEqual(data.members[3].status, "late")
    end)
    
    it("should round-trip complex data", function()
        local original = {
            event = {
                name = "Raid Event",
                instance = "Molten Core"
            },
            members = {
                {
                    char = "Warrior",
                    discord = {name = "Player1", id = "123"},
                    class = "Warrior",
                    spec = "Prot",
                    role = "Tank",
                    status = "active",
                    note = nil
                }
            }
        }
        
        local encoded = JSON.Encode(original)
        local decoded = JSON.Decode(encoded)
        
        AssertEqual(decoded.event.name, original.event.name)
        AssertEqual(decoded.members[1].class, original.members[1].class)
    end)
end)

-- ============================================================================
-- Validation Integration Tests
-- ============================================================================

TestRunner:Describe("Phase 2 Integration - Validation", function(it)
    
    it("should validate complete event structure", function()
        local jsonString = [[{
            "event": {"name": "Raid", "instance": "MC"},
            "members": [
                {"char": "Tank", "discord": {"name": "P1", "id": "231797826022146048"}, "class": "Warrior", "spec": "Prot", "role": "Tank", "status": "active", "note": null},
                {"char": null, "discord": {"name": "P2", "id": "231797826022146049"}, "class": null, "spec": null, "role": "DD", "status": "late", "note": "Later"}
            ]
        }]]
        
        local data = JSON.Decode(jsonString)
        AssertNotNil(data)
        
        local validator = Validator:new()
        AssertTrue(WoWValidators:ValidateEventObject(data.event, validator))
        for _, member in ipairs(data.members) do
            AssertTrue(WoWValidators:ValidateMemberObject(member, validator))
        end
        AssertEqual(#validator.errors, 0)
        
        local valid, err = Schemas.ValidateImportPayload(data)
        AssertTrue(valid)
        AssertNil(err)
    end)
    
    it("should handle multiple members with different statuses", function()
        local members = {
            {char = "Tank", discord = {name = "P1", id = "1"}, class = "Warrior", spec = "Prot", role = "Tank", status = "active", note = nil},
            {char = nil, discord = {name = "P2", id = "2"}, class = "Priest", spec = "Holy", role = "Heal", status = "bank", note = "Banking"},
            {char = "Rogue", discord = {name = "P3", id = "3"}, class = "Rogue", spec = "Assassination", role = "DD", status = "late", note = "Will join later"}
        }
        
        AssertEqual(#members, 3)
        AssertNotNil(members[1].char)
        AssertNil(members[2].char)
        AssertNotNil(members[3].char)
    end)
end)

-- ============================================================================
-- Data Transformation Tests
-- ============================================================================

TestRunner:Describe("Phase 2 Integration - Data Transformation", function(it)
    
    it("should group members by role", function()
        local members = {
            {char = "Tank1", role = "Tank", status = "active"},
            {char = "Healer1", role = "Heal", status = "active"},
            {char = "Tank2", role = "Tank", status = "active"},
            {char = "DPS1", role = "DPS", status = "bank"},
        }
        
        local grouped = TableUtils.GroupBy(members, function(m) return m.role end)
        AssertEqual(#grouped.Tank, 2)
        AssertEqual(#grouped.Heal, 1)
        AssertEqual(#grouped.DPS, 1)
    end)
    
    it("should group members by status", function()
        local members = {
            {char = "Tank1", status = "active"},
            {char = "Tank2", status = "active"},
            {char = "Healer1", status = "bank"},
            {char = "DPS1", status = "late"},
        }
        
        local grouped = TableUtils.GroupBy(members, function(m) return m.status end)
        AssertEqual(#grouped.active, 2)
        AssertEqual(#grouped.bank, 1)
        AssertEqual(#grouped.late, 1)
    end)
    
    it("should filter members by role and status", function()
        local members = {
            {char = "Tank1", role = "Tank", status = "active"},
            {char = "Tank2", role = "Tank", status = "bank"},
            {char = "Healer1", role = "Heal", status = "active"},
        }
        
        local activeTanks = TableUtils.Filter(members, function(m)
            return m.role == "Tank" and m.status == "active"
        end)
        
        AssertEqual(#activeTanks, 1)
        AssertEqual(activeTanks[1].char, "Tank1")
    end)
    
    it("should map members to character names", function()
        local members = {
            {char = "Warrior", discord = {name = "Player1"}},
            {char = nil, discord = {name = "Player2"}},
            {char = "Mage", discord = {name = "Player3"}},
        }
        
        local names = TableUtils.Map(members, function(m)
            return m.char or m.discord.name
        end)
        
        AssertEqual(names[1], "Warrior")
        AssertEqual(names[2], "Player2")
        AssertEqual(names[3], "Mage")
    end)
    
    it("should deep clone event data", function()
        local original = {
            event = {name = "Raid", instance = "MC"},
            members = {{char = "Tank", role = "Tank"}}
        }
        
        local clone = TableUtils.DeepClone(original)
        clone.event.name = "Changed"
        
        AssertEqual(original.event.name, "Raid")
        AssertEqual(clone.event.name, "Changed")
    end)
end)

-- ============================================================================
-- Error Handling Tests
-- ============================================================================

TestRunner:Describe("Phase 2 Integration - Error Handling", function(it)
    
    it("should handle malformed JSON", function()
        local data, err = JSON.Decode("{invalid json}")
        AssertNil(data)
        AssertNotNil(err)
    end)
    
    it("should handle truncated JSON", function()
        local data, err = JSON.Decode('{"event": {"name"')
        AssertNil(data)
        AssertNotNil(err)
    end)
    
    it("should report validation errors", function()
        local data = JSON.Decode('{"event": {"name": "Raid"}, "members": [{"discord": {"name": "P", "id": "1"}, "role": "Healer", "status": "active"}]}')
        AssertNotNil(data)
        
        local validator = Validator:new()
        AssertFalse(WoWValidators:ValidateEventObject(data.event, validator))
        AssertFalse(WoWValidators:ValidateMemberObject(data.members[1], validator))
        AssertTrue(#validator.errors >= 3)
        
        local valid, err = Schemas.ValidateImportPayload(data)
        AssertFalse(valid)
        AssertNotNil(err)
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
