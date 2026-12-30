-- SlowedDownInviteTool - Tag Database
-- Tag definitions, the tags given to characters and the main of every twink, per guild. Every record
-- carries the time of its last change; when two versions meet, the newer one wins (see tag_sync.lua).
--
-- Records as they are stored and sent:
--   T,<id>,<stamp>,<deleted>,<name>,<description>,<right>+<right>,<rank>+<rank>
--   C,<character>,<stamp>,<tag id>+<tag id>
--   A,<twink>,<stamp>,<main, empty when unassigned>

local addonName, addon = ...

local MAX_TAGS = 20
local MAX_NAME_LENGTH = 30
local MAX_DESCRIPTION_LENGTH = 80
-- A record has to fit into one addon message together with its header
local MAX_RECORD_LENGTH = 225
local MAX_CLOCK_SKEW = 600
-- Stands for the officer rights of former releases as long as the guild master has not changed it
local DEFAULT_TAG_ID = "officer"
-- Tags that mark mains and twinks; they can be neither renamed nor deleted
local ALT_TAGS = { main = "Main", twink = "Twink" }

local TagDatabase = {
    DEFAULT_TAG_ID = DEFAULT_TAG_ID,
    MAX_TAGS = MAX_TAGS,
}

local Escape, Unescape, Split = addon.Comm.Escape, addon.Comm.Unescape, addon.Comm.Split

local function Store()
    return addon.Storage:TagStore()
end

local function Now()
    return (_G.GetServerTime or _G.time or os.time)()
end

local function NotifyChanged()
    addon.events:FireEvent("TAGS_CHANGED")
end

local function SortedKeys(set)
    local keys = {}
    for key in pairs(set or {}) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

local function CopySet(set)
    local copy = {}
    for key, value in pairs(set or {}) do
        copy[key] = value or nil
    end
    return copy
end

local function CharacterName(name)
    return addon.CharacterDatabase.NormalizeCharacterName(name)
end

-- ============================================================================
-- Encoding
-- ============================================================================

local function EncodeTag(id, tag)
    -- "guild." is left out, so a tag with all rights still fits into one message
    local rights = {}
    for index, right in ipairs(SortedKeys(tag.perms)) do
        rights[index] = right:gsub("^guild%.", "")
    end
    return table.concat({
        "T", id, tostring(tag.stamp), tag.deleted and "1" or "0",
        Escape(tag.name or ""), Escape(tag.description or ""),
        table.concat(rights, "+"), table.concat(SortedKeys(tag.ranks), "+"),
    }, ",")
end

local function EncodeCharacter(entry)
    return table.concat({
        "C", Escape(entry.name), tostring(entry.stamp), table.concat(SortedKeys(entry.tags), "+"),
    }, ",")
end

local function EncodeLink(link)
    return table.concat({ "A", Escape(link.name), tostring(link.stamp), Escape(link.main) }, ",")
end

local ENCODERS = {
    T = function(key, value) return EncodeTag(key, value) end,
    C = function(_, value) return EncodeCharacter(value) end,
    A = function(_, value) return EncodeLink(value) end,
}
local TABLES = { T = "tags", C = "chars", A = "links" }

local function ParseSet(text, convert)
    local set = {}
    for item in text:gmatch("[^+]+") do
        local value = convert(item)
        if value == nil then
            return nil
        end
        set[value] = true
    end
    return set
end

local function ParseTagId(text)
    if #text <= 16 and text:match("^%w+$") then
        return text
    end
    return nil
end

local function ParseRight(text)
    local right = text:match("^[%a%.]+$")
    if right and not right:find(".", 1, true) then
        return "guild." .. right
    end
    return right
end

local function ParseRank(text)
    local index = tonumber(text)
    if index and index >= 0 and index <= 20 and index % 1 == 0 then
        return index
    end
    return nil
end

local function ParseStamp(text)
    local stamp = tonumber(text)
    -- A stamp far in the future could never be replaced again
    if stamp and stamp > 0 and stamp <= Now() + MAX_CLOCK_SKEW then
        return stamp
    end
    return nil
end

