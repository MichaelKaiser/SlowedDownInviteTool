-- SlowedDownInviteTool - Character Database Synchronization
-- Keeps the character database of all online addon users up to date through the guild addon channel.
--
-- Messages (all in the GUILD channel; ":" separates fields, addressed messages carry the target name):
--   DBQ:<version>                      a player asks for databases newer than <version>
--   DBV:<target>:<version>             answer: "my database is at <version>"
--   DBR:<provider>:<from>              the requester asks <provider> for all changes after <from>
--   DBD:<target>:<i>/<n>:<version>:<records>   chunk i of n of the changes, ending at <version>
--   DBU:<version>                      an officer changed the database; peers that are behind catch up
--   DBA:<version>:<record>             unconfirmed assignment found while inviting

local addonName, addon = ...

local PREFIX = "SDIT"
local MAX_MESSAGE_LENGTH = 240
-- How long a new player collects answers before asking the best one for the changes
local OFFER_WINDOW = 2
-- Delay before the login query; the guild data is not available right after the login
local LOGIN_DELAY = 10
-- Addon messages are throttled by the client, so bulk data is sent with a gap
local SEND_INTERVAL = 0.15

local CharacterSync = {
    outbox = {},
    pumping = false,
    offers = nil,
    expectedProvider = nil,
}

-- ============================================================================
-- Helpers
-- ============================================================================

local function After(delay, callback)
    local timer = _G.C_Timer
    if timer and timer.After then
        timer.After(delay, callback)
    else
        callback()
    end
end

local function GetShortName(name)
    return name and (name:match("^([^%-]+)") or name)
end

local function GetPlayerName()
    return UnitName and UnitName("player")
end

local function IsSameName(a, b)
    return a ~= nil and b ~= nil and a:lower() == b:lower()
end

local function Escape(text)
    return (tostring(text):gsub("[%%:;,|~%c]", function(char)
        return string.format("%%%02X", char:byte())
    end))
end

local function Unescape(text)
    return (text:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end))
end

