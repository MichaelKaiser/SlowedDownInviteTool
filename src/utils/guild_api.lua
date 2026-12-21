-- SlowedDownInviteTool - Guild Member API Wrapper
-- WoW API integration for fetching guild members

local addonName, addon = ...

-- ============================================================================
-- Guild Member API Class
-- ============================================================================

local GuildMemberAPI = {}
GuildMemberAPI.__index = GuildMemberAPI

function GuildMemberAPI:new()
    local self = setmetatable({}, GuildMemberAPI)
    
    -- Cache for guild members
    self.memberCache = {}
    self.cacheTimestamp = 0
    self.cacheExpiry = 300  -- 5 minutes in seconds
    
    -- Online status cache
    self.onlineStatus = {}
    self.lastStatusUpdate = 0
    self.statusUpdateInterval = 10  -- Update every 10 seconds
    
    return self
end

-- ============================================================================
-- Core Guild Member Fetching
-- ============================================================================

function GuildMemberAPI:GetGuildMembers(forceRefresh)
    forceRefresh = forceRefresh or false
    
    local now = GetTime()
    local cacheValid = (now - self.cacheTimestamp) < self.cacheExpiry
    
    if not forceRefresh and cacheValid and #self.memberCache > 0 then
        addon.log.debug("Returning cached guild members: %d members", #self.memberCache)
        return self.memberCache
    end
    
    if not IsInGuild() then
        addon.log.warn("Player is not in a guild")
        return {}
    end
    
    -- Fetch from WoW API
    local members = self:_FetchGuildRoster()
    
    self.memberCache = members
    self.cacheTimestamp = now
    
    addon.log.debug("Guild members fetched: %d members", #members)
    
    return members
end

function GuildMemberAPI:_FetchGuildRoster()
    local members = {}
    
    -- WoW API: GetNumGuildMembers() returns total members
    local numMembers = GetNumGuildMembers()
    
    if not numMembers or numMembers == 0 then
        addon.log.warn("No guild members returned by API")
        return {}
    end
    
    -- Iterate through all guild members
    for i = 1, numMembers do
        local memberData = self:_GetMemberInfo(i)
        
        if memberData then
            table.insert(members, memberData)
        end
    end
    
    addon.log.debug("Fetched %d guild members from roster", #members)
    
    return members
end

function GuildMemberAPI:_GetMemberInfo(guildIndex)
    -- WoW API: GetGuildRosterInfo returns
    -- name, rank, rankIndex, level, class, zone, note, officernote, online,
    -- status, classFileName, achievementPoints, achievementRank, isMobile, ...
    local name, rank, rankIndex, level, class, zone, note, offnote, isOnline,
          _, classFileName, achievementPoints, achievementRank, isMobile = GetGuildRosterInfo(guildIndex)
    
    if not name then
        return nil
    end
    
    -- Roster names may carry the realm ("Name-Realm"); invites and group rosters use the short name
    name = name:match("^([^%-]+)") or name
    
    local memberData = {
        name = name,
        rank = rank,
        rankIndex = rankIndex or 0,
        level = level or 0,
        class = class or "Unknown",
        classFileName = classFileName or "WARRIOR",
        zone = zone or "Unknown",
        note = note or "",
        offnote = offnote or "",
        isOnline = isOnline or false,
        isMobile = isMobile or false,
        achievementPoints = achievementPoints or 0,
        achievementRank = achievementRank or 0,
        guildIndex = guildIndex,
    }
    
    return memberData
end

-- ============================================================================
-- Online Status Tracking
-- ============================================================================

function GuildMemberAPI:_RequestRosterUpdate()
    if C_GuildInfo and C_GuildInfo.GuildRoster then
        C_GuildInfo.GuildRoster()
    elseif GuildRoster then
        GuildRoster()
    end
end

function GuildMemberAPI:UpdateOnlineStatus(forceUpdate)
    forceUpdate = forceUpdate or false
    
    local now = GetTime()
    local shouldUpdate = self.lastStatusUpdate == 0 or (now - self.lastStatusUpdate) > self.statusUpdateInterval
    
    if not forceUpdate and not shouldUpdate then
        return false
    end
    
    self:_RequestRosterUpdate()
    
    -- Get fresh roster data to update online status
    self.onlineStatus = {}
    
    local members = self:_FetchGuildRoster()
    
    for _, memberData in ipairs(members) do
        self.onlineStatus[memberData.name] = {
            isOnline = memberData.isOnline,
            isMobile = memberData.isMobile,
            zone = memberData.zone,
            level = memberData.level,
            class = memberData.classFileName,
            className = memberData.class,
            timestamp = now,
        }
    end
    
    self.lastStatusUpdate = now
    
    addon.log.debug("Online status updated for %d members", #members)
    
    return true
end

function GuildMemberAPI:IsOnline(characterName)
    if not characterName then
        return false
    end
    
    local status = self.onlineStatus[characterName]
    
    if not status then
        -- Check cache expiry and update if needed
        self:UpdateOnlineStatus(true)
        status = self.onlineStatus[characterName]
    end
    
    return status and status.isOnline or false
end

function GuildMemberAPI:GetCharacterZone(characterName)
    if not characterName then
        return nil
    end
    
    local status = self.onlineStatus[characterName]
    
    if not status then
        return nil
    end
    
    return status.zone
end

function GuildMemberAPI:GetCharacterLevel(characterName)
    if not characterName then
        return 0
    end
    
    local status = self.onlineStatus[characterName]
    
    if not status then
        return 0
    end
    
    return status.level
end

-- ============================================================================
-- Query Functions
-- ============================================================================

function GuildMemberAPI:GetOnlineMembers()
    self:UpdateOnlineStatus()
    
    local onlineMembers = {}
    
    for characterName, status in pairs(self.onlineStatus) do
        if status.isOnline then
            table.insert(onlineMembers, {
                name = characterName,
                class = status.class,
                className = status.className,
                level = status.level,
                zone = status.zone,
            })
        end
    end
    
    -- Sort by name
    table.sort(onlineMembers, function(a, b)
        return a.name < b.name
    end)
    
    addon.log.debug("Found %d online members", #onlineMembers)
    
    return onlineMembers
end

function GuildMemberAPI:GetOnlineMembersByClass(className)
    self:UpdateOnlineStatus()
    
    local classMembers = {}
    
    for characterName, status in pairs(self.onlineStatus) do
        if status.isOnline and status.class == className then
            table.insert(classMembers, {
                name = characterName,
                class = status.class,
                level = status.level,
                zone = status.zone,
            })
        end
    end
    
    -- Sort by level descending, then by name
    table.sort(classMembers, function(a, b)
        if a.level ~= b.level then
            return a.level > b.level
        end
        return a.name < b.name
    end)
    
    return classMembers
end

function GuildMemberAPI:FindMemberByName(characterName)
    if not characterName then
        return nil
    end
    
    local members = self:GetGuildMembers()
    
    for _, memberData in ipairs(members) do
        if memberData.name == characterName then
            return memberData
        end
    end
    
    return nil
end

function GuildMemberAPI:IsMemberInGuild(characterName)
    if not characterName then
        return false
    end
    
    return self:FindMemberByName(characterName) ~= nil
end

function GuildMemberAPI:GetMemberCount()
    local members = self:GetGuildMembers()
    return #members
end

-- ============================================================================
-- Cache Management
-- ============================================================================

function GuildMemberAPI:ClearCache()
    self.memberCache = {}
    self.cacheTimestamp = 0
    self.onlineStatus = {}
    self.lastStatusUpdate = 0
    
    addon.log.debug("Guild member cache cleared")
end

function GuildMemberAPI:InvalidateCache()
    self.cacheExpiry = 0  -- Force refresh on next call
    addon.log.debug("Guild member cache invalidated")
end

-- ============================================================================
-- Player Character Detection
-- ============================================================================

function GuildMemberAPI:IsPlayerGuildMaster()
    if UnitIsGuildLeader then
        return UnitIsGuildLeader("player") and true or false
    end
    if IsGuildLeader then
        return IsGuildLeader() and true or false
    end

    if not GetGuildInfo then
        return false
    end
    local _, _, rankIndex = GetGuildInfo("player")
    return rankIndex == 0
end

function GuildMemberAPI:IsPlayerGuildOfficer()
    if self:IsPlayerGuildMaster() then
        return true
    end
    if C_GuildInfo and C_GuildInfo.IsGuildOfficer then
        return C_GuildInfo.IsGuildOfficer() and true or false
    end
    if UnitIsGuildOfficer then
        return UnitIsGuildOfficer("player") and true or false
    end
    if IsGuildOfficer then
        return IsGuildOfficer() and true or false
    end

    if not GetGuildInfo then
        return false
    end
    local _, _, rankIndex = GetGuildInfo("player")
    return rankIndex == 0 or rankIndex == 1
end

function GuildMemberAPI:GetPlayerName()
    return UnitName("player") or "Unknown"
end

function GuildMemberAPI:GetPlayerClass()
    local _, classFileName = UnitClass("player")
    return classFileName or "WARRIOR"
end

function GuildMemberAPI:GetPlayerZone()
    return GetMinimapZoneText() or "Unknown"
end

function GuildMemberAPI:GetPlayerLevel()
    return UnitLevel("player") or 1
end

-- ============================================================================
-- Export
-- ============================================================================

addon.GuildMemberAPI = GuildMemberAPI
addon.core.GuildMemberAPI = GuildMemberAPI

addon.log.debug("Guild member API wrapper loaded")

return GuildMemberAPI
