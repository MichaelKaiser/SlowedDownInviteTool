-- SlowedDownInviteTool - Character Assignment Database
-- Versioned Discord ID -> character mapping that is shared between all addon users of a guild.
--
-- Every change of the database raises the database version by one. The records changed by that
-- change carry the new version as "rev", so a peer that is at version X only needs the records
-- with rev > X to catch up (see character_sync.lua).
--
-- Deleted assignments are kept apart as store.deleted[<id>][<character>] = { name, rev }, so that
-- older data of other players does not bring them back.

local addonName, addon = ...

local STATUS_CONFIRMED = "confirmed"
local STATUS_UNCONFIRMED = "unconfirmed"
local STATUS_DELETED = "deleted"

local MAX_DISCORD_NAME_LENGTH = 40
-- A first and a last name of up to 12 letters each, which may take two bytes
local MAX_CHARACTER_NAME_LENGTH = 49

local CharacterDatabase = {
    STATUS_CONFIRMED = STATUS_CONFIRMED,
    STATUS_UNCONFIRMED = STATUS_UNCONFIRMED,
    STATUS_DELETED = STATUS_DELETED,
}

-- ============================================================================
-- Storage and normalization
-- ============================================================================

-- Every guild has its own database and version (see Storage:CharacterStore), so the store is
-- resolved on every access.
local function GetStore()
    return addon.Storage:CharacterStore()
end

local function NotifyChanged()
    local events = addon.events
    if type(events) == "table" and type(events.FireEvent) == "function" then
        events:FireEvent("CHARACTER_DB_CHANGED")
    end
end

function CharacterDatabase.IsValidDiscordId(id)
    return type(id) == "string" and id:match("^%d+$") ~= nil and #id >= 17 and #id <= 20
end

local function Trim(text)
    if type(text) ~= "string" then
        return nil
    end
    text = text:match("^%s*(.-)%s*$")
    return text ~= "" and text or nil
end

-- Roster and invite names are short names; a realm suffix is not part of a stored character.
function CharacterDatabase.NormalizeCharacterName(name)
    name = Trim(name)
    name = name and (name:match("^([^%-]+)") or name)
    if name and #name <= MAX_CHARACTER_NAME_LENGTH then
        return name
    end
    return nil
end

function CharacterDatabase.NormalizeDiscordName(name)
    name = Trim(name)
    if name and #name <= MAX_DISCORD_NAME_LENGTH then
        return name
    end
    return nil
end

local function IsValidStatus(status)
    return status == STATUS_CONFIRMED or status == STATUS_UNCONFIRMED
end

-- Character names are unique per Discord ID regardless of their case.
local function FindCharacterKey(characters, characterName)
    if not characters then
        return nil
    end
    if characters[characterName] then
        return characterName
    end
    local lowered = characterName:lower()
    for key in pairs(characters) do
        if key:lower() == lowered then
            return key
        end
    end
    return nil
end

-- ============================================================================
-- Merging
-- ============================================================================

local function MergeDeletion(store, id, characterName, discordName, rev)
    local entry = store.entries[id]
    local key = entry and FindCharacterKey(entry.chars, characterName)
    if key then
        if entry.chars[key].rev > rev then
            return false
        end
        entry.chars[key] = nil
        if not next(entry.chars) then
            store.entries[id] = nil
        end
    end
    local deleted = store.deleted[id] or {}
    deleted[FindCharacterKey(deleted, characterName) or characterName] = { name = discordName, rev = rev }
    store.deleted[id] = deleted
    return true
end

