-- SlowedDownInviteTool - Guild Roles and Permissions
-- Rights come from the tags of a character (see tag_database.lua); the guild master has all.

local addonName, addon = ...

-- Rights that tags can grant, with the module that uses them
local RIGHTS = {
    { id = "guild.meeting", module = "invite", labelKey = "RIGHT_GUILD_MEETING" },
    { id = "guild.manage", module = "guild", labelKey = "RIGHT_GUILD_MANAGE" },
    { id = "guild.tags", module = "guild", labelKey = "RIGHT_GUILD_TAGS" },
    { id = "guild.professions", module = "guild", labelKey = "RIGHT_GUILD_PROFESSIONS" },
    { id = "guild.alts", module = "alts", labelKey = "RIGHT_GUILD_ALTS" },
    -- No further dots: tag records leave out "guild." and add it again (see tag_database.lua)
    { id = "guild.articles", module = "news", labelKey = "RIGHT_GUILD_ARTICLES" },
    { id = "guild.articledelete", module = "news", labelKey = "RIGHT_GUILD_ARTICLE_DELETE" },
    -- Without a module: the right belongs to the window itself
    { id = "guild.versions", labelKey = "RIGHT_GUILD_VERSIONS" },
}

-- Reserved for the guild master; no tag can grant them
local GUILD_MASTER_RIGHTS = { ["tags.manage"] = true, ["guild.import"] = true }

local GRANTABLE = {}
for _, right in ipairs(RIGHTS) do
    GRANTABLE[right.id] = true
end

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

function Roles:GetRights()
    return RIGHTS
end

local function OwnName()
    return addon.GuildMemberAPI.GetCharacterName("player")
end

function Roles:Can(action)
    local role = self:GetGuildRole()
    if role == "gm" then
        return GRANTABLE[action] == true or GUILD_MASTER_RIGHTS[action] == true
    end
    if not GRANTABLE[action] or (role ~= "officer" and role ~= "member") then
        return false
    end
    local rankIndex
    if GetGuildInfo then
        rankIndex = select(3, GetGuildInfo("player"))
    end
    return addon.TagDatabase:HasPermission(OwnName(), rankIndex, role == "officer", action)
end

function Roles:CanAny(actions)
    for _, action in ipairs(actions) do
        if self:Can(action) then
            return true
        end
    end
    return false
end

-- Like Can, for the sender of an addon message.
function Roles:CanSender(sender, action)
    local rankIndex = sender and FindRankIndex(sender)
    if not rankIndex then
        return false
    end
    if rankIndex == 0 then
        return GRANTABLE[action] == true or GUILD_MASTER_RIGHTS[action] == true
    end
    return GRANTABLE[action] == true
        and addon.TagDatabase:HasPermission(sender, rankIndex, IsOfficerRank(rankIndex), action)
end

-- Effective tags of a guild member, see TagDatabase:GetEffectiveTags.
function Roles:GetMemberTags(characterName, rankIndex)
    local own = OwnName()
    local isOfficer
    if own and characterName and characterName:lower() == own:lower() then
        isOfficer = self:GetGuildRole() == "officer"
    else
        isOfficer = rankIndex ~= nil and rankIndex > 0 and IsOfficerRank(rankIndex)
    end
    return addon.TagDatabase:GetEffectiveTags(characterName, rankIndex, isOfficer)
end

function Roles:IsOfficerRank(rankIndex)
    return rankIndex > 0 and IsOfficerRank(rankIndex)
end

-- Ranks of the own guild as { index (0 = guild master), name }.
function Roles:GetGuildRanks()
    local ranks = {}
    if GuildControlGetNumRanks and GuildControlGetRankName then
        for number = 1, (GuildControlGetNumRanks()) or 0 do
            ranks[#ranks + 1] = { index = number - 1, name = GuildControlGetRankName(number) or "" }
        end
    end
    if #ranks > 0 or not GetNumGuildMembers or not GetGuildRosterInfo then
        return ranks
    end

    local names = {}
    for index = 1, (GetNumGuildMembers()) or 0 do
        local _, rankName, rankIndex = GetGuildRosterInfo(index)
        if rankIndex and not names[rankIndex] then
            names[rankIndex] = true
            ranks[#ranks + 1] = { index = rankIndex, name = rankName or "" }
        end
    end
    table.sort(ranks, function(a, b)
        return a.index < b.index
    end)
    return ranks
end

-- Fires ROLE_CHANGED when the role or one of the own rights differs from the last check.
function Roles:Refresh()
    local role = self:GetGuildRole()
    local state = { role }
    for _, right in ipairs(RIGHTS) do
        if self:Can(right.id) then
            state[#state + 1] = right.id
        end
    end
    state = table.concat(state, ",")
    if state == self.state then
        return false
    end
    local previous = self.role
    self.role, self.state = role, state
    addon.events:FireEvent("ROLE_CHANGED", role, previous)
    return true
end

function Roles:Start()
    for _, eventName in ipairs({
        "GUILD_ROSTER_CHANGED", "GUILD_STATUS_CHANGED", "PLAYER_ZONE_CHANGED", "TAGS_CHANGED",
    }) do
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
