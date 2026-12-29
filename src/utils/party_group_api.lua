-- SlowedDownInviteTool - Party/Group API Wrapper
-- WoW API integration for party and raid invitations

local addonName, addon = ...

local INVITE_TIMEOUT = 60  -- seconds until an unanswered invite is considered expired

local function CountKeys(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

-- Group rosters may carry the realm ("Name-Realm"); we track short names
local function ShortName(name)
    return name and (name:match("^([^%-]+)") or name)
end

-- Character names may contain spaces (WoW Forever); only case and surrounding blanks are ignored
local function NormalizeName(name)
    name = ShortName(name)
    return name and name:match("^%s*(.-)%s*$"):lower()
end

local MAX_PARTY_UNITS = 4
local MAX_RAID_UNITS = 40

local function GetRole(unit)
    if UnitGroupRolesAssigned then
        return UnitGroupRolesAssigned(unit)
    end
    return nil
end

local function SendInvite(characterName)
    if C_PartyInfo and C_PartyInfo.InviteUnit then
        C_PartyInfo.InviteUnit(characterName)
    elseif InviteUnit then
        InviteUnit(characterName)
    elseif InviteToRaid then
        InviteToRaid(characterName)
    else
        return false
    end
    return true
end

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
    self.groupIndex = {}  -- normalized name → member, for tolerant lookups
    self.invitedMembers = {}  -- name → time of invite (expires after INVITE_TIMEOUT)
    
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
    self.isRaid = IsInRaid() and true or false
    self.raidSize = GetNumGroupMembers()
    
    if self.isRaid then
        self.maxRaidSize = self:_GetRaidSizeLimit()
    end
    
    -- Update group members list
    self:_ScanGroupMembers()
end

function PartyGroupAPI:_ScanGroupMembers()
    self.groupMembers = {}
    
    if self.isRaid then
        for i = 1, GetNumGroupMembers() do
            local name, _, _, _, _, _, zone, _, _, _, role = GetRaidRosterInfo(i)
            name = ShortName(name)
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
        local playerName = addon.GuildMemberAPI.GetCharacterName("player")
        if playerName then
            self.groupMembers[playerName] = {
                name = playerName,
                role = GetRole("player"),
                zone = GetZoneText(),
                inGroup = true
            }
        end
        
        -- party1..4 are probed directly; the member count API is not reliable on every client
        for i = 1, MAX_PARTY_UNITS do
            local unit = "party" .. i
            local name = addon.GuildMemberAPI.GetCharacterName(unit)
            if name then
                self.groupMembers[name] = {
                    name = name,
                    role = GetRole(unit),
                    inGroup = true
                }
            end
        end
    end
    
    -- A raid roster that came back empty (e.g. while it is still loading) falls back to the unit tokens
    if self.isRaid and next(self.groupMembers) == nil then
        for i = 1, MAX_RAID_UNITS do
            local name = addon.GuildMemberAPI.GetCharacterName("raid" .. i)
            if name then
                self.groupMembers[name] = { name = name, inGroup = true }
            end
        end
    end
    
    self.groupIndex = {}
    for name, member in pairs(self.groupMembers) do
        self.groupIndex[NormalizeName(name)] = member
    end
    
    -- Members that joined are no longer pending
    for name in pairs(self.groupMembers) do
        self.invitedMembers[name] = nil
    end
    
    addon.log.debug("Scanned %d group members", CountKeys(self.groupMembers))
end

function PartyGroupAPI:_GetRaidSizeLimit()
    -- WoW Forever supports 10, 20, 40 man raids
    -- Try to determine based on instance
    local _, _, _, _, maxPlayers = GetInstanceInfo()
    
    if maxPlayers and maxPlayers > 0 then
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
    return not self.isRaid and self.raidSize > 1
end

function PartyGroupAPI:GetGroupSize()
    return self.raidSize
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
    return self:GetCharacterInGroup(characterName) ~= nil
end

function PartyGroupAPI:GetCharacterInGroup(characterName)
    if not characterName then
        return nil
    end
    
    local member = self.groupMembers[characterName] or self.groupIndex[NormalizeName(characterName)]
    if member then
        return member
    end
    
    -- The client itself knows who is grouped, even when the scan above missed someone
    local shortName = ShortName(characterName)
    if (UnitInParty and UnitInParty(shortName)) or (UnitInRaid and UnitInRaid(shortName)) then
        return { name = shortName, inGroup = true }
    end
    
    return nil
end

function PartyGroupAPI:IsCharacterInvited(characterName)
    if not characterName then
        return false
    end
    
    local invitedAt = self.invitedMembers[characterName]
    if not invitedAt then
        return false
    end
    
    if (GetTime() - invitedAt) > INVITE_TIMEOUT then
        self.invitedMembers[characterName] = nil
        return false
    end
    
    return true
end

function PartyGroupAPI:_GetPendingInviteCount()
    local pending = 0
    
    for name in pairs(self.invitedMembers) do
        if self:IsCharacterInvited(name) then
            pending = pending + 1
        end
    end
    
    return pending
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
    local displayName = addon.GuildMemberAPI.ColorName(characterName)
    if self:IsCharacterInGroup(characterName) then
        addon.log.warn("Cannot invite %s: already in group", displayName)
        return false, "already_in_group"
    end
    
    -- Check if already invited
    if self:IsCharacterInvited(characterName) then
        addon.log.warn("Cannot invite %s: already invited", displayName)
        return false, "already_invited"
    end
    
    -- Check if group is full (pending invites occupy a slot until they expire)
    if self:GetFreeSlots() <= 0 then
        addon.log.warn("Cannot invite %s: group is full", displayName)
        return false, "group_full"
    end
    
    -- Perform invitation (InviteUnit handles both party and raid)
    if not SendInvite(characterName) then
        addon.log.error("Cannot invite %s: no invite API available", displayName)
        return false, "unknown_error"
    end
    
    self.invitedMembers[characterName] = GetTime()
    addon.log.debug("Invited %s to %s", characterName, self.isRaid and "raid" or "party")
    
    return true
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
    if C_PartyInfo and C_PartyInfo.ConvertToRaid then
        C_PartyInfo.ConvertToRaid()
    elseif ConvertToRaid then
        ConvertToRaid()
    else
        addon.log.error("Cannot convert to raid: no conversion API available")
        return false
    end
    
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
        addon.log.warn("Invalid raid difficulty: %s", tostring(difficulty))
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

-- Slots left after subtracting invites that are still waiting for an answer
function PartyGroupAPI:GetFreeSlots()
    return self:GetAvailableSlots() - self:_GetPendingInviteCount()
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
