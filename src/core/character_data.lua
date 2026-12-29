-- SlowedDownInviteTool - Shared Character Data
-- The modules' view of the character assignments: everybody may read and suggest, only the guild
-- master may import and only players with the right "guild.manage" may confirm. Changes are
-- shared with the guild.

local addonName, addon = ...

local CharacterData = {
    STATUS_CONFIRMED = "confirmed",
    STATUS_UNCONFIRMED = "unconfirmed",
}

local function Database()
    return addon.CharacterDatabase
end

function CharacterData.IsValidDiscordId(id)
    return Database().IsValidDiscordId(id)
end

function CharacterData.NormalizeCharacterName(name)
    return Database().NormalizeCharacterName(name)
end

function CharacterData.NormalizeDiscordName(name)
    return Database().NormalizeDiscordName(name)
end

function CharacterData:GetRows()
    return Database():GetRows()
end

function CharacterData:GetCharacters(discordId)
    return Database():GetCharacters(discordId)
end

function CharacterData:HasAssignment(discordId, characterName)
    return Database():HasAssignment(discordId, characterName)
end

-- Adds an unconfirmed assignment; returns false when the combination is already known or invalid.
function CharacterData:Suggest(discordId, discordName, characterName)
    return addon.CharacterSync:ShareAssignment(discordId, discordName, characterName)
end

-- records: {["<discordId>"] = { discordName = "...", characters = { "..." } }}, all confirmed.
-- Returns the result of CharacterDatabase:ImportMappings, or false/nil and a reason.
function CharacterData:Import(records)
    if not addon.Roles:Can("guild.import") then
        return false, "forbidden"
    end

    local result, reason = Database():ImportMappings(records)
    if result and result.added + result.updated > 0 then
        addon.CharacterSync:Publish()
    end
    return result, reason
end

-- changes: array of { id, char, status }. Returns the number of changed assignments,
-- or false and "forbidden".
function CharacterData:SetStatuses(changes)
    if not addon.Roles:Can("guild.manage") then
        return false, "forbidden"
    end

    local changed = Database():SetStatuses(changes)
    if changed > 0 then
        addon.CharacterSync:Publish()
    end
    return changed
end

addon.CharacterData = CharacterData
addon.core.CharacterData = CharacterData
