-- SlowedDownInviteTool - Raid Manager
-- WoW Forever raid support (10, 20, 40 man raids)

local addonName, addon = ...

-- ============================================================================
-- Raid Manager Class
-- ============================================================================

local RaidManager = {}
RaidManager.__index = RaidManager

-- WoW Forever supported raid sizes
local RAID_SIZES = {
    TEN_MAN = 10,
    TWENTY_MAN = 20,
    FORTY_MAN = 40,
}

-- ============================================================================
-- Constructor
-- ============================================================================

function RaidManager:new(partyGroupAPI)
    local self = setmetatable({}, RaidManager)
    
    -- Reference to PartyGroupAPI
    self.partyGroupAPI = partyGroupAPI
    
    -- Raid configuration
    self.currentRaidSize = RAID_SIZES.TEN_MAN
    self.targetRaidSize = RAID_SIZES.TEN_MAN
    self.raidComposition = {}  -- Track raid structure
    
    -- Role distribution
    self.roleDistribution = {
        tanks = 0,
        healers = 0,
        dps = 0,
    }
    
    -- Bank characters (characters not actively in raid but managed)
    self.bankCharacters = {}  -- Characters on the bench/in bank
    
    -- Raid configuration
    self.config = {
        autoConvertToRaid = true,
        allowBankRotation = true,
        balanceRoles = true,
    }
    
    addon.log.debug("Raid Manager initialized")
    
    return self
end

-- ============================================================================
-- Raid Size Management
-- ============================================================================

function RaidManager:IsValidRaidSize(size)
    return size == RAID_SIZES.TEN_MAN or 
           size == RAID_SIZES.TWENTY_MAN or 
           size == RAID_SIZES.FORTY_MAN
end

function RaidManager:GetValidRaidSizes()
    return {
        RAID_SIZES.TEN_MAN,
        RAID_SIZES.TWENTY_MAN,
        RAID_SIZES.FORTY_MAN,
    }
end

function RaidManager:SetRaidSize(newSize)
    if not self:IsValidRaidSize(newSize) then
        addon.log.warn("Invalid raid size: %d", newSize)
        return false
    end
    
    if newSize == self.targetRaidSize then
        addon.log.debug("Raid size already set to %d", newSize)
        return true
    end
    
    self.targetRaidSize = newSize
    
    addon.log.debug("Raid size set to %d", newSize)
    
    return true
end

function RaidManager:GetRaidSize()
    return self.targetRaidSize
end

function RaidManager:GetCurrentRaidSize()
    return self.currentRaidSize
end

function RaidManager:GetAvailableSlots()
    if not self.partyGroupAPI:IsInRaid() then
        return 0
    end
    
    return self.targetRaidSize - self.partyGroupAPI:GetGroupSize()
end

function RaidManager:IsRaidFull()
    return self:GetAvailableSlots() <= 0
end

-- ============================================================================
-- Role Distribution
-- ============================================================================

function RaidManager:GetRoleDistribution()
    return {
        tanks = self.roleDistribution.tanks,
        healers = self.roleDistribution.healers,
        dps = self.roleDistribution.dps,
    }
end

function RaidManager:CalculateRoleRequirements(raidSize)
    raidSize = raidSize or self.targetRaidSize
    
    -- WoW Forever role ratios (adjusted for small raids)
    local requirements = {}
    
    if raidSize == RAID_SIZES.TEN_MAN then
        requirements = {
            tanks = 2,
            healers = 2,
            dps = 6,
        }
    elseif raidSize == RAID_SIZES.TWENTY_MAN then
        requirements = {
            tanks = 2,
            healers = 4,
            dps = 14,
        }
    elseif raidSize == RAID_SIZES.FORTY_MAN then
        requirements = {
            tanks = 4,
            healers = 8,
            dps = 28,
        }
    end
    
    return requirements
end

