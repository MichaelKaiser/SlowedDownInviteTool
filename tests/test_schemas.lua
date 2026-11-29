-- SlowedDownInviteTool - Validation Schemas Unit Tests
-- Tests for src/utils/schemas.lua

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
local Schemas = require("src.utils.schemas")

-- ============================================================================
-- Role Validation Tests
-- ============================================================================

TestRunner:Describe("Schemas - Role Validation", function(it)
    
    it("should validate Tank role", function()
        AssertTrue(Schemas.IsValidRole("Tank"))
    end)
    
    it("should validate Heal role", function()
        AssertTrue(Schemas.IsValidRole("Heal"))
    end)
    
    it("should validate DD role", function()
        AssertTrue(Schemas.IsValidRole("DD"))
    end)
    
    it("should accept DPS as alias for DD", function()
        AssertTrue(Schemas.IsValidRole("DPS"))
    end)
    
    it("should reject invalid role", function()
        AssertFalse(Schemas.IsValidRole("Invalid"))
        AssertFalse(Schemas.IsValidRole("Healer"))
        AssertFalse(Schemas.IsValidRole(""))
    end)
    
    it("should provide Role enum", function()
        AssertEqual(Schemas.Roles.Tank, "Tank")
        AssertEqual(Schemas.Roles.Heal, "Heal")
        AssertEqual(Schemas.Roles.DD, "DD")
        AssertEqual(Schemas.Roles.DPS, "DPS")
    end)
end)

-- ============================================================================
-- Status Validation Tests
-- ============================================================================

TestRunner:Describe("Schemas - Status Validation", function(it)
    
    it("should validate active status", function()
        AssertTrue(Schemas.IsValidStatus("active"))
    end)
    
    it("should validate bank status", function()
        AssertTrue(Schemas.IsValidStatus("bank"))
    end)
    
    it("should validate late status", function()
        AssertTrue(Schemas.IsValidStatus("late"))
    end)
    
    it("should reject invalid status", function()
        AssertFalse(Schemas.IsValidStatus("offline"))
        AssertFalse(Schemas.IsValidStatus("Active"))
        AssertFalse(Schemas.IsValidStatus(""))
    end)
    
    it("should provide Status enum", function()
        AssertEqual(Schemas.Statuses.Active, "active")
        AssertEqual(Schemas.Statuses.Bank, "bank")
        AssertEqual(Schemas.Statuses.Late, "late")
    end)
end)

-- ============================================================================
-- Discord ID Validation Tests
-- ============================================================================

TestRunner:Describe("Schemas - Discord ID Validation", function(it)
    
    it("should validate proper Discord ID", function()
        AssertTrue(Schemas.IsValidDiscordId("231797826022146048"))
        AssertTrue(Schemas.IsValidDiscordId("123456789012345678"))
    end)
    
    it("should reject non-numeric Discord ID", function()
        AssertFalse(Schemas.IsValidDiscordId("abc123"))
        AssertFalse(Schemas.IsValidDiscordId("user@domain"))
    end)
    
    it("should reject too short Discord ID", function()
        AssertFalse(Schemas.IsValidDiscordId("123"))
    end)
    
    it("should reject too long Discord ID", function()
        AssertFalse(Schemas.IsValidDiscordId("12345678901234567890123"))
    end)
    
    it("should reject non-string Discord ID", function()
        AssertFalse(Schemas.IsValidDiscordId(123456789012345678))
        AssertFalse(Schemas.IsValidDiscordId(nil))
    end)
    
    it("should reject empty Discord ID", function()
        AssertFalse(Schemas.IsValidDiscordId(""))
    end)
end)

-- ============================================================================
-- Event Validation Tests
-- ============================================================================

