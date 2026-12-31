-- SlowedDownInviteTool - Article Database
-- Guild articles, per guild. Every article is stored as one compressed, printable string together
-- with the time of its last change (rev); the same string is sent to other players (see
-- article_sync.lua). A deleted or expired article leaves a tombstone, so it does not return.
-- Read states, raised alerts and drafts stay on this computer.
--
-- Record: { rev = <time>, data = <string> } or { rev = <time>, deleted = true }

local addonName, addon = ...

local MAX_ARTICLES = 50
local MAX_TITLE_LENGTH = 80
local MAX_BODY_LENGTH = 4000
local MAX_ALERT_LENGTH = 100
local MAX_BLOB_LENGTH = 24000
local MAX_CLOCK_SKEW = 600
local SEPARATOR = "\31"
local FORMAT = "1"
-- An article with an alert has three fields more
local FIELDS, ALERT_FIELDS = 12, 15

local ArticleDatabase = {
    MAX_ARTICLES = MAX_ARTICLES,
    MAX_TITLE_LENGTH = MAX_TITLE_LENGTH,
    MAX_BODY_LENGTH = MAX_BODY_LENGTH,
    MAX_ALERT_LENGTH = MAX_ALERT_LENGTH,
}

-- Decoded articles by their stored string, so lists do not decompress again and again
local decoded = {}

local function Store()
    return addon.Storage:ArticleStore()
end

local function Now()
    return (_G.GetServerTime or _G.time or os.time)()
end

local function Deflate()
    local libStub = _G.LibStub
    return libStub and libStub:GetLibrary("LibDeflate", true) or nil
end

local function NotifyChanged()
    addon.events:FireEvent("ARTICLES_CHANGED")
end

-- Number of characters of an UTF-8 string
function ArticleDatabase.Length(text)
    local _, continuation = text:gsub("[\128-\191]", "")
    return #text - continuation
end

-- Removes control characters; line breaks stay only in multiline texts.
function ArticleDatabase.Clean(text, multiline)
    text = tostring(text or ""):gsub("\r\n?", "\n"):gsub("\t", "    ")
    if multiline then
        text = text:gsub("[%z\1-\9\11-\31\127]", "")
    else
        text = text:gsub("[%z\1-\31\127]", " ")
    end
    return (text:match("^%s*(.-)%s*$"))
end

local function ValidId(id)
    return type(id) == "string" and #id <= 16 and id:match("^%w+$") ~= nil
end

local function CopyArticle(article)
    local copy = {}
    for key, value in pairs(article) do
        copy[key] = value
    end
    copy.tags = {}
    for tag in pairs(article.tags) do
        copy.tags[tag] = true
    end
    return copy
end

