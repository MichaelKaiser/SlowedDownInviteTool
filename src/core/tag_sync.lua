-- SlowedDownInviteTool - Tag Synchronization
-- Keeps the tag database of all online addon users equal through the guild addon channel. Every
-- client may pass the data on, so the guild master does not have to be online.
--
-- Messages (":" separates fields, records are separated by ";"):
--   TGQ:<latest>:<digest>              a player asks after the login whether somebody has other data
--   TGV:<target>:<latest>:<digest>     answer: "my data differs"
--   TGR:<provider>                     the sender asks <provider> for all records
--   TGD:<i>/<n>:<digest>:<records>     chunk i of n; every client merges it. "-" as digest marks a
--                                      single change.

local addonName, addon = ...

local MAX_MESSAGE_LENGTH = 255
-- How long a player collects answers before asking the best one for the records
local OFFER_WINDOW = 2
-- After the character database query, which has the same login delay
local LOGIN_DELAY = 11
-- Several players asking at once are served by one broadcast
local DUMP_INTERVAL = 5
local PUSH_DELAY = 5

local TagSync = {
    offers = nil,
    expectedProvider = nil,
}

local Escape, Unescape, Split = addon.Comm.Escape, addon.Comm.Unescape, addon.Comm.Split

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

local function IsOwnName(name)
    local own = addon.GuildMemberAPI.GetCharacterName("player")
    return own ~= nil and name ~= nil and name:lower() == own:lower()
end

local function Database()
    return addon.TagDatabase
end

-- ============================================================================
-- Sending
-- ============================================================================

function TagSync:Send(message)
    return addon.Comm:Send(message)
end

function TagSync:_SendRecords(records, digest)
    local budget = MAX_MESSAGE_LENGTH - #("TGD:999/999:" .. digest .. ":")
    local chunks, current, length = {}, {}, 0
    for _, record in ipairs(records) do
        if #record <= budget then
            if length + #record + 1 > budget and #current > 0 then
                chunks[#chunks + 1] = table.concat(current, ";")
                current, length = {}, 0
            end
            current[#current + 1] = record
            length = length + #record + 1
        end
    end
    if #current > 0 then
        chunks[#chunks + 1] = table.concat(current, ";")
    end

    for index, chunk in ipairs(chunks) do
        self:Send(string.format("TGD:%d/%d:%s:%s", index, #chunks, digest, chunk))
    end
end

function TagSync:_SendAll()
    local now = GetTime()
    if self.dumpedAt and now - self.dumpedAt < DUMP_INTERVAL then
        return
    end
    self.dumpedAt = now
    self:_SendRecords(Database():GetRecords(), Database():GetDigest())
end

-- Shares locally changed records.
function TagSync:PublishRecords(records)
    if #records > 0 and IsInGuild and IsInGuild() then
        self:_SendRecords(records, "-")
    end
end

function TagSync:Publish(record)
    self:PublishRecords({ record })
end

function TagSync:RequestSync()
    if not IsInGuild or not IsInGuild() then
        return false, "not_in_guild"
    end
    if not addon.Storage:GuildKey() then
        return false, "guild_unknown"
    end
    if not addon.Comm:RegisterPrefix() then
        return false, "unavailable"
    end
    self.offers = nil
    self:Send(string.format("TGQ:%d:%s", Database():GetLatestStamp(), Database():GetDigest()))
    return true
end

function TagSync:_Request(provider)
    self.expectedProvider = provider
    self:Send("TGR:" .. Escape(provider))
end

-- ============================================================================
-- Receiving
-- ============================================================================

function TagSync:HandleMessage(sender, message)
    local messageType = message:match("^(TG[QVRD]):")
    local senderName = GetShortName(sender)
    -- The guild channel echoes our own messages back
    if not messageType or not addon.Storage:GuildKey() or IsOwnName(senderName) then
        return false
    end
    return self["_Handle" .. messageType](self, senderName, Split(message:sub(5), ":")) == true
end

function TagSync:_HandleTGQ(sender, fields)
    local latest, digest = tonumber(fields[1]), fields[2]
    local database = Database()
    if not latest or not digest or digest == database:GetDigest() then
        return false
    end
    if latest > database:GetLatestStamp() then
        -- The new player knows about a change we missed
        self:_Request(sender)
    elseif database:GetLatestStamp() > 0 then
        self:Send(string.format("TGV:%s:%d:%s", Escape(sender), database:GetLatestStamp(), database:GetDigest()))
    end
    return true
end

function TagSync:_HandleTGV(sender, fields)
    local latest = tonumber(fields[2])
    if not latest or not IsOwnName(Unescape(fields[1] or "")) or fields[3] == Database():GetDigest() then
        return false
    end
    local isFirstOffer = self.offers == nil
    if isFirstOffer or latest > self.offers.latest then
        self.offers = { provider = sender, latest = latest }
    end
    if isFirstOffer then
        After(OFFER_WINDOW, function()
            local offers = self.offers
            self.offers = nil
            if offers then
                self:_Request(offers.provider)
            end
        end)
    end
    return true
end

function TagSync:_HandleTGR(_, fields)
    if not IsOwnName(Unescape(fields[1] or "")) then
        return false
    end
    self:_SendAll()
    return true
end

function TagSync:_HandleTGD(sender, fields)
    local index, total = (fields[1] or ""):match("^(%d+)/(%d+)$")
    local digest = fields[2]
    if not index or not digest then
        return false
    end

    -- Records contain no ":" (escaped), so the rest is the payload
    Database():ApplyRecords(Split(table.concat(fields, ":", 3), ";"))
    if digest ~= "-" then
        self.seenDigest = digest
    end

    if index == total and digest ~= "-" and self.expectedProvider
        and sender:lower() == self.expectedProvider:lower() then
        self.expectedProvider = nil
        -- Still different: we hold records the provider does not have. Several players may hold
        -- the same ones, so the first to send them spares the others.
        if Database():GetDigest() ~= digest then
            After(math.random() * PUSH_DELAY, function()
                if self.seenDigest ~= Database():GetDigest() then
                    self:_SendAll()
                end
            end)
        end
    end
    return true
end

-- ============================================================================
-- Events
-- ============================================================================

-- Joining, leaving or a late loaded guild switches to another database.
function TagSync:OnGuildChanged()
    local key = addon.Storage:GuildKey()
    if key == self.guildKey then
        return
    end
    self.guildKey = key
    self.offers, self.expectedProvider, self.dumpedAt, self.seenDigest = nil, nil, nil, nil
    if key and self.loginSyncDue then
        self:RequestSync()
    end
    addon.events:FireEvent("TAGS_CHANGED")
end

addon.events:Register("core.tagsync", "ROLE_CHANGED", function()
    TagSync:OnGuildChanged()
end)

-- The synchronization belongs to the core: it keeps running while modules are disabled
local function ReceiveMessage(sender, message)
    TagSync:HandleMessage(sender, message)
end

for _, messageType in ipairs({ "TGQ", "TGV", "TGR", "TGD" }) do
    addon.Comm:Register("core.tagsync", messageType, ReceiveMessage)
end

if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", function()
        After(LOGIN_DELAY, function()
            TagSync.loginSyncDue = true
            TagSync:RequestSync()
        end)
    end)
    TagSync.eventFrame = frame
end

addon.TagSync = TagSync
addon.core.TagSync = TagSync

return TagSync