TestRunner:Describe("Schemas - Event Validation", function(it)
    
    it("should validate complete event", function()
        local event = {
            name = "Raid Molten Core",
            instance = "Molten Core"
        }
        local valid, err = Schemas.ValidateEvent(event)
        AssertTrue(valid)
        AssertNil(err)
    end)
    
    it("should reject event without name", function()
        local event = {instance = "Molten Core"}
        local valid, err = Schemas.ValidateEvent(event)
        AssertFalse(valid)
        AssertNotNil(err)
    end)
    
    it("should reject event without instance", function()
        local event = {name = "Raid"}
        local valid, err = Schemas.ValidateEvent(event)
        AssertFalse(valid)
        AssertNotNil(err)
    end)
    
    it("should reject event with empty name", function()
        local event = {name = "", instance = "MC"}
        local valid, err = Schemas.ValidateEvent(event)
        AssertFalse(valid)
    end)
    
    it("should reject event with non-string values", function()
        local event = {name = 123, instance = "MC"}
        local valid, err = Schemas.ValidateEvent(event)
        AssertFalse(valid)
    end)
    
    it("should reject non-table event", function()
        local valid, err = Schemas.ValidateEvent("not a table")
        AssertFalse(valid)
        AssertNotNil(err)
    end)
end)

-- ============================================================================
-- Member Validation Tests
-- ============================================================================

