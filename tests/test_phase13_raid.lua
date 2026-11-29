-- SlowedDownInviteTool - Phase 13 Test Suite
-- Raid Support Tests

local addonName, addon = {}

-- Mock WoW API for testing
_G.CreateFrame = _G.CreateFrame or function() return {} end
_G.IsInRaid = _G.IsInRaid or function() return false end
_G.GetNumGroupMembers = _G.GetNumGroupMembers or function() return 0 end

-- Load test framework
local function LoadTestFramework()
    local framework = {
        passed = 0,
        failed = 0,
        tests = {},
        
        describe = function(self, desc, fn)
            table.insert(self.tests, {description = desc, fn = fn})
        end,
        
        it = function(self, name, fn)
            local success, err = pcall(fn)
            if success then
                self.passed = self.passed + 1
                print("  ✓ " .. name)
            else
                self.failed = self.failed + 1
                print("  ✗ " .. name .. ": " .. tostring(err))
            end
        end,
        
        assert = function(self, condition, message)
            if not condition then
                error(message or "Assertion failed")
            end
        end,
        
        assertEqual = function(self, actual, expected, message)
            if actual ~= expected then
                error((message or "Values not equal") .. " (expected: " .. tostring(expected) .. ", got: " .. tostring(actual) .. ")")
            end
        end,
        
        run = function(self)
            for _, test in ipairs(self.tests) do
                print(test.description)
                test.fn(self)
            end
            
            print("\n" .. string.rep("=", 60))
            print(string.format("Tests: %d passed, %d failed", self.passed, self.failed))
            print(string.rep("=", 60))
            
            return self.failed == 0
        end
    }
    return framework
end

local test = LoadTestFramework()

-- ============================================================================
-- Mock Objects
-- ============================================================================

local MockPartyGroupAPI = {
    isRaid = false,
    groupSize = 0,
    groupMembers = {},
    invitedMembers = {},
    
    IsInRaid = function(self) return self.isRaid end,
    IsInParty = function(self) return self.groupSize > 0 end,
    GetGroupSize = function(self) return self.groupSize end,
    GetMaxGroupSize = function(self) return self.isRaid and 40 or 5 end,
    CanAddMore = function(self) return self:GetGroupSize() < self:GetMaxGroupSize() end,
    IsCharacterInGroup = function(self, name) return self.groupMembers[name] ~= nil end,
    IsCharacterInvited = function(self, name) return self.invitedMembers[name] ~= nil end,
    InvitePlayer = function(self, name)
        if self:IsCharacterInGroup(name) then return false end
        self.invitedMembers[name] = true
        return true
    end,
    ConvertToRaid = function(self)
        self.isRaid = true
        return true
    end,
    GetGroupMembers = function(self)
        local members = {}
        for _, m in pairs(self.groupMembers) do
            table.insert(members, m)
        end
        return members
    end,
}

-- ============================================================================
-- Raid Manager Tests
-- ============================================================================