-- Applies one record. A higher rev wins; at the same rev a deletion wins over an assignment and
-- "confirmed" wins over "unconfirmed". With insertOnly an existing assignment is never touched,
-- which is what unconfirmed suggestions of other players must not be able to do.
local function MergeRecord(store, record, insertOnly)
    if type(record) ~= "table" or not CharacterDatabase.IsValidDiscordId(record.id)
        or not (IsValidStatus(record.status) or record.status == STATUS_DELETED) then
        return false
    end

    local rev = tonumber(record.rev)
    local discordName = CharacterDatabase.NormalizeDiscordName(record.name)
    local characterName = CharacterDatabase.NormalizeCharacterName(record.char)
    if not rev or not discordName or not characterName then
        return false
    end

    local deleted = store.deleted[record.id]
    local deletedKey = FindCharacterKey(deleted, characterName)
    if deletedKey and deleted[deletedKey].rev >= rev then
        return false
    end
    if record.status == STATUS_DELETED then
        return MergeDeletion(store, record.id, characterName, discordName, rev)
    end
    if deletedKey then
        deleted[deletedKey] = nil
    end

    local changed = false
    local entry = store.entries[record.id]
    if not entry then
        entry = { discordName = discordName, nameRev = rev, chars = {} }
        store.entries[record.id] = entry
        changed = true
    elseif not insertOnly and entry.discordName ~= discordName and rev > (entry.nameRev or 0) then
        entry.discordName = discordName
        entry.nameRev = rev
        changed = true
    end

    local key = FindCharacterKey(entry.chars, characterName)
    local existing = key and entry.chars[key]
    if not existing then
        entry.chars[characterName] = { status = record.status, rev = rev }
        return true
    end

    if insertOnly then
        return changed
    end
    if rev > existing.rev or (rev == existing.rev and record.status == STATUS_CONFIRMED
        and existing.status ~= STATUS_CONFIRMED) then
        existing.status = record.status
        existing.rev = rev
        changed = true
    end
    return changed
end

-- Merges records received from another player and returns how many of them changed something.
-- The database version is not touched; the caller decides when it has caught up.
function CharacterDatabase:ApplyRecords(records, insertOnly)
    local store = GetStore()
    local changed = 0
    for _, record in ipairs(records or {}) do
        if MergeRecord(store, record, insertOnly) then
            changed = changed + 1
        end
    end
    if changed > 0 then
        NotifyChanged()
    end
    return changed
end

-- ============================================================================
-- Version
-- ============================================================================

-- Records received ahead of a pending catch-up can carry a rev above the local version; a new
-- local change must still be newer than every record it may replace.
local function NextRev(store)
    local rev = store.version
    for _, entry in pairs(store.entries) do
        for _, assignment in pairs(entry.chars) do
            if assignment.rev > rev then
                rev = assignment.rev
            end
        end
    end
    for _, characters in pairs(store.deleted) do
        for _, deletion in pairs(characters) do
            if deletion.rev > rev then
                rev = deletion.rev
            end
        end
    end
    return rev + 1
end

function CharacterDatabase:GetVersion()
    return GetStore().version
end

function CharacterDatabase:SetVersionAtLeast(version)
    version = tonumber(version)
    local store = GetStore()
    if version and version > store.version then
        store.version = version
        return true
    end
    return false
end

-- All assignments and deletions that changed after the given version, oldest change first.
function CharacterDatabase:GetRecordsSince(version)
    version = tonumber(version) or 0
    local store = GetStore()
    local records = {}
    for id, entry in pairs(store.entries) do
        for characterName, assignment in pairs(entry.chars) do
            if assignment.rev > version then
                records[#records + 1] = {
                    id = id,
                    name = entry.discordName,
                    char = characterName,
                    status = assignment.status,
                    rev = assignment.rev,
                }
            end
        end
    end
    for id, characters in pairs(store.deleted) do
        for characterName, deletion in pairs(characters) do
            if deletion.rev > version then
                records[#records + 1] = {
                    id = id,
                    name = deletion.name,
                    char = characterName,
                    status = STATUS_DELETED,
                    rev = deletion.rev,
                }
            end
        end
    end
    table.sort(records, function(a, b)
        if a.rev ~= b.rev then
            return a.rev < b.rev
        end
        if a.id ~= b.id then
            return a.id < b.id
        end
        return a.char < b.char
    end)
    return records