TestRunner:Describe("Schemas - Member Validation", function(it)
    
    it("should validate complete member", function()
        local member = {
            char = "Warrior",
            discord = {name = "Player", id = "123456789012345678"},
            class = "Warrior",
            spec = "Protection",
            role = "Tank",
            status = "active",
            note = "Some note"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertTrue(valid)
        AssertNil(err)
    end)
    
    it("should validate member with null char", function()
        local member = {
            char = nil,
            discord = {name = "Player", id = "123456789012345678"},
            class = "Warrior",
            spec = "Protection",
            role = "Tank",
            status = "active",
            note = nil
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertTrue(valid)
    end)
    
    it("should validate member with minimal fields", function()
        local member = {
            char = nil,
            discord = {name = "Player", id = "123456789012345678"},
            class = nil,
            spec = nil,
            role = "DPS",
            status = "bank",
            note = nil
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertTrue(valid)
    end)
    
    it("should reject member without discord", function()
        local member = {
            char = "Warrior",
            role = "Tank",
            status = "active"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertFalse(valid)
        AssertNotNil(err)
    end)
    
    it("should reject member without role", function()
        local member = {
            char = "Warrior",
            discord = {name = "Player", id = "123456789012345678"},
            status = "active"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertFalse(valid)
    end)
    
    it("should reject member without status", function()
        local member = {
            char = "Warrior",
            discord = {name = "Player", id = "123456789012345678"},
            role = "Tank"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertFalse(valid)
    end)
    
    it("should reject member with invalid role", function()
        local member = {
            char = "Warrior",
            discord = {name = "Player", id = "123456789012345678"},
            role = "Invalid",
            status = "active"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertFalse(valid)
        AssertTrue(string.find(err, "role") ~= nil)
    end)
    
    it("should reject member with invalid status", function()
        local member = {
            char = "Warrior",
            discord = {name = "Player", id = "123456789012345678"},
            role = "Tank",
            status = "invalid"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertFalse(valid)
        AssertTrue(string.find(err, "status") ~= nil)
    end)
    
    it("should reject member with invalid Discord ID", function()
        local member = {
            char = "Warrior",
            discord = {name = "Player", id = "not-a-number"},
            role = "Tank",
            status = "active"
        }
        local valid, err = Schemas.ValidateMember(member)
        AssertFalse(valid)
        AssertTrue(string.find(err, "Discord") ~= nil)
    end)
end)

-- ============================================================================
-- Import Payload Validation Tests
-- ============================================================================

TestRunner:Describe("Schemas - Import Payload Validation", function(it)
    
    it("should validate complete payload", function()
        local payload = {
            event = {name = "Raid", instance = "MC"},
            members = {
                {char = "Warrior", discord = {name = "P1", id = "123456789012345678"}, role = "Tank", status = "active", note = nil}
            }
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertTrue(valid)
        AssertNil(err)
    end)
    
    it("should validate payload with empty members", function()
        local payload = {
            event = {name = "Raid", instance = "MC"},
            members = {}
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertTrue(valid)
    end)
    
    it("should validate payload with multiple members", function()
        local payload = {
            event = {name = "Raid", instance = "MC"},
            members = {
                {char = "Tank", discord = {name = "P1", id = "111111111111111111"}, role = "Tank", status = "active", note = nil},
                {char = "Healer", discord = {name = "P2", id = "222222222222222222"}, role = "Heal", status = "active", note = nil},
                {char = "DPS", discord = {name = "P3", id = "333333333333333333"}, role = "DD", status = "active", note = nil}
            }
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertTrue(valid)
    end)
    
    it("should reject payload without event", function()
        local payload = {
            members = {}
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertFalse(valid)
    end)
    
    it("should reject payload without members", function()
        local payload = {
            event = {name = "Raid", instance = "MC"}
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertFalse(valid)
    end)
    
    it("should reject payload with invalid event", function()
        local payload = {
            event = {name = "", instance = "MC"},
            members = {}
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertFalse(valid)
        AssertTrue(string.find(err, "event") ~= nil)
    end)
    
    it("should reject payload with invalid member", function()
        local payload = {
            event = {name = "Raid", instance = "MC"},
            members = {
                {char = "Warrior", role = "Tank", status = "active"}
            }
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertFalse(valid)
    end)
    
    it("should report member index on error", function()
        local payload = {
            event = {name = "Raid", instance = "MC"},
            members = {
                {char = "Tank", discord = {name = "P1", id = "123456789012345678"}, role = "Tank", status = "active", note = nil},
                {char = "Invalid", discord = {name = "P2", id = "222"}, role = "Invalid", status = "active", note = nil}
            }
        }
        local valid, err = Schemas.ValidateImportPayload(payload)
        AssertFalse(valid)
        AssertTrue(string.find(err, "index 2") ~= nil or string.find(err, "Invalid member") ~= nil)
    end)
end)

-- ============================================================================
-- Character Resolution Tests
-- ============================================================================

TestRunner:Describe("Schemas - Character Resolution", function(it)
    
    it("should prefer char name over Discord", function()
        local member = {char = "Warrior", discord = {name = "Player"}}
        local name, source = Schemas.ResolveCharacterName(member)
        AssertEqual(name, "Warrior")
        AssertEqual(source, "char")
    end)
    
    it("should fallback to Discord name", function()
        local member = {char = nil, discord = {name = "Player"}}
        local name, source = Schemas.ResolveCharacterName(member)
        AssertEqual(name, "Player")
        AssertEqual(source, "discord")
    end)
    
    it("should return nil when no name available", function()
        local member = {char = nil, discord = {name = nil}}
        local name, source = Schemas.ResolveCharacterName(member)
        AssertNil(name)
        AssertNil(source)
    end)
    
    it("should ignore empty char name", function()
        local member = {char = "", discord = {name = "Player"}}
        local name, source = Schemas.ResolveCharacterName(member)
        AssertEqual(name, "Player")
        AssertEqual(source, "discord")
    end)
end)

-- ============================================================================
-- Status Group Helper Tests
-- ============================================================================

TestRunner:Describe("Schemas - Status Group Helper", function(it)
    
    it("should map active to Angemeldet", function()
        local group = Schemas.GetStatusGroup("active")
        AssertEqual(group, "Angemeldet")
    end)
    
    it("should map bank to Bank", function()
        local group = Schemas.GetStatusGroup("bank")
        AssertEqual(group, "Bank")
    end)
    
    it("should map late to Später", function()
        local group = Schemas.GetStatusGroup("late")
        AssertEqual(group, "Später")
    end)
    
    it("should map unknown status to Unbekannt", function()
        local group = Schemas.GetStatusGroup("unknown")
        AssertEqual(group, "Unbekannt")
    end)
end)

-- ============================================================================
-- Role Group Helper Tests
-- ============================================================================

TestRunner:Describe("Schemas - Role Group Helper", function(it)
    
    it("should map Tank to Tank", function()
        local group = Schemas.GetRoleGroup("Tank")
        AssertEqual(group, "Tank")
    end)
    
    it("should map Heal to Heiler", function()
        local group = Schemas.GetRoleGroup("Heal")
        AssertEqual(group, "Heiler")
    end)
    
    it("should map DD and DPS to DD", function()
        AssertEqual(Schemas.GetRoleGroup("DD"), "DD")
        AssertEqual(Schemas.GetRoleGroup("DPS"), "DD")
    end)
    
    it("should map unknown role to Unbekannt", function()
        local group = Schemas.GetRoleGroup("unknown")
        AssertEqual(group, "Unbekannt")
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