-- Returns the kind ("T", "C" or "A"), the key and the value of a record, or nil.
local function DecodeRecord(text)
    if type(text) ~= "string" then
        return nil
    end
    local fields = Split(text, ",")
    local stamp = ParseStamp(fields[3])
    if not stamp then
        return nil
    end

    if fields[1] == "T" and #fields == 8 then
        local id = ParseTagId(fields[2])
        local name, description = Unescape(fields[5]), Unescape(fields[6])
        local perms, ranks = ParseSet(fields[7], ParseRight), ParseSet(fields[8], ParseRank)
        local deleted = fields[4] == "1"
        if not id or not perms or not ranks or #name > MAX_NAME_LENGTH
            or #description > MAX_DESCRIPTION_LENGTH or (not deleted and name == "") then
            return nil
        end
        if deleted then
            return "T", id, { deleted = true, stamp = stamp }
        end
        return "T", id, { name = name, description = description, perms = perms, ranks = ranks, stamp = stamp }
    end

    if fields[1] == "C" and #fields == 4 then
        local name = CharacterName(Unescape(fields[2]))
        local tags = ParseSet(fields[4], ParseTagId)
        if not name or not tags then
            return nil
        end
        return "C", name:lower(), { name = name, tags = tags, stamp = stamp }
    end

    if fields[1] == "A" and #fields == 4 then
        local name = CharacterName(Unescape(fields[2]))
        local main = Unescape(fields[4])
        main = main == "" and "" or CharacterName(main)
        if not name or not main then
            return nil
        end
        return "A", name:lower(), { name = name, main = main, stamp = stamp }
    end
    return nil
end

-- ============================================================================
-- Merging and comparing
-- ============================================================================

-- Returns how many records changed something. A newer record wins; at the same time the
-- greater one does, so that all clients end up with the same state.
function TagDatabase:ApplyRecords(records)
    if not addon.Storage:GuildKey() then
        return 0
    end
    local store = Store()
    local changed = 0
    for _, encoded in ipairs(records) do
        local kind, key, value = DecodeRecord(encoded)
        if kind then
            local target = store[TABLES[kind]]
            local existing = target[key]
            local replaces = not existing or value.stamp > existing.stamp
            if existing and value.stamp == existing.stamp then
                replaces = encoded > ENCODERS[kind](key, existing)
            end
            if replaces then
                target[key] = value
                changed = changed + 1
            end
        end
    end
    if changed > 0 then
        NotifyChanged()
    end
    return changed
end

