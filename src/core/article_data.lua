-- SlowedDownInviteTool - Shared Article Data
-- The modules' view of the guild articles. Players with the right "guild.articles" write, those
-- with "guild.articledelete" delete. An article with read tags is only shown to its author, the
-- guild master and characters that have one of these tags. Hiding is no protection: every client
-- receives every article.

local addonName, addon = ...

local ArticleData = {}

local function Database()
    return addon.ArticleDatabase
end

local function Now()
    return (_G.GetServerTime or _G.time or os.time)()
end

local function OwnName()
    return addon.GuildMemberAPI.GetCharacterName("player") or ""
end

local function IsOwn(name)
    return name ~= nil and name:lower() == OwnName():lower()
end

local function OwnTags()
    local rankIndex
    if GetGuildInfo then
        rankIndex = select(3, GetGuildInfo("player"))
    end
    return addon.Roles:GetMemberTags(OwnName(), rankIndex)
end

function ArticleData:CanWrite()
    return addon.Roles:Can("guild.articles")
end

function ArticleData:CanDelete()
    return addon.Roles:Can("guild.articledelete")
end

local function IsVisible(article, ownTags)
    if not next(article.tags) or addon.Roles:GetGuildRole() == "gm" or IsOwn(article.author) then
        return true
    end
    for tag in pairs(article.tags) do
        if ownTags[tag] then
            return true
        end
    end
    return false
end

function ArticleData:CanSee(article)
    return IsVisible(article, OwnTags())
end

function ArticleData:Get(id)
    local article = Database():Get(id)
    if article and self:CanSee(article) then
        return article
    end
    return nil
end

local function IsUnread(article)
    return not IsOwn(article.author) and Database():GetReadStamp(article.id) < article.notice
end

function ArticleData:IsUnread(id)
    local article = self:Get(id)
    return article ~= nil and IsUnread(article)
end

function ArticleData:MarkRead(id)
    local article = self:Get(id)
    if article and Database():SetReadStamp(id, article.notice) then
        addon.events:FireEvent("ARTICLES_READ")
    end
end

local function Newest(a, b)
    if a.created ~= b.created then
        return a.created > b.created
    end
    return a.id > b.id
end