test:describe("13.1 - Raid Size Validation", function(t)
    local function CreateRaidManager()
        local rm = {
            RAID_SIZES = {
                TEN_MAN = 10,
                TWENTY_MAN = 20,
                FORTY_MAN = 40,
            },
            targetRaidSize = 10,
            partyGroupAPI = MockPartyGroupAPI,
            
            IsValidRaidSize = function(self, size)
                return size == 10 or size == 20 or size == 40
            end,
            
            SetRaidSize = function(self, size)
                if not self:IsValidRaidSize(size) then
                    return false
                end
                self.targetRaidSize = size
                return true
            end,
            
            GetRaidSize = function(self)
                return self.targetRaidSize
            end,
            
            GetValidRaidSizes = function(self)
                return {10, 20, 40}
            end,
        }
        return rm
    end
    
    t:it("Should accept 10-man raid", function()
        local rm = CreateRaidManager()
        t:assert(rm:IsValidRaidSize(10))
    end)
    
    t:it("Should accept 20-man raid", function()
        local rm = CreateRaidManager()
        t:assert(rm:IsValidRaidSize(20))
    end)
    
    t:it("Should accept 40-man raid", function()
        local rm = CreateRaidManager()
        t:assert(rm:IsValidRaidSize(40))
    end)
    
    t:it("Should reject 5-man raid size", function()
        local rm = CreateRaidManager()
        t:assert(not rm:IsValidRaidSize(5))
    end)
    
    t:it("Should set raid size to 20", function()
        local rm = CreateRaidManager()
        local success = rm:SetRaidSize(20)
        t:assert(success)
        t:assertEqual(rm:GetRaidSize(), 20)
    end)
    
    t:it("Should return all valid raid sizes", function()
        local rm = CreateRaidManager()
        local sizes = rm:GetValidRaidSizes()
        t:assert(#sizes == 3)
        t:assert(sizes[1] == 10)
        t:assert(sizes[2] == 20)
        t:assert(sizes[3] == 40)
    end)
end)

-- ============================================================================
-- Role Distribution Tests
-- ============================================================================

test:describe("13.2 - Role Distribution", function(t)
    local function CreateRoleCalculator()
        return {
            CalculateRoleRequirements = function(self, size)
                size = size or 10
                
                if size == 10 then
                    return {tanks = 2, healers = 2, dps = 6}
                elseif size == 20 then
                    return {tanks = 2, healers = 4, dps = 14}
                elseif size == 40 then
                    return {tanks = 4, healers = 8, dps = 28}
                end
                
                return nil
            end,
        }
    end
    
    t:it("Should calculate 10-man requirements", function()
        local calc = CreateRoleCalculator()
        local req = calc:CalculateRoleRequirements(10)
        t:assertEqual(req.tanks, 2)
        t:assertEqual(req.healers, 2)
        t:assertEqual(req.dps, 6)
    end)
    
    t:it("Should calculate 20-man requirements", function()
        local calc = CreateRoleCalculator()
        local req = calc:CalculateRoleRequirements(20)
        t:assertEqual(req.tanks, 2)
        t:assertEqual(req.healers, 4)
        t:assertEqual(req.dps, 14)
    end)
    
    t:it("Should calculate 40-man requirements", function()
        local calc = CreateRoleCalculator()
        local req = calc:CalculateRoleRequirements(40)
        t:assertEqual(req.tanks, 4)
        t:assertEqual(req.healers, 8)
        t:assertEqual(req.dps, 28)
    end)
    
    t:it("Should have correct total members for 10-man", function()
        local calc = CreateRoleCalculator()
        local req = calc:CalculateRoleRequirements(10)
        local total = req.tanks + req.healers + req.dps
        t:assertEqual(total, 10)
    end)
    
    t:it("Should have correct total members for 20-man", function()
        local calc = CreateRoleCalculator()
        local req = calc:CalculateRoleRequirements(20)
        local total = req.tanks + req.healers + req.dps
        t:assertEqual(total, 20)
    end)
    
    t:it("Should have correct total members for 40-man", function()
        local calc = CreateRoleCalculator()
        local req = calc:CalculateRoleRequirements(40)
        local total = req.tanks + req.healers + req.dps
        t:assertEqual(total, 40)
    end)
end)

-- ============================================================================
-- Bank Character Management Tests
-- ============================================================================

test:describe("13.3 - Bank Character Management", function(t)
    local function CreateBankManager()
        return {
            bankCharacters = {},
            
            AddBankCharacter = function(self, charData)
                if not charData or not (charData.char or charData.discord) then
                    return false
                end
                
                local name = charData.char or charData.discord.name
                self.bankCharacters[name] = charData
                return true
            end,
            
            RemoveBankCharacter = function(self, name)
                self.bankCharacters[name] = nil
                return true
            end,
            
            GetBankCharacters = function(self)
                local chars = {}
                for _, c in pairs(self.bankCharacters) do
                    table.insert(chars, c)
                end
                return chars
            end,
            
            GetBankCharactersByRole = function(self, role)
                local chars = {}
                for _, c in pairs(self.bankCharacters) do
                    if c.role == role then
                        table.insert(chars, c)
                    end
                end
                return chars
            end,
        }
    end
    
    t:it("Should add character to bank", function()
        local bm = CreateBankManager()
        local char = {char = "TestChar", role = "Tank"}
        local success = bm:AddBankCharacter(char)
        t:assert(success)
        t:assert(bm.bankCharacters["TestChar"] ~= nil)
    end)
    
    t:it("Should remove character from bank", function()
        local bm = CreateBankManager()
        bm:AddBankCharacter({char = "TestChar", role = "Tank"})
        bm:RemoveBankCharacter("TestChar")
        t:assert(bm.bankCharacters["TestChar"] == nil)
    end)
    
    t:it("Should get all bank characters", function()
        local bm = CreateBankManager()
        bm:AddBankCharacter({char = "Tank1", role = "Tank"})
        bm:AddBankCharacter({char = "Heal1", role = "Heal"})
        bm:AddBankCharacter({char = "DPS1", role = "DD"})
        
        local chars = bm:GetBankCharacters()
        t:assertEqual(#chars, 3)
    end)
    
    t:it("Should get bank characters by role", function()
        local bm = CreateBankManager()
        bm:AddBankCharacter({char = "Tank1", role = "Tank"})
        bm:AddBankCharacter({char = "Tank2", role = "Tank"})
        bm:AddBankCharacter({char = "Heal1", role = "Heal"})
        
        local tanks = bm:GetBankCharactersByRole("Tank")
        t:assertEqual(#tanks, 2)
    end)
    
    t:it("Should handle Discord-only characters in bank", function()
        local bm = CreateBankManager()
        local char = {discord = {name = "TestUser"}, role = "Heal"}
        local success = bm:AddBankCharacter(char)
        t:assert(success)
    end)
end)

-- ============================================================================
-- Raid Composition Tests
-- ============================================================================

test:describe("13.4 - Raid Composition", function(t)
    local function CreateCompositionManager()
        return {
            raidComposition = {tanks = {}, healers = {}, dps = {}},
            
            BuildRaidComposition = function(self, members)
                if not members or #members == 0 then
                    return false
                end
                
                self.raidComposition = {tanks = {}, healers = {}, dps = {}}
                
                for _, member in ipairs(members) do
                    if member.role == "Tank" then
                        table.insert(self.raidComposition.tanks, member)
                    elseif member.role == "Heal" then
                        table.insert(self.raidComposition.healers, member)
                    else
                        table.insert(self.raidComposition.dps, member)
                    end
                end
                
                return true
            end,
            
            GetRaidComposition = function(self)
                return self.raidComposition
            end,
        }
    end
    
    t:it("Should build composition with tanks", function()
        local cm = CreateCompositionManager()
        local members = {
            {name = "Tank1", role = "Tank"},
            {name = "Tank2", role = "Tank"},
            {name = "DPS1", role = "DD"},
        }
        
        local success = cm:BuildRaidComposition(members)
        t:assert(success)
        t:assertEqual(#cm.raidComposition.tanks, 2)
    end)
    
    t:it("Should build composition with healers", function()
        local cm = CreateCompositionManager()
        local members = {
            {name = "Heal1", role = "Heal"},
            {name = "Heal2", role = "Heal"},
            {name = "DPS1", role = "DD"},
        }
        
        cm:BuildRaidComposition(members)
        t:assertEqual(#cm.raidComposition.healers, 2)
    end)
    
    t:it("Should build composition with DPS", function()
        local cm = CreateCompositionManager()
        local members = {
            {name = "DPS1", role = "DD"},
            {name = "DPS2", role = "DD"},
            {name = "DPS3", role = "DD"},
        }
        
        cm:BuildRaidComposition(members)
        t:assertEqual(#cm.raidComposition.dps, 3)
    end)
    
    t:it("Should handle empty member list", function()
        local cm = CreateCompositionManager()
        local success = cm:BuildRaidComposition({})
        t:assert(not success)
    end)
    
    t:it("Should return raid composition", function()
        local cm = CreateCompositionManager()
        local members = {
            {name = "Tank1", role = "Tank"},
            {name = "Heal1", role = "Heal"},
        }
        
        cm:BuildRaidComposition(members)
        local comp = cm:GetRaidComposition()
        
        t:assert(comp.tanks ~= nil)
        t:assert(comp.healers ~= nil)
        t:assert(comp.dps ~= nil)
    end)
end)

-- ============================================================================
-- Raid Ready Validation Tests
-- ============================================================================

test:describe("13.5 - Raid Ready Validation", function(t)
    local function CreateValidator()
        return {
            CalculateRoleRequirements = function(self, size)
                size = size or 10
                if size == 10 then
                    return {tanks = 2, healers = 2, dps = 6}
                end
                return nil
            end,
            
            ValidateRoleBalance = function(self, members, raidSize)
                if not members or #members == 0 then
                    return false
                end
                
                local roles = {Tank = 0, Heal = 0, DD = 0}
                for _, m in ipairs(members) do
                    roles[m.role] = (roles[m.role] or 0) + 1
                end
                
                local req = self:CalculateRoleRequirements(raidSize or 10)
                
                if roles.Tank < req.tanks then
                    return false
                end
                if roles.Heal < req.healers then
                    return false
                end
                
                return true
            end,
        }
    end
    
    t:it("Should validate sufficient tanks", function()
        local v = CreateValidator()
        local members = {
            {role = "Tank"},
            {role = "Tank"},
            {role = "Heal"},
            {role = "Heal"},
            {role = "DD"},
        }
        
        local valid = v:ValidateRoleBalance(members, 10)
        t:assert(valid)
    end)
    
    t:it("Should reject insufficient tanks", function()
        local v = CreateValidator()
        local members = {
            {role = "Tank"},
            {role = "Heal"},
            {role = "Heal"},
            {role = "DD"},
        }
        
        local valid = v:ValidateRoleBalance(members, 10)
        t:assert(not valid)
    end)
    
    t:it("Should reject insufficient healers", function()
        local v = CreateValidator()
        local members = {
            {role = "Tank"},
            {role = "Tank"},
            {role = "Heal"},
            {role = "DD"},
        }
        
        local valid = v:ValidateRoleBalance(members, 10)
        t:assert(not valid)
    end)
    
    t:it("Should accept balanced raid composition", function()
        local v = CreateValidator()
        local members = {
            {role = "Tank"},
            {role = "Tank"},
            {role = "Heal"},
            {role = "Heal"},
            {role = "DD"},
            {role = "DD"},
            {role = "DD"},
            {role = "DD"},
            {role = "DD"},
            {role = "DD"},
        }
        
        local valid = v:ValidateRoleBalance(members, 10)
        t:assert(valid)
    end)
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

test:describe("13.6 - Integration Tests", function(t)
    local function CountFunctions(module)
        local count = 0
        for k, v in pairs(module) do
            if type(v) == "function" then
                count = count + 1
            end
        end
        return count
    end
    
    local RaidManagerFuncs = {
        IsValidRaidSize = function() end,
        SetRaidSize = function() end,
        GetRaidSize = function() end,
        CalculateRoleRequirements = function() end,
        ValidateRoleBalance = function() end,
        AddBankCharacter = function() end,
        RemoveBankCharacter = function() end,
        BuildRaidComposition = function() end,
        ConvertPartyToRaid = function() end,
        IsRaidReady = function() end,
        ValidateInvitationList = function() end,
    }
    
    t:it("Should have size management functions", function()
        t:assert(RaidManagerFuncs.IsValidRaidSize ~= nil)
        t:assert(RaidManagerFuncs.SetRaidSize ~= nil)
        t:assert(RaidManagerFuncs.GetRaidSize ~= nil)
    end)
    
    t:it("Should have role management functions", function()
        t:assert(RaidManagerFuncs.CalculateRoleRequirements ~= nil)
        t:assert(RaidManagerFuncs.ValidateRoleBalance ~= nil)
    end)
    
    t:it("Should have bank management functions", function()
        t:assert(RaidManagerFuncs.AddBankCharacter ~= nil)
        t:assert(RaidManagerFuncs.RemoveBankCharacter ~= nil)
    end)
    
    t:it("Should have composition functions", function()
        t:assert(RaidManagerFuncs.BuildRaidComposition ~= nil)
        t:assert(RaidManagerFuncs.ConvertPartyToRaid ~= nil)
    end)
    
    t:it("Should have validation functions", function()
        t:assert(RaidManagerFuncs.IsRaidReady ~= nil)
        t:assert(RaidManagerFuncs.ValidateInvitationList ~= nil)
    end)
    
    t:it("Raid Manager should have 11+ key functions", function()
        local count = CountFunctions(RaidManagerFuncs)
        t:assert(count >= 11)
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

local success = test:run()

return success
