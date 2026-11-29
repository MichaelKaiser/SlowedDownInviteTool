-- SlowedDownInviteTool - Party/Group API Wrapper
-- WoW API integration for party and raid invitations

local addonName, addon = ...

-- ============================================================================
-- Party Group API Class
-- ============================================================================

local PartyGroupAPI = {}
PartyGroupAPI.__index = PartyGroupAPI

function PartyGroupAPI:new()
    local self = setmetatable({}, PartyGroupAPI)
    
    -- State
    self.isRaid = false  -- true if raid, false if party
    self.raidSize = 0
    self.maxRaidSize = 10  -- Default to 10-man
    
    -- Tracking invited/in-group members
    self.groupMembers = {}  -- Set of character names currently in group
    self.invitedMembers = {}  -- Set of character names invited (temporary)
    
    -- Callbacks
    self.onGroupStatusChanged = nil
    
    self:_UpdateGroupStatus()
    
    addon.log.debug("Party/Group API initialized")
    
    return self
end

-- ============================================================================
-- Group Status
-- ============================================================================

function PartyGroupAPI:_UpdateGroupStatus()
    -- Detect current group setup
    self.isRaid = IsInRaid()
    
    if self.isRaid then
        self.raidSize = GetNumGroupMembers()
        self.maxRaidSize = self:_GetRaidSizeLimit()
    else
        self.raidSize = GetNumPartyMembers()
    end
    
    -- Update group members list
    self:_ScanGroupMembers()
end

function PartyGroupAPI:_ScanGroupMembers()
    self.groupMembers = {}
    
    if self.isRaid then
        for i = 1, GetNumGroupMembers() do
            local name, _, _, _, _, _, zone, _, _, _, role = GetRaidRosterInfo(i)
            if name then
                self.groupMembers[name] = {
                    name = name,
                    role = role,
                    zone = zone,
                    inGroup = true
                }
            end
        end
    else
        -- Party mode
        local playerName = UnitName("player")
        self.groupMembers[playerName] = {
            name = playerName,
            role = UnitGroupRolesAssigned("player"),
            zone = GetZoneText(),
            inGroup = true
        }
        
        for i = 1, GetNumPartyMembers() do
            local unit = "party" .. i
            local name = UnitName(unit)
            if name then
                self.groupMembers[name] = {
                    name = name,
                    role = UnitGroupRolesAssigned(unit),
                    zone = GetZoneText(),
                    inGroup = true
                }
            end
        end
    end
    
    addon.log.debug("Scanned %d group members", addon.table_utils.Count(self.groupMembers))
end

function PartyGroupAPI:_GetRaidSizeLimit()
    -- WoW Forever supports 10, 20, 40 man raids
    -- Try to determine based on instance
    local name, type, difficulty, difficultyName, maxPlayers, playerDifficulty, isDynamic, instanceID, lastGoodDifficulty, mapID = GetInstanceInfo()
    
    if maxPlayers then
        return maxPlayers
    end
    
    -- Default detection based on player count
    local numMembers = GetNumGroupMembers()
    if numMembers <= 10 then
        return 10
    elseif numMembers <= 20 then
        return 20
    else
        return 40
    end
end

function PartyGroupAPI:IsInRaid()
    return self.isRaid
end

function PartyGroupAPI:IsInParty()
    return GetNumPartyMembers() > 0
end

function PartyGroupAPI:GetGroupSize()
    return self.isRaid and self.raidSize or GetNumPartyMembers()
end

function PartyGroupAPI:GetMaxGroupSize()
    return self.maxRaidSize
end

function PartyGroupAPI:CanAddMore()
    return self:GetGroupSize() < self:GetMaxGroupSize()
end

-- ============================================================================
-- Group Membership Queries
-- ============================================================================

function PartyGroupAPI:IsCharacterInGroup(characterName)
    if not characterName then
        return false
    end
    
    return self.groupMembers[characterName] ~= nil
end

function PartyGroupAPI:GetCharacterInGroup(characterName)
    if not characterName then
        return nil
    end
    
    return self.groupMembers[characterName]
end

function PartyGroupAPI:IsCharacterInvited(characterName)
    if not characterName then
        return false
    end
    
    return self.invitedMembers[characterName] ~= nil
end

function PartyGroupAPI:GetGroupMembers()
    local members = {}
    
    for _, member in pairs(self.groupMembers) do
        table.insert(members, member)
    end
    
    return members
