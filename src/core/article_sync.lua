-- SlowedDownInviteTool - Article Synchronization
-- Keeps the guild articles of all online addon users equal through the guild addon channel. Every
-- client may pass articles on, so their author does not have to be online. Only the articles that
-- differ are transferred.
--
-- Messages (":" separates fields):
--   ARQ:<latest>:<digest>              a player asks after the login whether somebody has other data
--   ARV:<target>:<latest>:<digest>     answer: "my data differs"
--   ARR:<provider>                     the sender asks <provider> for its index
--   ARI:<i>/<n>:<id>,<rev>,<0|1>;...   chunk of the index, 1 marks a deletion
--   ARG:<provider>:<id>,<id>,...       the sender asks <provider> for these articles
--   ARA:<id>:<rev>:<i>/<n>:<data>      chunk i of n of an article; every client merges it
--   ARX:<id>:<rev>                     deletion of an article

local addonName, addon = ...

local MAX_MESSAGE_LENGTH = 255
local OFFER_WINDOW = 2
-- After the tag synchronization, so read tags are known
local LOGIN_DELAY = 13
-- An article sent or received a moment ago is not sent again. A request waits less, as the
-- player asking may have missed the start of it.
local RESEND_INTERVAL = 30
local REQUEST_RESEND_INTERVAL = 5
local PUSH_DELAY = 5
local MAX_CHUNKS = 200