function RaidManager:ValidateRoleBalance(members)
    if not members or #members == 0 then
        return false, "no_members"
    end
    
    -- Count roles
    local roles = {
        Tank = 0,
        Heal = 0,
        DD = 0,  -- WoW uses DD for DPS in some contexts
    }
    
    for _, member in ipairs(members) do
        local role = member.role
        if role == "Tank" then
            roles.Tank = roles.Tank + 1
        elseif role == "Heal" then
            roles.Heal = roles.Heal + 1
        elseif role == "DD" or role == "DPS" then
            roles.DD = roles.DD + 1
        end
    end
    
    -- Get requirements for current size
    local requirements = self:CalculateRoleRequirements(self.targetRaidSize)
    
    -- Validate (allow some flexibility)
    local isValid = true
    local messages = {}
    
    if roles.Tank < requirements.tanks then
        isValid = false
        table.insert(messages, string.format("Not enough tanks: %d/%d", 
            roles.Tank, requirements.tanks))
    end
    
    if roles.Heal < requirements.healers then
        isValid = false
        table.insert(messages, string.format("Not enough healers: %d/%d", 
            roles.Heal, requirements.healers))
    end
    
    return isValid, table.concat(messages, "; ") or "valid"
end

-- ============================================================================
-- Bank Character Management
-- ============================================================================

function RaidManager:AddBankCharacter(characterData)
    if not characterData or not characterData.char then
        addon.log.warn("Invalid character data for bank")
        return false
    end
    
    local charName = characterData.char or characterData.discord.name
    
    if not charName then
        addon.log.warn("No character name for bank entry")
        return false
    end
    
    self.bankCharacters[charName] = {
        name = charName,
        role = characterData.role,
        class = characterData.class,
        spec = characterData.spec,
        status = characterData.status,
        discordName = characterData.discord.name,
        discordId = characterData.discord.id,
    }
    
    addon.log.debug("Added %s to raid bank", charName)
    
    return true
end

function RaidManager:RemoveBankCharacter(characterName)
    if not characterName then
        return false
    end
    
    self.bankCharacters[characterName] = nil
    
    addon.log.debug("Removed %s from raid bank", characterName)
    
    return true
end

function RaidManager:GetBankCharacters()
    local characters = {}
    
    for _, char in pairs(self.bankCharacters) do
        table.insert(characters, char)
    end
    
    return characters
end

function RaidManager:GetBankCharactersByRole(role)
    local characters = {}
    
    for _, char in pairs(self.bankCharacters) do
        if char.role == role then
            table.insert(characters, char)
        end
    end
    
    return characters
end

function RaidManager:PromoteBankCharacter(characterName)
    if not self.bankCharacters[characterName] then
        addon.log.warn("Character %s not in bank", characterName)
        return false
    end
    
    -- Move to active raid
    local charData = self.bankCharacters[characterName]
    
    -- Try to invite
    local success = self.partyGroupAPI:InvitePlayer(characterName)
    
    if success then
        self:RemoveBankCharacter(characterName)
        addon.log.debug("Promoted %s from bank to raid", characterName)
    end
    
    return success
end

-- ============================================================================
-- Raid Composition Management
-- ============================================================================