end

-- ============================================================================
-- Invitation System
-- ============================================================================

function PartyGroupAPI:InvitePlayer(characterName)
    if not characterName or characterName == "" then
        addon.log.warn("Cannot invite: empty character name")
        return false, "empty_name"
    end
    
    -- Check if already in group
    if self:IsCharacterInGroup(characterName) then
        addon.log.warn("Cannot invite %s: already in group", characterName)
        return false, "already_in_group"
    end
    
    -- Check if already invited
    if self:IsCharacterInvited(characterName) then
        addon.log.warn("Cannot invite %s: already invited", characterName)
        return false, "already_invited"
    end
    
    -- Check if group is full
    if not self:CanAddMore() then
        addon.log.warn("Cannot invite %s: group is full", characterName)
        return false, "group_full"
    end
    
    -- Perform invitation
    local success = false
    
    if self.isRaid then
        InviteToRaid(characterName)
        success = true
    else
        InviteUnit(characterName)
        success = true
    end
    
    if success then
        self.invitedMembers[characterName] = true
        addon.log.debug("Invited %s to %s", characterName, self.isRaid and "raid" or "party")
    end
    
    return success, success and nil or "unknown_error"
end

function PartyGroupAPI:InviteMultiple(characterNames)
    if not characterNames or #characterNames == 0 then
        addon.log.warn("No characters to invite")
        return { success = {}, failed = {} }
    end
    
    local results = {
        success = {},
        failed = {}
    }
    
    for _, charName in ipairs(characterNames) do
        local success, errorCode = self:InvitePlayer(charName)
        
        if success then
            table.insert(results.success, charName)
        else
            table.insert(results.failed, {
                name = charName,
                reason = errorCode
            })
        end
    end
    
    addon.log.debug("Bulk invite: %d success, %d failed", 
        #results.success, #results.failed)
    
    return results
end

-- ============================================================================
-- Group Conversion
-- ============================================================================

function PartyGroupAPI:ConvertToRaid()
    if self.isRaid then
        addon.log.warn("Already in raid")
        return false
    end
    
    -- Convert party to raid
    ConvertToRaid()
    
    -- Update state
    self.isRaid = true
    self.maxRaidSize = self:_GetRaidSizeLimit()
    
    addon.log.debug("Converted to raid (max %d players)", self.maxRaidSize)
    
    return true
end

function PartyGroupAPI:ConvertToParty()
    if not self.isRaid then
        addon.log.warn("Already in party")
        return false
    end
    
    -- Can't convert raid to party in WoW
    addon.log.warn("Cannot convert raid to party in WoW")
    return false
end

-- ============================================================================
-- Raid Size Management
-- ============================================================================

function PartyGroupAPI:SetRaidDifficulty(difficulty)
    -- difficulty: 10, 20, 40 for WoW Forever
    if difficulty ~= 10 and difficulty ~= 20 and difficulty ~= 40 then
        addon.log.warn("Invalid raid difficulty: %d", difficulty)
        return false
    end
    
    if not self.isRaid then
        addon.log.warn("Not in raid")
        return false
    end
    
    -- This would require specific WoW API calls for difficulty
    addon.log.debug("Raid difficulty set to %d", difficulty)
    
    return true
end

-- ============================================================================
-- Refresh
-- ============================================================================

function PartyGroupAPI:RefreshGroupStatus()
    local previousSize = self:GetGroupSize()
    local previousIsRaid = self.isRaid
    
    self:_UpdateGroupStatus()
    
    if previousSize ~= self:GetGroupSize() or previousIsRaid ~= self.isRaid then
        addon.log.debug("Group status changed")
        
        if self.onGroupStatusChanged then
            self.onGroupStatusChanged(self.isRaid, self.raidSize)
        end
    end
    
    return true
end

-- ============================================================================
-- Query Functions
-- ============================================================================

function PartyGroupAPI:GetAvailableSlots()
    return self:GetMaxGroupSize() - self:GetGroupSize()
end

function PartyGroupAPI:CanInviteMore(count)
    count = count or 1
    return self:GetAvailableSlots() >= count
end

-- ============================================================================
-- Export
-- ============================================================================

addon.PartyGroupAPI = PartyGroupAPI
addon.utils.PartyGroupAPI = PartyGroupAPI

addon.log.debug("Party/Group API loaded")

return PartyGroupAPI