end

-- ============================================================================
-- Local changes (each one raises the version once)
-- ============================================================================

function CharacterDatabase:HasAssignment(discordId, characterName)
    local entry = GetStore().entries[discordId]
    characterName = self.NormalizeCharacterName(characterName)
    return entry ~= nil and characterName ~= nil and FindCharacterKey(entry.chars, characterName) ~= nil
end

function CharacterDatabase:IsDeleted(discordId, characterName)
    characterName = self.NormalizeCharacterName(characterName)
    return characterName ~= nil and FindCharacterKey(GetStore().deleted[discordId], characterName) ~= nil
end

-- assignments: array of { id, char }. Deletes the known ones with one new version and returns
-- their number.
function CharacterDatabase:RemoveAssignments(assignments)
    if not addon.Storage:GuildKey() then
        return 0
    end
    local store = GetStore()
    local rev = NextRev(store)
    local removed = 0
    for _, assignment in ipairs(assignments) do
        if self:HasAssignment(assignment.id, assignment.char) and MergeRecord(store, {
            id = assignment.id, name = store.entries[assignment.id].discordName,
            char = assignment.char, status = STATUS_DELETED, rev = rev,
        }) then
            removed = removed + 1
        end
    end
    if removed > 0 then
        store.version = rev
        NotifyChanged()
    end
    return removed
end

-- Records a suggestion made by inviting a player; returns the new record, or nil when the
-- combination is already known (or invalid) and nothing has to be shared.
function CharacterDatabase:AddUnconfirmed(discordId, discordName, characterName)
    -- Without a guild there is nothing to store the suggestion in or to share it with
    if not addon.Storage:GuildKey() or not self.IsValidDiscordId(discordId)
        or self:HasAssignment(discordId, characterName) then
        return nil
    end

    local store = GetStore()
    local record = {
        id = discordId,
        name = discordName,
        char = characterName,
        status = STATUS_UNCONFIRMED,
        rev = NextRev(store),
    }
    if not MergeRecord(store, record) then
        return nil
    end

    store.version = record.rev
    record.name = self.NormalizeDiscordName(discordName)
    record.char = self.NormalizeCharacterName(characterName)
    NotifyChanged()
    return record
end

-- assignments: array of { id, name, char, status }. Adds the unknown ones with one new version and
-- returns their number.
function CharacterDatabase:AddAssignments(assignments)
    if not addon.Storage:GuildKey() then
        return 0
    end
    local store = GetStore()
    local rev = NextRev(store)
    local added = 0
    for _, assignment in ipairs(assignments) do
        if not self:HasAssignment(assignment.id, assignment.char) and MergeRecord(store, {
            id = assignment.id, name = assignment.name, char = assignment.char,
            status = assignment.status, rev = rev,
        }) then
            added = added + 1
        end
    end
    if added > 0 then
        store.version = rev
        NotifyChanged()
    end
    return added
end