function RaidManager:BuildRaidComposition(members)
    if not members or #members == 0 then
        return false, "no_members"
    end
    
    -- Organize members by role
    self.raidComposition = {
        tanks = {},
        healers = {},
        dps = {},
    }
    
    for _, member in ipairs(members) do
        local role = member.role
        
        if role == "Tank" then
            table.insert(self.raidComposition.tanks, member)
        elseif role == "Heal" then
            table.insert(self.raidComposition.healers, member)
        elseif role == "DD" or role == "DPS" then
            table.insert(self.raidComposition.dps, member)
        end
    end
    
    addon.log.debug("Built raid composition: %d tanks, %d healers, %d dps",
        #self.raidComposition.tanks,
        #self.raidComposition.healers,
        #self.raidComposition.dps)
    
    return true, "composition_built"
end

function RaidManager:GetRaidComposition()
    return self.raidComposition
end

-- ============================================================================
-- Raid Formation & Conversion
-- ============================================================================

function RaidManager:ConvertPartyToRaid()
    if self.partyGroupAPI:IsInRaid() then
        addon.log.warn("Already in raid")
        return false, "already_in_raid"
    end
    
    -- Need at least 2 members to form a raid
    if self.partyGroupAPI:GetGroupSize() < 2 then
        addon.log.warn("Not enough members to form raid")
        return false, "not_enough_members"
    end
    
    -- Convert to raid
    local success = self.partyGroupAPI:ConvertToRaid()
    
    if success then
        self.currentRaidSize = self.partyGroupAPI:GetGroupSize()
        addon.log.debug("Converted to raid")
    end
    
    return success, success and "raid_formed" or "conversion_failed"
end

function RaidManager:LeaveRaid()
    if not self.partyGroupAPI:IsInRaid() then
        return false, "not_in_raid"
    end
    
    LeaveParty()
    
    self.currentRaidSize = 0
    self.raidComposition = {}
    
    addon.log.debug("Left raid")
    
    return true, "raid_left"
end

-- ============================================================================
-- Raid Member Queries
-- ============================================================================

function RaidManager:GetMembersCount()
    return self.partyGroupAPI:GetGroupSize()
end

function RaidManager:GetMembersCapacity()
    return self.targetRaidSize
end

function RaidManager:CanAddMember(count)
    count = count or 1
    return self:GetAvailableSlots() >= count
end

function RaidManager:IsRaidReady()
    if not self.partyGroupAPI:IsInRaid() then
        return false, "not_in_raid"
    end
    
    -- Check minimum viable composition
    local composition = self:GetRaidComposition()
    local requirements = self:CalculateRoleRequirements(self.targetRaidSize)
    
    if #(composition.tanks or {}) >= requirements.tanks and
       #(composition.healers or {}) >= requirements.healers and
       #(composition.dps or {}) >= requirements.dps then
        return true, "raid_ready"
    end
    
    return false, "insufficient_composition"
end

-- ============================================================================
-- Raid Operations Validation
-- ============================================================================

function RaidManager:ValidateInvitation(characterName, characterData)
    if not characterName or characterName == "" then
        return false, "empty_name"
    end
    
    if self.partyGroupAPI:IsCharacterInGroup(characterName) then
        return false, "already_in_group"
    end
    
    if self.partyGroupAPI:IsCharacterInvited(characterName) then
        return false, "already_invited"
    end
    
    if self:IsRaidFull() then
        return false, "raid_full"
    end
    
    -- Validate role if balance checking is enabled
    if self.config.balanceRoles and characterData then
        local role = characterData.role
        local requirements = self:CalculateRoleRequirements(self.targetRaidSize)
        
        if role == "Tank" and self.roleDistribution.tanks >= requirements.tanks then
            return false, "too_many_tanks"
        end
        
        if role == "Heal" and self.roleDistribution.healers >= requirements.healers then
            return false, "too_many_healers"
        end
    end
    
    return true, nil
end

function RaidManager:ValidateInvitationList(members)
    if not members or #members == 0 then
        return false, "empty_list"
    end
    
    if #members > self:GetAvailableSlots() then
        return false, "too_many_members"
    end
    
    local invalidMembers = {}
    
    for _, member in ipairs(members) do
        local valid, reason = self:ValidateInvitation(member.char or member.discord.name, member)
        if not valid then
            table.insert(invalidMembers, {
                name = member.char or member.discord.name,
                reason = reason
            })
        end
    end
    
    if #invalidMembers > 0 then
        return false, invalidMembers
    end
    
    return true, nil
end

-- ============================================================================
-- Configuration
-- ============================================================================

function RaidManager:SetConfig(configTable)
    if configTable.autoConvertToRaid ~= nil then
        self.config.autoConvertToRaid = configTable.autoConvertToRaid
    end
    
    if configTable.allowBankRotation ~= nil then
        self.config.allowBankRotation = configTable.allowBankRotation
    end
    
    if configTable.balanceRoles ~= nil then
        self.config.balanceRoles = configTable.balanceRoles
    end
    
    addon.log.debug("Raid manager config updated")
    
    return true
end

function RaidManager:GetConfig()
    return addon.TableUtils:DeepClone(self.config)
end

-- ============================================================================
-- Status & Statistics
-- ============================================================================

function RaidManager:GetStatus()
    return {
        isRaid = self.partyGroupAPI:IsInRaid(),
        currentSize = self:GetMembersCount(),
        targetSize = self:GetMembersCapacity(),
        availableSlots = self:GetAvailableSlots(),
        isFull = self:IsRaidFull(),
        composition = self:GetRaidComposition(),
        roleDistribution = self:GetRoleDistribution(),
        bankCharacters = #self:GetBankCharacters(),
    }
end

-- ============================================================================
-- Export
-- ============================================================================

addon.RaidManager = RaidManager
addon.core.RaidManager = RaidManager

-- Make RAID_SIZES accessible
addon.RaidManager.RAID_SIZES = RAID_SIZES

addon.log.debug("Raid Manager loaded")

return RaidManager
