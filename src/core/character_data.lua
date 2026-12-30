-- SlowedDownInviteTool - Shared Character Data
-- The modules' view of the character assignments: everybody may read and suggest, only the guild
-- master may import and only players with the right "guild.manage" may confirm and delete.
-- Changes are shared with the guild.

local addonName, addon = ...

local CharacterData = {
    STATUS_CONFIRMED = "confirmed",
    STATUS_UNCONFIRMED = "unconfirmed",
}

local function Database()
    return addon.CharacterDatabase
end

-- Completes mains and twinks for newly assigned characters, see account_links.lua
local function LinkAccounts(characterNames)
    if addon.AccountLinks and #characterNames > 0 then
        addon.AccountLinks:Reconcile(characterNames)
    end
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
    if not addon.CharacterSync:ShareAssignment(discordId, discordName, characterName) then
        return false
    end
    -- Inviting needs no right, so without one a suggestion must not change tags
    if addon.Roles:CanAny({ "guild.manage", "guild.alts" }) then
        LinkAccounts({ characterName })
    end
    return true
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
        LinkAccounts(result.assigned)
    end
    return result, reason
end

-- changes: array of { id, char, status }. Returns the number of changed assignments,
-- or false and "forbidden".
function CharacterData:SetStatuses(changes)
    if not addon.Roles:Can("guild.manage") then
        return false, "forbidden"
    end

    local changed, confirmed = Database():SetStatuses(changes)
    if changed > 0 then
        addon.CharacterSync:Publish()
        LinkAccounts(confirmed)
    end
    return changed
end

-- Deletes an assignment; returns true, or false and a reason.
function CharacterData:Remove(discordId, characterName)
    if not addon.Roles:Can("guild.manage") then
        return false, "forbidden"
    end

    if Database():RemoveAssignments({ { id = discordId, char = characterName } }) == 0 then
        return false, "unknown"
    end
    addon.CharacterSync:Publish()
    if addon.AccountLinks then
        addon.AccountLinks:Removed(discordId, characterName)
    end
    return true
end

addon.CharacterData = CharacterData
addon.core.CharacterData = CharacterData