local function Split(text, separator)
    local parts, start = {}, 1
    while true do
        local found = text:find(separator, start, true)
        if not found then
            parts[#parts + 1] = text:sub(start)
            return parts
        end
        parts[#parts + 1] = text:sub(start, found - 1)
        start = found + #separator
    end
end

local function EncodeRecord(record)
    return table.concat({
        Escape(record.id),
        Escape(record.name),
        Escape(record.char),
        record.status == "confirmed" and "C" or "U",
        tostring(record.rev),
    }, ",")
end

local function DecodeRecord(text)
    local fields = Split(text, ",")
    if #fields ~= 5 or (fields[4] ~= "C" and fields[4] ~= "U") then
        return nil
    end
    return {
        id = Unescape(fields[1]),
        name = Unescape(fields[2]),
        char = Unescape(fields[3]),
        status = fields[4] == "C" and "confirmed" or "unconfirmed",
        rev = tonumber(fields[5]),
    }
end

local function RegisterPrefix()
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or _G.RegisterAddonMessagePrefix
    if not register then
        return true
    end
    local ok, result = pcall(register, PREFIX)
    return ok and result ~= false
end

local function SendAddonMessage(message)
    local send = C_ChatInfo and C_ChatInfo.SendAddonMessage or _G.SendAddonMessage
    if not send then
        return false
    end
    local ok, result = pcall(send, PREFIX, message, "GUILD")
    if not ok or result == false then
        addon.log.warn("Could not send character database message: %s", tostring(result))
        return false
    end
    return true
end

local function GetDatabase()
    return addon.CharacterDatabase
end

-- ============================================================================
-- Sending
-- ============================================================================

function CharacterSync:Send(message)
    self.outbox[#self.outbox + 1] = message
    return self:_Pump()
end

function CharacterSync:_Pump()
    if self.pumping then
        return
    end
    self.pumping = true
    while #self.outbox > 0 do
        SendAddonMessage(table.remove(self.outbox, 1))
        if #self.outbox > 0 and _G.C_Timer and _G.C_Timer.After then
            return After(SEND_INTERVAL, function()
                self.pumping = false
                self:_Pump()
            end)
        end
    end
    self.pumping = false
end

-- Splits the records into messages of an acceptable size.
function CharacterSync:_BuildDeltaMessages(requester, records, version)
    local budget = MAX_MESSAGE_LENGTH - #("DBD:" .. Escape(requester) .. ":999/999:" .. version .. ":")
    local chunks, current, length = {}, {}, 0

    for _, record in ipairs(records) do
        local encoded = EncodeRecord(record)
        if #encoded <= budget then
            if length + #encoded + 1 > budget and #current > 0 then
                chunks[#chunks + 1] = current
                current, length = {}, 0
            end
            current[#current + 1] = encoded
            length = length + #encoded + 1
        end
    end
    if #current > 0 or #chunks == 0 then
        chunks[#chunks + 1] = current
    end

    local messages = {}
    for index, chunk in ipairs(chunks) do
        messages[index] = string.format("DBD:%s:%d/%d:%d:%s", Escape(requester), index, #chunks,
            version, table.concat(chunk, ";"))
    end
    return messages
end

function CharacterSync:_SendDelta(requester, fromVersion)
    local database = GetDatabase()
    local version = database:GetVersion()
    local records = database:GetRecordsSince(fromVersion)
    for _, message in ipairs(self:_BuildDeltaMessages(requester, records, version)) do
        self:Send(message)
    end
end

-- Asks all online addon users for the highest database version; the best answer is then
-- asked for the changes since the local version.
function CharacterSync:RequestSync()
    if not IsInGuild or not IsInGuild() then
        return false, "not_in_guild"
    end
    if not RegisterPrefix() then
        return false, "unavailable"
    end

    self.offers = nil
    self:Send("DBQ:" .. GetDatabase():GetVersion())
    return true
end

function CharacterSync:_RequestDelta(provider)
    self.expectedProvider = provider
    self:Send(string.format("DBR:%s:%d", Escape(provider), GetDatabase():GetVersion()))
end

function CharacterSync:_ChooseOffer()
    local offers = self.offers
    self.offers = nil
    if offers and offers.version > GetDatabase():GetVersion() then
        self:_RequestDelta(offers.provider)
    end
end

-- Tells everybody online that the database has a new version.
function CharacterSync:AnnounceUpdate()
    return self:Send("DBU:" .. GetDatabase():GetVersion())
end

-- Shares an assignment that was picked while inviting a player who only signed up with Discord.
-- Nothing is sent when the combination is already known locally.
function CharacterSync:ShareAssignment(discordId, discordName, characterName)
    local record = GetDatabase():AddUnconfirmed(discordId, discordName, characterName)
    if not record then
        return false
    end
    self:Send(string.format("DBA:%d:%s", record.rev, EncodeRecord(record)))
    return true
end

-- ============================================================================
-- Receiving
-- ============================================================================

function CharacterSync:HandleMessage(prefix, message, channel, sender)
    if prefix ~= PREFIX or channel ~= "GUILD" or type(message) ~= "string" or not sender then
        return false
    end

    local messageType = message:match("^(DB[QVRDUA]):")
    if not messageType then
        return false
    end

    local senderName = GetShortName(sender)
    local playerName = GetPlayerName()
    -- The guild channel echoes our own messages back
    if IsSameName(senderName, playerName) then
        return false
    end

    local fields = Split(message:sub(5), ":")
    local handler = self["_Handle" .. messageType]
    return handler(self, senderName, playerName, fields) == true
end

function CharacterSync:_HandleDBQ(sender, _, fields)
    local requesterVersion = tonumber(fields[1])
    local version = GetDatabase():GetVersion()
    if not requesterVersion or version <= requesterVersion then
        return false
    end
    self:Send(string.format("DBV:%s:%d", Escape(sender), version))
    return true
end

function CharacterSync:_HandleDBV(sender, playerName, fields)
    local version = tonumber(fields[2])
    if not version or not IsSameName(Unescape(fields[1] or ""), playerName)
        or version <= GetDatabase():GetVersion() then
        return false
    end

    local isFirstOffer = self.offers == nil
    if isFirstOffer or version > self.offers.version then
        self.offers = { provider = sender, version = version }
    end
    if isFirstOffer then
        After(OFFER_WINDOW, function()
            self:_ChooseOffer()
        end)
    end
    return true
end

function CharacterSync:_HandleDBR(sender, playerName, fields)
    local fromVersion = tonumber(fields[2])
    if not fromVersion or not IsSameName(Unescape(fields[1] or ""), playerName) then
        return false
    end
    self:_SendDelta(sender, fromVersion)
    return true
end

function CharacterSync:_HandleDBD(sender, playerName, fields)
    -- Data is only accepted from the player that was asked for it
    if not IsSameName(Unescape(fields[1] or ""), playerName) or not IsSameName(sender, self.expectedProvider) then
        return false
    end

    local index, total = (fields[2] or ""):match("^(%d+)/(%d+)$")
    local version = tonumber(fields[3])
    if not index or not version then
        return false
    end

    -- Records contain no ":" (escaped), so everything after the third separator is the payload
    local payload = table.concat(fields, ":", 4)
    local records = {}
    for _, encoded in ipairs(Split(payload, ";")) do
        local record = encoded ~= "" and DecodeRecord(encoded)
        if record then
            records[#records + 1] = record
        end
    end

    local database = GetDatabase()
    database:ApplyRecords(records)
    if tonumber(index) == tonumber(total) then
        database:SetVersionAtLeast(version)
        self.expectedProvider = nil
    end
    return true
end

function CharacterSync:_HandleDBU(sender, _, fields)
    local version = tonumber(fields[1])
    if not version or version <= GetDatabase():GetVersion() then
        return false
    end
    self:_RequestDelta(sender)
    return true
end

function CharacterSync:_HandleDBA(sender, _, fields)
    local rev = tonumber(fields[1])
    local record = rev and DecodeRecord(table.concat(fields, ":", 2))
    if not record or record.status ~= "unconfirmed" or record.rev ~= rev then
        return false
    end

    -- A suggestion must not overwrite an assignment that is already known
    local database = GetDatabase()
    local version = database:GetVersion()
    database:ApplyRecords({ record }, true)
    if rev == version + 1 then
        database:SetVersionAtLeast(rev)
    elseif rev > version + 1 then
        -- Versions in between are missing: catch up with the sender
        self:_RequestDelta(sender)
    end
    return true
end

-- ============================================================================
-- Officer actions
-- ============================================================================

-- Writes the tags into the guild notes and, if the database changed, tells everybody about the
-- new database version.
function CharacterSync:_Publish(databaseChanged)
    local notes = addon.GuildNotes and addon.GuildNotes:Sync() or { updated = 0, skipped = 0 }
    if databaseChanged and IsInGuild and IsInGuild() then
        self:AnnounceUpdate()
    end
    return notes
end

-- Imports the JSON string with the Discord ID assignments; all imported assignments are confirmed.
-- Returns the import result (see CharacterDatabase:ImportMappings) plus the guild note summary,
-- or nil and an error code: "empty", "invalid_json" (with the parser message) or "invalid_format".
function CharacterSync:ImportMappings(text)
    if type(text) ~= "string" or not text:match("%S") then
        return nil, "empty"
    end

    local data, parseError = addon.JSON:Decode(text)
    if data == nil then
        return nil, "invalid_json", parseError
    end

    local result, reason = GetDatabase():ImportMappings(data)
    if not result then
        return nil, reason
    end

    result.notes = self:_Publish(result.added + result.updated > 0)
    return result
end

-- Writes the status changes ({ id, char, status } entries) into the database and publishes them.
function CharacterSync:ApplyStatusChanges(changes)
    local changed = GetDatabase():SetStatuses(changes)
    return { changed = changed, notes = self:_Publish(changed > 0) }
end

-- ============================================================================
-- Events
-- ============================================================================

if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", function(_, event, prefix, message, channel, sender)
        if event == "PLAYER_LOGIN" then
            After(LOGIN_DELAY, function()
                CharacterSync:RequestSync()
            end)
        else
            CharacterSync:HandleMessage(prefix, message, channel, sender)
        end
    end)
    CharacterSync.eventFrame = frame
    RegisterPrefix()
end

CharacterSync.PREFIX = PREFIX
addon.CharacterSync = CharacterSync
addon.core.CharacterSync = CharacterSync

return CharacterSync