-- Visible articles, newest first
local function VisibleArticles()
    Database():Purge()
    local ownTags = OwnTags()
    local list = {}
    for _, article in ipairs(Database():GetAll()) do
        if IsVisible(article, ownTags) then
            list[#list + 1] = article
        end
    end
    table.sort(list, Newest)
    return list
end

-- Entries of the headline list: { id, title, created, unread, draft, new }. "draft" marks a saved
-- draft, "new" one that was never published.
function ArticleData:GetList()
    local drafts = self:CanWrite() and Database():GetDrafts(OwnName()) or {}
    local list, listed = {}, {}
    for _, article in ipairs(VisibleArticles()) do
        listed[article.id] = true
        list[#list + 1] = {
            id = article.id,
            title = article.title,
            created = article.created,
            unread = IsUnread(article),
            draft = drafts[article.id] ~= nil,
        }
    end
    for id, draft in pairs(drafts) do
        local record = Database():GetRecord(id)
        -- A change draft of an article that is hidden now stays hidden with it
        if not listed[id] and not (record and not record.deleted) then
            list[#list + 1] = {
                id = id, title = draft.title, created = draft.created, draft = true, new = true,
            }
        end
    end
    table.sort(list, Newest)
    return list
end

-- Visible articles with the teaser flag, newest first
function ArticleData:GetTeasers(unreadOnly)
    local teasers = {}
    for _, article in ipairs(VisibleArticles()) do
        if article.teaser and (not unreadOnly or IsUnread(article)) then
            teasers[#teasers + 1] = article
        end
    end
    return teasers
end

-- ============================================================================
-- Dates
-- ============================================================================

function ArticleData:FormatDate(stamp)
    return date(addon.L("ARTICLE_DATE_FORMAT"), stamp)
end

-- "DD.MM.YYYY" or "YYYY-MM-DD" -> end of that day; nil for no date; false when unreadable
function ArticleData:ParseDate(text)
    text = tostring(text or ""):match("^%s*(.-)%s*$")
    if text == "" then
        return nil
    end
    local day, month, year = text:match("^(%d%d?)%.(%d%d?)%.(%d%d%d%d)$")
    if not day then
        year, month, day = text:match("^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
    end
    if not day then
        return false
    end
    local stamp = (_G.time or os.time)({
        year = tonumber(year), month = tonumber(month), day = tonumber(day),
        hour = 23, min = 59, sec = 59,
    })
    -- Rejects dates like 31.02.
    if not stamp or tonumber(date("%d", stamp)) ~= tonumber(day)
        or tonumber(date("%m", stamp)) ~= tonumber(month) then
        return false
    end
    return stamp
end

-- "HH:MM" on the day of a date -> time; nil when both are empty; false when unreadable or when
-- only one of them is given
function ArticleData:ParseAlertTime(dateText, timeText)
    local day = self:ParseDate(dateText)
    timeText = tostring(timeText or ""):match("^%s*(.-)%s*$")
    if day == nil and timeText == "" then
        return nil
    end
    local hour, minute = timeText:match("^(%d%d?):(%d%d)$")
    hour, minute = tonumber(hour), tonumber(minute)
    if not day or not hour or hour > 23 or minute > 59 then
        return false
    end
    local parts = date("*t", day)
    parts.hour, parts.min, parts.sec, parts.isdst = hour, minute, 0, nil
    return (_G.time or os.time)(parts)
end

-- ============================================================================
-- Alerts
-- ============================================================================

-- Names one alert of an article: another symbol, text or time makes it a new one
function ArticleData:AlertKey(article)
    return table.concat({ "article", article.id, article.alertIcon, article.alertAt or 0, article.alertText }, ":")
end

-- All articles with an alert, hidden ones included, in the order their alerts are due
function ArticleData:GetAlertArticles()
    Database():Purge()
    local list = {}
    for _, article in ipairs(Database():GetAll()) do
        if article.alertIcon then
            list[#list + 1] = article
        end
    end
    table.sort(list, function(a, b)
        local dueA, dueB = a.alertAt or a.rev, b.alertAt or b.rev
        if dueA ~= dueB then
            return dueA < dueB
        end
        return a.id < b.id
    end)
    return list
end

function ArticleData:IsOwnArticle(article)
    return IsOwn(article.author)
end

function ArticleData:IsAlerted(article)
    return Database():GetAlerted(article.id) == self:AlertKey(article)
end

function ArticleData:MarkAlerted(article)
    Database():SetAlerted(article.id, self:AlertKey(article))
end

-- ============================================================================
-- Changes
-- ============================================================================

local function CopySet(set)
    local copy = {}
    for key, value in pairs(set or {}) do
        copy[key] = value or nil
    end
    return copy
end

function ArticleData:GetDraft(id)
    local draft = id and Database():GetDrafts(OwnName())[id]
    if not draft then
        return nil
    end
    return {
        id = draft.id, title = draft.title, body = draft.body, expires = draft.expires,
        tags = CopySet(draft.tags), teaser = draft.teaser, markUnread = draft.markUnread,
        base = draft.base, created = draft.created, alert = draft.alert, alertIcon = draft.alertIcon,
        alertText = draft.alertText, alertDate = draft.alertDate, alertTime = draft.alertTime,
    }
end

-- input = { id (nil for a new article), title, body, expires (text), tags = set, teaser,
--           markUnread, base (rev of the article the changes started from), alert, alertIcon,
--           alertText, alertDate (text), alertTime (text) }
-- Returns true and the id, or false and a reason.
function ArticleData:SaveDraft(input)
    if not self:CanWrite() then
        return false, "forbidden"
    end
    local database = Database()
    local id = input.id or database:NewId()
    local former = database:GetDrafts(OwnName())[id]
    database:SetDraft(OwnName(), {
        id = id,
        title = database.Clean(input.title),
        body = database.Clean(input.body, true),
        expires = database.Clean(input.expires),
        tags = CopySet(input.tags),
        teaser = input.teaser == true,
        markUnread = input.markUnread == true,
        base = input.base,
        created = former and former.created or Now(),
        alert = input.alert == true,
        alertIcon = input.alertIcon,
        alertText = database.Clean(input.alertText),
        alertDate = database.Clean(input.alertDate),
        alertTime = database.Clean(input.alertTime),
    })
    return true, id
end

function ArticleData:DiscardDraft(id)
    return Database():RemoveDraft(OwnName(), id)
end

local function Validate(title, body, expires)
    local database = Database()
    if title == "" or database.Length(title) > database.MAX_TITLE_LENGTH then
        return "invalid_title"
    end
    if body == "" or database.Length(body) > database.MAX_BODY_LENGTH then
        return "invalid_body"
    end
    if expires == false then
        return "invalid_date"
    end
    if expires and expires < Now() then
        return "expired"
    end
    return nil
end

-- The alert of an input: nil without one, { icon, text, at (nil: at once) }, or false and a reason
local function ReadAlert(input)
    if not input.alert then
        return nil
    end
    local database = Database()
    local text = database.Clean(input.alertText)
    if not addon.Alerts:IsIcon(input.alertIcon) then
        return false, "invalid_alert_icon"
    end
    if text == "" or database.Length(text) > database.MAX_ALERT_LENGTH then
        return false, "invalid_alert_text"
    end
    local at = ArticleData:ParseAlertTime(input.alertDate, input.alertTime)
    if at == false then
        return false, "invalid_alert_time"
    end
    return { icon = input.alertIcon, text = text, at = at }
end

-- Returns true and the id of the published article, or false and a reason.
function ArticleData:Publish(input)
    if not self:CanWrite() then
        return false, "forbidden"
    end
    local database = Database()
    if not addon.Storage:GuildKey() or not database:IsAvailable() then
        return false, "unavailable"
    end
    local title, body = database.Clean(input.title), database.Clean(input.body, true)
    local expires = self:ParseDate(input.expires)
    local reason = Validate(title, body, expires)
    if reason then
        return false, reason
    end
    local alert, alertReason = ReadAlert(input)
    if alert == false then
        return false, alertReason
    end
    if alert and alert.at and expires and alert.at > expires then
        return false, "alert_after_expiry"
    end

    local record = input.id and database:GetRecord(input.id)
    local existing = record and database:Get(input.id)
    if existing and not self:CanSee(existing) then
        return false, "forbidden"
    end
    if not existing and #database:GetAll() >= database.MAX_ARTICLES then
        return false, "too_many"
    end
    -- A time that passed stays valid as long as the article is edited without changing it
    if alert and alert.at and alert.at < Now() and not (existing and existing.alertAt == alert.at) then
        return false, "alert_past"
    end

    -- A deleted article is not brought back under its id
    local id = input.id
    if not id or (record and not existing) then
        id = database:NewId()
    end
    local rev = math.max(Now(), existing and existing.rev + 1 or 0)
    local own = OwnName()
    -- Read before stored: the own article must never count as unread
    database:SetReadStamp(id, rev)
    local article = {
        id = id,
        author = existing and existing.author or own,
        created = existing and existing.created or rev,
        rev = rev,
        editor = existing and own or nil,
        notice = (not existing or input.markUnread) and rev or existing.notice,
        expires = expires,
        tags = CopySet(input.tags),
        teaser = input.teaser == true,
        title = title,
        body = body,
        alertIcon = alert and alert.icon,
        alertText = alert and alert.text,
        alertAt = alert and alert.at,
    }
    -- Nobody is alerted at once about an own publication; marked before storing, which raises alerts
    if alert and not alert.at then
        self:MarkAlerted(article)
    end
    database:Put(article)
    if input.id then
        database:RemoveDraft(own, input.id)
    end
    addon.ArticleSync:Publish(id)
    return true, id
end

function ArticleData:Delete(id)
    if not self:CanDelete() then
        return false, "forbidden"
    end
    if not self:Get(id) then
        return false, "unknown"
    end
    Database():Delete(id)
    Database():RemoveDraft(OwnName(), id)
    addon.ArticleSync:Publish(id)
    return true
end

addon.ArticleData = ArticleData
addon.core.ArticleData = ArticleData