-- article = { id, author, created, rev, editor, notice, expires (or nil), tags = set, teaser,
--             title, body, alertIcon (nil without an alert), alertText, alertAt (nil: at once) }
local function Encode(article)
    local tags = {}
    for tag in pairs(article.tags) do
        tags[#tags + 1] = tag
    end
    table.sort(tags)
    local fields = {
        FORMAT, article.id, article.author, tostring(article.created), tostring(article.rev),
        article.editor or "", tostring(article.notice), tostring(article.expires or 0),
        table.concat(tags, "+"), article.teaser and "1" or "0", article.title, article.body,
    }
    if article.alertIcon then
        fields[13], fields[14] = article.alertIcon, article.alertText
        fields[15] = tostring(article.alertAt or 0)
    end
    local raw = table.concat(fields, SEPARATOR)
    local lib = Deflate()
    return lib:EncodeForPrint(lib:CompressDeflate(raw, { level = 9 }))
end

local function Parse(blob)
    local lib = Deflate()
    if not lib or type(blob) ~= "string" or #blob > MAX_BLOB_LENGTH then
        return nil
    end
    local compressed = lib:DecodeForPrint(blob)
    local raw = compressed and lib:DecompressDeflate(compressed)
    if not raw then
        return nil
    end
    local fields = addon.Comm.Split(raw, SEPARATOR)
    if (#fields ~= FIELDS and #fields ~= ALERT_FIELDS) or fields[1] ~= FORMAT then
        return nil
    end
    local alertIcon, alertText, alertAt = fields[13], fields[14], tonumber(fields[15])
    if alertIcon and (not addon.Alerts:IsIcon(alertIcon) or alertText == ""
        or ArticleDatabase.Length(alertText) > MAX_ALERT_LENGTH or not alertAt) then
        return nil
    end
    local created, rev = tonumber(fields[4]), tonumber(fields[5])
    local notice, expires = tonumber(fields[7]), tonumber(fields[8])
    local title, body = fields[11], fields[12]
    if not ValidId(fields[2]) or fields[3] == "" or not created or not rev or not notice or not expires
        or title == "" or ArticleDatabase.Length(title) > MAX_TITLE_LENGTH
        or ArticleDatabase.Length(body) > MAX_BODY_LENGTH then
        return nil
    end
    local tags = {}
    for tag in fields[9]:gmatch("[^+]+") do
        if not ValidId(tag) then
            return nil
        end
        tags[tag] = true
    end
    return {
        id = fields[2], author = fields[3], created = created, rev = rev,
        editor = fields[6] ~= "" and fields[6] or nil, notice = notice,
        expires = expires > 0 and expires or nil, tags = tags, teaser = fields[10] == "1",
        title = title, body = body, alertIcon = alertIcon, alertText = alertText,
        alertAt = alertAt and alertAt > 0 and alertAt or nil,
    }
end

local function Decode(blob)
    local article = decoded[blob]
    if article == nil then
        article = Parse(blob) or false
        decoded[blob] = article
    end
    return article or nil
end

local function IsExpired(article)
    return article.expires ~= nil and article.expires < Now()
end

function ArticleDatabase:IsAvailable()
    return Deflate() ~= nil
end

function ArticleDatabase:NewId()
    local articles = Store().articles
    local id
    repeat
        id = string.format("%x%04x", Now(), math.random(0, 65535))
    until not articles[id]
    return id
end

function ArticleDatabase:GetRecord(id)
    return Store().articles[id]
end

-- The article, or nil when it is unknown, deleted or expired.
function ArticleDatabase:Get(id)
    local record = Store().articles[id]
    local article = record and not record.deleted and Decode(record.data)
    if article and not IsExpired(article) then
        return CopyArticle(article)
    end
    return nil
end

function ArticleDatabase:GetAll()
    local list = {}
    for id in pairs(Store().articles) do
        list[#list + 1] = self:Get(id)
    end
    return list
end

-- Stores a locally written article.
function ArticleDatabase:Put(article)
    local record = { rev = article.rev, data = Encode(article) }
    Store().articles[article.id] = record
    NotifyChanged()
    return record
end

-- Merges a received article (data) or deletion (data = nil). Returns true when it changed something.
-- The newer change wins; at the same time a deletion, else the greater data, so all clients agree.
function ArticleDatabase:Apply(id, rev, data)
    if not addon.Storage:GuildKey() or not ValidId(id) or type(rev) ~= "number" or rev <= 0
        or rev > Now() + MAX_CLOCK_SKEW then
        return false
    end
    local record = { rev = rev, deleted = true }
    if data then
        local article = Decode(data)
        if not article or article.id ~= id or article.rev ~= rev then
            return false
        end
        -- Arriving after its end it only leaves the tombstone
        if not IsExpired(article) then
            record = { rev = rev, data = data }
        end
    end

    local articles = Store().articles
    local existing = articles[id]
    if existing and (rev < existing.rev or (rev == existing.rev
        and (existing.deleted or (not record.deleted and record.data <= existing.data)))) then
        return false
    end
    articles[id] = record
    NotifyChanged()
    return true
end

-- Leaves a tombstone newer than the article; returns its time.
function ArticleDatabase:Delete(id)
    local articles = Store().articles
    local rev = math.max(Now(), articles[id] and articles[id].rev + 1 or 0)
    articles[id] = { rev = rev, deleted = true }
    NotifyChanged()
    return rev
end

-- Removes expired articles; every client does this by itself, so no right is needed.
function ArticleDatabase:Purge()
    local articles = Store().articles
    local removed = 0
    for id, record in pairs(articles) do
        local article = not record.deleted and Decode(record.data)
        if article and IsExpired(article) then
            articles[id] = { rev = record.rev, deleted = true }
            removed = removed + 1
        end
    end
    if removed > 0 then
        NotifyChanged()
    end
    return removed
end

-- All records as { id, rev, deleted }, in a stable order.
function ArticleDatabase:GetIndex()
    local index = {}
    for id, record in pairs(Store().articles) do
        index[#index + 1] = { id = id, rev = record.rev, deleted = record.deleted == true }
    end
    table.sort(index, function(a, b)
        return a.id < b.id
    end)
    return index
end

-- "<number of records>-<checksum>": equal digests mean equal data.
function ArticleDatabase:GetDigest()
    local index = self:GetIndex()
    local hash = 0
    for _, entry in ipairs(index) do
        local text = entry.id .. "," .. entry.rev .. (entry.deleted and "x" or "")
        for position = 1, #text do
            hash = (hash * 31 + text:byte(position)) % 2147483647
        end
    end
    return #index .. "-" .. hash
end

function ArticleDatabase:GetLatestStamp()
    local latest = 0
    for _, record in pairs(Store().articles) do
        latest = math.max(latest, record.rev)
    end
    return latest
end

-- ============================================================================
-- Local state: read articles and raised alerts (account wide) and drafts (per character)
-- ============================================================================

-- Names the alert of an article that this account was last shown, or nil
function ArticleDatabase:GetAlerted(id)
    return Store().alerted[id]
end

function ArticleDatabase:SetAlerted(id, key)
    Store().alerted[id] = key
end

function ArticleDatabase:GetReadStamp(id)
    return Store().read[id] or 0
end

function ArticleDatabase:SetReadStamp(id, stamp)
    local read = Store().read
    if (read[id] or 0) >= stamp then
        return false
    end
    read[id] = stamp
    return true
end

function ArticleDatabase:GetDrafts(character)
    return Store().drafts[character] or {}
end

function ArticleDatabase:SetDraft(character, draft)
    local drafts = Store().drafts
    drafts[character] = drafts[character] or {}
    drafts[character][draft.id] = draft
    NotifyChanged()
end

function ArticleDatabase:RemoveDraft(character, id)
    local drafts = Store().drafts[character]
    if not drafts or not drafts[id] then
        return false
    end
    drafts[id] = nil
    NotifyChanged()
    return true
end

addon.ArticleDatabase = ArticleDatabase
addon.core.ArticleDatabase = ArticleDatabase

return ArticleDatabase