local ArticleSync = {
    offers = nil,
    expectedProvider = nil,
    sentAt = {},
    incoming = {},
    indexParts = {},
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
    return addon.ArticleDatabase
end

local function Digest()
    Database():Purge()
    return Database():GetDigest()
end

-- ============================================================================
-- Sending
-- ============================================================================

function ArticleSync:Send(message)
    return addon.Comm:Send(message)
end

-- Sends one article or its deletion.
function ArticleSync:Publish(id)
    local record = Database():GetRecord(id)
    if not record or not IsInGuild or not IsInGuild() then
        return
    end
    if record.deleted then
        self:Send(string.format("ARX:%s:%d", id, record.rev))
        return
    end
    local header = string.format("ARA:%s:%d:", id, record.rev)
    local size = MAX_MESSAGE_LENGTH - #header - #"999/999:"
    local total = math.ceil(#record.data / size)
    for index = 1, total do
        self:Send(string.format("%s%d/%d:%s", header, index, total,
            record.data:sub((index - 1) * size + 1, index * size)))
    end
end

-- Publish unless the same version was sent or received within the interval. Returns the seconds
-- it takes to send it, at about one message per second once the client throttles.
function ArticleSync:_PublishOnce(id, interval)
    local record = Database():GetRecord(id)
    local key = record and (id .. ":" .. record.rev)
    if not key or (self.sentAt[key] and GetTime() - self.sentAt[key] < interval) then
        return 0
    end
    self:Publish(id)
    -- Counts from the time the queue is empty again, so a slow transfer is not started twice
    local duration = #addon.Comm.outbox
    self.sentAt[key] = GetTime() + duration
    return duration
end

-- One article after the other: whoever hears a transfer of another player skips that article.
function ArticleSync:_Push(ids, index)
    if not ids[index] then
        return
    end
    After(math.random() * PUSH_DELAY, function()
        local duration = self:_PublishOnce(ids[index], RESEND_INTERVAL)
        After(duration, function()
            self:_Push(ids, index + 1)
        end)
    end)
end

function ArticleSync:_SendIndex()
    local now = GetTime()
    if self.indexSentAt and now - self.indexSentAt < OFFER_WINDOW then
        return
    end
    self.indexSentAt = now
    local budget = MAX_MESSAGE_LENGTH - #"ARI:999/999:"
    local chunks, current, length = {}, {}, 0
    for _, entry in ipairs(Database():GetIndex()) do
        local text = string.format("%s,%d,%d", entry.id, entry.rev, entry.deleted and 1 or 0)
        if length + #text + 1 > budget and #current > 0 then
            chunks[#chunks + 1] = table.concat(current, ";")
            current, length = {}, 0
        end
        current[#current + 1] = text
        length = length + #text + 1
    end
    chunks[#chunks + 1] = table.concat(current, ";")
    for index, chunk in ipairs(chunks) do
        self:Send(string.format("ARI:%d/%d:%s", index, #chunks, chunk))
    end
end

function ArticleSync:RequestSync()
    if not IsInGuild or not IsInGuild() then
        return false, "not_in_guild"
    end
    if not addon.Storage:GuildKey() then
        return false, "guild_unknown"
    end
    if not Database():IsAvailable() or not addon.Comm:RegisterPrefix() then
        return false, "unavailable"
    end
    self.offers = nil
    local digest = Digest()
    self:Send(string.format("ARQ:%d:%s", Database():GetLatestStamp(), digest))
    return true
end

function ArticleSync:_RequestIndex(provider)
    self.expectedProvider = provider
    self.indexParts = {}
    self:Send("ARR:" .. Escape(provider))
end

-- ============================================================================
-- Receiving
-- ============================================================================

function ArticleSync:HandleMessage(sender, message)
    local messageType = message:match("^(AR[QVRIGAX]):")
    local senderName = GetShortName(sender)
    -- The guild channel echoes our own messages back
    if not messageType or not addon.Storage:GuildKey() or not Database():IsAvailable()
        or IsOwnName(senderName) then
        return false
    end
    return self["_Handle" .. messageType](self, senderName, Split(message:sub(5), ":")) == true
end

function ArticleSync:_HandleARQ(sender, fields)
    local latest, digest = tonumber(fields[1]), fields[2]
    if not latest or not digest or digest == Digest() then
        return false
    end
    if latest > Database():GetLatestStamp() then
        self:_RequestIndex(sender)
    end
    if Database():GetLatestStamp() > 0 then
        self:Send(string.format("ARV:%s:%d:%s", Escape(sender), Database():GetLatestStamp(), Digest()))
    end
    return true
end

function ArticleSync:_HandleARV(sender, fields)
    local latest = tonumber(fields[2])
    if not latest or not IsOwnName(Unescape(fields[1] or "")) or fields[3] == Digest() then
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
                self:_RequestIndex(offers.provider)
            end
        end)
    end
    return true
end

function ArticleSync:_HandleARR(_, fields)
    if not IsOwnName(Unescape(fields[1] or "")) then
        return false
    end
    Database():Purge()
    self:_SendIndex()
    return true
end

-- Compares the whole index of the provider: asks for what is newer there, sends what is newer here.
function ArticleSync:_Compare(provider, remote)
    local wanted, offered = {}, {}
    for _, entry in ipairs(Database():GetIndex()) do
        local other = remote[entry.id]
        if not other or other.rev < entry.rev then
            offered[#offered + 1] = entry.id
        end
    end
    for id, other in pairs(remote) do
        local record = Database():GetRecord(id)
        if not other.deleted and (not record or record.rev < other.rev) then
            wanted[#wanted + 1] = id
        end
    end
    table.sort(wanted)

    local header = "ARG:" .. Escape(provider) .. ":"
    local ids, length = {}, #header
    for _, id in ipairs(wanted) do
        if length + #id + 1 > MAX_MESSAGE_LENGTH and #ids > 0 then
            self:Send(header .. table.concat(ids, ","))
            ids, length = {}, #header
        end
        ids[#ids + 1] = id
        length = length + #id + 1
    end
    if #ids > 0 then
        self:Send(header .. table.concat(ids, ","))
    end

    -- Several players may hold the same articles; the first to send them spares the others
    self:_Push(offered, 1)
end

function ArticleSync:_HandleARI(sender, fields)
    local index, total = (fields[1] or ""):match("^(%d+)/(%d+)$")
    index, total = tonumber(index), tonumber(total)
    if not index or index > total then
        return false
    end
    local entries = {}
    for text in (fields[2] or ""):gmatch("[^;]+") do
        local id, rev, deleted = text:match("^(%w+),(%d+),([01])$")
        if id then
            entries[id] = { rev = tonumber(rev), deleted = deleted == "1" }
            if deleted == "1" then
                Database():Apply(id, tonumber(rev))
            end
        end
    end

    if not self.expectedProvider or sender:lower() ~= self.expectedProvider:lower() then
        return true
    end
    if index == 1 then
        self.indexParts = { entries = {}, count = 0 }
    end
    local parts = self.indexParts
    if not parts.entries then
        return true
    end
    for id, entry in pairs(entries) do
        parts.entries[id] = entry
    end
    parts.count = parts.count + 1
    if index == total then
        -- A lost chunk would make articles look missing at the provider
        if parts.count == total then
            self.expectedProvider = nil
            self:_Compare(sender, parts.entries)
        end
        self.indexParts = {}
    end
    return true
end

function ArticleSync:_HandleARG(_, fields)
    if not IsOwnName(Unescape(fields[1] or "")) then
        return false
    end
    for id in (fields[2] or ""):gmatch("%w+") do
        self:_PublishOnce(id, REQUEST_RESEND_INTERVAL)
    end
    return true
end

function ArticleSync:_HandleARA(sender, fields)
    local id, rev = fields[1], tonumber(fields[2])
    local index, total = (fields[3] or ""):match("^(%d+)/(%d+)$")
    index, total = tonumber(index), tonumber(total)
    local chunk = fields[4]
    if not id or not rev or not index or not chunk or index < 1 or index > total or total > MAX_CHUNKS then
        return false
    end
    self.sentAt[id .. ":" .. rev] = GetTime()

    local key = sender .. ":" .. id .. ":" .. rev
    local transfer = self.incoming[key]
    if not transfer or index == 1 then
        transfer = { parts = {}, count = 0 }
        self.incoming[key] = transfer
    end
    if not transfer.parts[index] then
        transfer.parts[index] = chunk
        transfer.count = transfer.count + 1
    end
    if transfer.count == total then
        self.incoming[key] = nil
        Database():Apply(id, rev, table.concat(transfer.parts))
    end
    return true
end

function ArticleSync:_HandleARX(_, fields)
    local id, rev = fields[1], tonumber(fields[2])
    if not id or not rev then
        return false
    end
    self.sentAt[id .. ":" .. rev] = GetTime()
    Database():Apply(id, rev)
    return true
end

-- ============================================================================
-- Events
-- ============================================================================

-- Joining, leaving or a late loaded guild switches to another database.
function ArticleSync:OnGuildChanged()
    local key = addon.Storage:GuildKey()
    if key == self.guildKey then
        return
    end
    self.guildKey = key
    self.offers, self.expectedProvider, self.indexSentAt = nil, nil, nil
    self.sentAt, self.incoming, self.indexParts = {}, {}, {}
    if key and self.loginSyncDue then
        self:RequestSync()
    end
    addon.events:FireEvent("ARTICLES_CHANGED")
end

addon.events:Register("core.articlesync", "ROLE_CHANGED", function()
    ArticleSync:OnGuildChanged()
end)

-- The synchronization belongs to the core: it keeps running while the module is disabled
local function ReceiveMessage(sender, message)
    ArticleSync:HandleMessage(sender, message)
end

for _, messageType in ipairs({ "ARQ", "ARV", "ARR", "ARI", "ARG", "ARA", "ARX" }) do
    addon.Comm:Register("core.articlesync", messageType, ReceiveMessage)
end

if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", function()
        After(LOGIN_DELAY, function()
            ArticleSync.loginSyncDue = true
            ArticleSync:RequestSync()
        end)
    end)
end

addon.ArticleSync = ArticleSync
addon.core.ArticleSync = ArticleSync