-- All stored records, in a stable order.
function TagDatabase:GetRecords()
    local store = Store()
    local records = {}
    for _, kind in ipairs({ "T", "C", "A" }) do
        local entries = store[TABLES[kind]]
        for _, key in ipairs(SortedKeys(entries)) do
            records[#records + 1] = ENCODERS[kind](key, entries[key])
        end
    end
    return records
end

-- "<number of records>-<checksum>": equal digests mean equal data.
function TagDatabase:GetDigest()
    local records = self:GetRecords()
    local hash = 0
    for _, record in ipairs(records) do
        for index = 1, #record do
            hash = (hash * 31 + record:byte(index)) % 2147483647
        end
    end
    return #records .. "-" .. hash
end

-- Time of the newest change, 0 without any record.
function TagDatabase:GetLatestStamp()
    local store = Store()
    local latest = 0
    for _, records in ipairs({ store.tags, store.chars, store.links }) do
        for _, record in pairs(records) do
            latest = math.max(latest, record.stamp)
        end
    end
    return latest
end

-- ============================================================================
-- Queries
-- ============================================================================

local function CopyTag(id, tag)
    return {
        id = id,
        name = tag.name,
        description = tag.description or "",
        perms = CopySet(tag.perms),
        ranks = CopySet(tag.ranks),
        officerRanks = tag.officerRanks == true,
    }
end

local function DefaultTag()
    return {
        name = addon.L.TAG_DEFAULT_OFFICER,
        description = addon.L.TAG_DEFAULT_OFFICER_DESC,
        perms = { ["guild.manage"] = true, ["guild.professions"] = true, ["guild.versions"] = true },
        ranks = {},
        officerRanks = true,
    }
end

-- Id of the "main" or "twink" tag: a tag of that name the guild already had is used.
local function AltTagId(kind)
    local stored = Store().tags
    if not (stored[kind] and not stored[kind].deleted) then
        for id, tag in pairs(stored) do
            if not tag.deleted and tag.name:lower() == kind then
                return id
            end
        end
    end
    return kind
end

local function IsAltTag(id)
    return id == AltTagId("main") or id == AltTagId("twink")
end

-- All tags, sorted by name. officerRanks marks the untouched default tag, which belongs to
-- the officer ranks of the guild.
function TagDatabase:GetTags()
    local tags = {}
    local stored = Store().tags
    for id, tag in pairs(stored) do
        if not tag.deleted then
            tags[#tags + 1] = CopyTag(id, tag)
        end
    end
    if addon.Storage:GuildKey() then
        if not stored[DEFAULT_TAG_ID] then
            tags[#tags + 1] = CopyTag(DEFAULT_TAG_ID, DefaultTag())
        end
        for kind, name in pairs(ALT_TAGS) do
            if AltTagId(kind) == kind and not (stored[kind] and not stored[kind].deleted) then
                tags[#tags + 1] = CopyTag(kind, {
                    name = name, description = addon.L("TAG_" .. kind:upper() .. "_DESC"), perms = {}, ranks = {},
                })
            end
        end
    end
    local mainId, twinkId = AltTagId("main"), AltTagId("twink")
    for _, tag in ipairs(tags) do
        tag.protected = tag.id == mainId or tag.id == twinkId
    end
    table.sort(tags, function(a, b)
        local nameA, nameB = a.name:lower(), b.name:lower()
        if nameA ~= nameB then
            return nameA < nameB
        end
        return a.id < b.id
    end)
    return tags
end

function TagDatabase:GetTag(id)
    for _, tag in ipairs(self:GetTags()) do
        if tag.id == id then
            return tag
        end
    end
    return nil
end

local function ManualTags(tags, characterName)
    local name = CharacterName(characterName)
    local entry = name and Store().chars[name:lower()]
    local manual = {}
    if entry then
        for _, tag in ipairs(tags) do
            manual[tag.id] = entry.tags[tag.id] or nil
        end
    end
    return manual
end

-- Set of the tag ids given to the character by hand.
function TagDatabase:GetCharacterTags(characterName)
    return ManualTags(self:GetTags(), characterName)
end

-- Effective tags of a character as {[id] = "rank" | "manual"}; "rank" tags follow the guild rank
-- and cannot be removed from the character.
function TagDatabase:GetEffectiveTags(characterName, rankIndex, isOfficerRank)
    local tags = self:GetTags()
    local manual = ManualTags(tags, characterName)
    local effective = {}
    for _, tag in ipairs(tags) do
        if (rankIndex and tag.ranks[rankIndex]) or (tag.officerRanks and isOfficerRank) then
            effective[tag.id] = "rank"
        elseif manual[tag.id] then
            effective[tag.id] = "manual"
        end
    end
    return effective
end

function TagDatabase:HasPermission(characterName, rankIndex, isOfficerRank, right)
    local effective = self:GetEffectiveTags(characterName, rankIndex, isOfficerRank)
    for _, tag in ipairs(self:GetTags()) do
        if effective[tag.id] and tag.perms[right] then
            return true
        end
    end
    return false
end

-- "main" or "twink" from the tags of a character, or nil. Tags given by hand count before those
-- of the rank, so a change is not undone by a rank rule. tags: GetTags(), for many characters
function TagDatabase:GetAltRole(characterName, rankIndex, tags)
    tags = tags or self:GetTags()
    local manual = ManualTags(tags, characterName)
    local ids = { main = AltTagId("main"), twink = AltTagId("twink") }
    if manual[ids.main] then
        return "main"
    elseif manual[ids.twink] then
        return "twink"
    end
    for _, kind in ipairs({ "main", "twink" }) do
        for _, tag in ipairs(tags) do
            if tag.id == ids[kind] and rankIndex and tag.ranks[rankIndex] then
                return kind
            end
        end
    end
    return nil
end

-- Name of the main a twink is assigned to, or nil.
function TagDatabase:GetMain(characterName)
    local name = CharacterName(characterName)
    local link = name and Store().links[name:lower()]
    return link and link.main ~= "" and link.main or nil
end

-- true once the main of a character was removed; such a character is not assigned again by itself.
function TagDatabase:IsUnassigned(characterName)
    local name = CharacterName(characterName)
    local link = name and Store().links[name:lower()]
    return link ~= nil and link.main == ""
end

-- Names of the twinks assigned to a main, sorted.
function TagDatabase:GetTwinks(mainName)
    local main = CharacterName(mainName)
    local twinks = {}
    for _, link in pairs(Store().links) do
        if main and link.main:lower() == main:lower() then
            twinks[#twinks + 1] = link.name
        end
    end
    table.sort(twinks)
    return twinks
end

-- ============================================================================
-- Local changes (each one returns the record to share, or nil and a reason)
-- ============================================================================

local function NextStamp(existing)
    return math.max(Now(), existing and existing.stamp + 1 or 0)
end

local function Trim(text)
    return type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
end

local function NewTagId(store)
    local id
    repeat
        id = string.format("t%06x", math.random(0, 16777215))
    until not store.tags[id]
    return id
end

-- definition = { id (nil for a new tag), name, description, perms = set, ranks = set }
function TagDatabase:SaveTag(definition)
    if not addon.Storage:GuildKey() then
        return nil, "no_guild"
    end
    local name, description = Trim(definition.name), Trim(definition.description)
    if name == "" or #name > MAX_NAME_LENGTH then
        return nil, "invalid_name"
    end
    for kind in pairs(ALT_TAGS) do
        if definition.id == AltTagId(kind) and name:lower() ~= kind then
            return nil, "protected"
        end
    end
    if #description > MAX_DESCRIPTION_LENGTH then
        return nil, "too_long"
    end

    local count = 0
    for _, tag in ipairs(self:GetTags()) do
        if tag.id ~= definition.id then
            count = count + 1
            if tag.name:lower() == name:lower() then
                return nil, "duplicate_name"
            end
        end
    end
    if count >= MAX_TAGS then
        return nil, "too_many"
    end

    local store = Store()
    local id = definition.id or NewTagId(store)
    local tag = {
        name = name,
        description = description,
        perms = CopySet(definition.perms),
        ranks = CopySet(definition.ranks),
        stamp = NextStamp(store.tags[id]),
    }
    local record = EncodeTag(id, tag)
    if #record > MAX_RECORD_LENGTH then
        return nil, "too_long"
    end
    store.tags[id] = tag
    NotifyChanged()
    return record, id
end

function TagDatabase:DeleteTag(id)
    if not self:GetTag(id) then
        return nil, "unknown_tag"
    end
    if IsAltTag(id) then
        return nil, "protected"
    end
    local store = Store()
    local tombstone = { deleted = true, stamp = NextStamp(store.tags[id]) }
    store.tags[id] = tombstone
    NotifyChanged()
    return EncodeTag(id, tombstone)
end

-- tagIds: set of the tags the character gets by hand
function TagDatabase:SetCharacterTags(characterName, tagIds)
    local name = CharacterName(characterName)
    if not name or not addon.Storage:GuildKey() then
        return nil, "invalid_character"
    end
    local wanted = {}
    for _, tag in ipairs(self:GetTags()) do
        wanted[tag.id] = tagIds[tag.id] and true or nil
    end
    local current = self:GetCharacterTags(name)
    if table.concat(SortedKeys(wanted), "+") == table.concat(SortedKeys(current), "+") then
        return nil, "unchanged"
    end

    local store = Store()
    local key = name:lower()
    local entry = { name = name, tags = wanted, stamp = NextStamp(store.chars[key]) }
    local record = EncodeCharacter(entry)
    if #record > MAX_RECORD_LENGTH then
        return nil, "too_long"
    end
    store.chars[key] = entry
    NotifyChanged()
    return record
end

-- Tags a character as "main" or "twink" and removes the other of both tags.
function TagDatabase:SetAltRole(characterName, role)
    local tagIds = self:GetCharacterTags(characterName)
    tagIds[AltTagId("main")] = role == "main" or nil
    tagIds[AltTagId("twink")] = role == "twink" or nil
    return self:SetCharacterTags(characterName, tagIds)
end

-- Assigns a twink to a main; nil removes the assignment.
function TagDatabase:SetMain(twinkName, mainName)
    local name = CharacterName(twinkName)
    local main = mainName and CharacterName(mainName) or ""
    if not name or (mainName and main == "") or not addon.Storage:GuildKey() then
        return nil, "invalid_character"
    end
    if (self:GetMain(name) or "") == main then
        return nil, "unchanged"
    end
    local store = Store()
    local key = name:lower()
    local link = { name = name, main = main, stamp = NextStamp(store.links[key]) }
    store.links[key] = link
    NotifyChanged()
    return EncodeLink(link)
end

addon.TagDatabase = TagDatabase
addon.core.TagDatabase = TagDatabase

return TagDatabase