-- Imports {["<discordId>"] = { discordName = "...", characters = { "..." } }}; everything imported
-- is confirmed. Invalid entries are skipped and reported in result.errors; result.assigned names
-- the newly added or confirmed characters in the order of the import.
function CharacterDatabase:ImportMappings(data)
    local result = { added = 0, updated = 0, unchanged = 0, errors = {}, assigned = {} }
    if type(data) ~= "table" then
        return nil, "invalid_format"
    end

    local store = GetStore()
    local rev = NextRev(store)
    local ids = {}
    for id in pairs(data) do
        ids[#ids + 1] = tostring(id)
    end
    table.sort(ids)

    local changedAny = false
    for _, id in ipairs(ids) do
        local item = data[id]
        local discordName = type(item) == "table" and self.NormalizeDiscordName(item.discordName)
        local characters = type(item) == "table" and item.characters
        if not self.IsValidDiscordId(id) or not discordName or type(characters) ~= "table" then
            result.errors[#result.errors + 1] = id
        else
            for _, characterName in ipairs(characters) do
                local normalized = self.NormalizeCharacterName(characterName)
                if not normalized then
                    result.errors[#result.errors + 1] = id
                else
                    local entry = store.entries[id]
                    local key = entry and FindCharacterKey(entry.chars, normalized)
                    local existing = key and entry.chars[key]
                    local nameChanged = entry and entry.discordName ~= discordName

                    if existing and existing.status == STATUS_CONFIRMED and not nameChanged then
                        result.unchanged = result.unchanged + 1
                    else
                        MergeRecord(store, {
                            id = id, name = discordName, char = normalized,
                            status = STATUS_CONFIRMED, rev = rev,
                        })
                        if existing then
                            result.updated = result.updated + 1
                        else
                            result.added = result.added + 1
                        end
                        if not existing or existing.status ~= STATUS_CONFIRMED then
                            result.assigned[#result.assigned + 1] = normalized
                        end
                        changedAny = true
                    end
                end
            end
        end
    end

    if changedAny then
        store.version = rev
        NotifyChanged()
    end
    return result
end

-- changes: array of { id, char, status }. Returns the number of assignments whose status changed
-- and the characters that are confirmed now.
function CharacterDatabase:SetStatuses(changes)
    local store = GetStore()
    local rev = NextRev(store)
    local changed = 0
    local confirmed = {}

    for _, change in ipairs(changes or {}) do
        local entry = store.entries[change.id]
        local key = entry and IsValidStatus(change.status) and FindCharacterKey(entry.chars, change.char or "")
        local assignment = key and entry.chars[key]
        if assignment and assignment.status ~= change.status then
            assignment.status = change.status
            assignment.rev = rev
            changed = changed + 1
            if change.status == STATUS_CONFIRMED then
                confirmed[#confirmed + 1] = key
            end
        end
    end

    if changed > 0 then
        store.version = rev
        NotifyChanged()
    end
    return changed, confirmed
end

-- ============================================================================
-- Queries
-- ============================================================================

-- Flat list for the management table: sorted by Discord name, then character.
function CharacterDatabase:GetRows()
    local rows = {}
    for id, entry in pairs(GetStore().entries) do
        for characterName, assignment in pairs(entry.chars) do
            rows[#rows + 1] = {
                id = id,
                discordName = entry.discordName,
                char = characterName,
                status = assignment.status,
                rev = assignment.rev,
            }
        end
    end
    table.sort(rows, function(a, b)
        local nameA, nameB = a.discordName:lower(), b.discordName:lower()
        if nameA ~= nameB then
            return nameA < nameB
        end
        if a.id ~= b.id then
            return a.id < b.id
        end
        return a.char:lower() < b.char:lower()
    end)
    return rows
end

-- Characters assigned to a Discord ID, confirmed ones first.
function CharacterDatabase:GetCharacters(discordId)
    local entry = discordId and GetStore().entries[discordId]
    local characters = {}
    if not entry then
        return characters
    end
    for characterName, assignment in pairs(entry.chars) do
        characters[#characters + 1] = { char = characterName, status = assignment.status }
    end
    table.sort(characters, function(a, b)
        if a.status ~= b.status then
            return a.status == STATUS_CONFIRMED
        end
        return a.char:lower() < b.char:lower()
    end)
    return characters
end

function CharacterDatabase:GetConfirmedAssignments()
    local confirmed = {}
    for _, row in ipairs(self:GetRows()) do
        if row.status == STATUS_CONFIRMED then
            confirmed[#confirmed + 1] = row
        end
    end
    return confirmed
end

addon.CharacterDatabase = CharacterDatabase
addon.core.CharacterDatabase = CharacterDatabase

return CharacterDatabase
