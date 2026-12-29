-- SlowedDownInviteTool - Guild Roles and Permissions

local addonName, addon = ...

local PERMISSIONS = {
    ["guild.manage"] = { gm = true, officer = true },
    ["guild.meeting"] = { gm = true },
}

-- Index of "speak in officer chat" in the rank permissions of the client
local OFFICER_CHAT_FLAG = 4

local Roles = { role = nil }

local function ShortName(name)
    return (name:match("^([^%-]+)") or name):lower()
end

-- Rank index of a guild member, or nil when the roster does not list the name. Among namesakes
-- of other realms the least privileged one counts.
local function FindRankIndex(sender)
    if not GetNumGuildMembers or not GetGuildRosterInfo then
        return nil
    end
    local fullName, shortName = sender:lower(), ShortName(sender)
    local found
    for index = 1, (GetNumGuildMembers()) or 0 do
        local name, _, rankIndex = GetGuildRosterInfo(index)
        if name and rankIndex then
            if name:lower() == fullName then
                return rankIndex
            end
            if ShortName(name) == shortName and (not found or rankIndex > found) then
                found = rankIndex
            end
        end
    end
    return found
end

-- The client only answers "is officer" for the own character. For others the permissions of
-- their rank decide; without that information the rank below the guild master counts.
local function IsOfficerRank(rankIndex)
    local getFlags = C_GuildInfo and C_GuildInfo.GuildControlGetRankFlags
    if getFlags then
        local ok, flags = pcall(getFlags, rankIndex + 1)
        if ok and type(flags) == "table" then
            for _, allowed in pairs(flags) do
                if allowed then
                    return flags[OFFICER_CHAT_FLAG] and true or false
                end
            end
        end
    end
    return rankIndex == 1
end

-- Returns "gm", "officer", "member", "none" (no guild) or "unknown" (guild data not loaded yet).
function Roles:GetGuildRole()
    if not IsInGuild or not IsInGuild() then
        return "none"
    end
    if GetGuildInfo and not GetGuildInfo("player") then
        return "unknown"
    end
    local guildAPI = addon.GuildMemberAPI:new()
    if guildAPI:IsPlayerGuildMaster() then
        return "gm"
    end
    return guildAPI:IsPlayerGuildOfficer() and "officer" or "member"
end

function Roles:Can(action)
    local allowed = PERMISSIONS[action]
    return allowed ~= nil and allowed[self:GetGuildRole()] == true
end

-- Like Can, for the sender of an addon message.
function Roles:CanSender(sender, action)
    local allowed = PERMISSIONS[action]
    local rankIndex = allowed and sender and FindRankIndex(sender)
    if not rankIndex then
        return false
    end
    local role = rankIndex == 0 and "gm" or (IsOfficerRank(rankIndex) and "officer" or "member")
    return allowed[role] == true
end

-- Fires ROLE_CHANGED when the role differs from the last check.
function Roles:Refresh()
    local role = self:GetGuildRole()
    if role == self.role then
        return false
    end
    local previous = self.role
    self.role = role
    addon.events:FireEvent("ROLE_CHANGED", role, previous)
    return true
end

function Roles:Start()
    for _, eventName in ipairs({ "GUILD_ROSTER_CHANGED", "GUILD_STATUS_CHANGED", "PLAYER_ZONE_CHANGED" }) do
        addon.events:Register("core.roles", eventName, function()
            self:Refresh()
        end)
    end
    self:Refresh()

    if self.role == "unknown" then
        if C_GuildInfo and C_GuildInfo.GuildRoster then
            C_GuildInfo.GuildRoster()
        elseif GuildRoster then
            GuildRoster()
        end
    end
end

addon.Roles = Roles
addon.core.Roles = Roles
