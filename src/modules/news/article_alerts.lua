-- SlowedDownInviteTool - Article Alerts
-- Raises the alerts of guild articles: as soon as an article arrives, or at its alert time. What
-- fell due while logged out follows after the login. Every alert is raised once per account, and
-- a waiting one disappears with its article.

local addonName, addon = ...

addon.NewsUI = addon.NewsUI or {}

-- After the article synchronization of the login, so deleted and changed articles are known
local LOGIN_DELAY = 20
local PREFIX = "article:"

local ArticleAlerts = { generation = 0 }

local function Now()
    return (_G.GetServerTime or _G.time or os.time)()
end

local function Earlier(a, b)
    return (a and a < b) and a or b
end

-- Waiting alerts of articles that were deleted, have expired or got another alert
local function RemoveOutdated(current)
    for _, alert in ipairs(addon.Alerts:GetAll()) do
        if type(alert.key) == "string" and alert.key:sub(1, #PREFIX) == PREFIX and not current[alert.key] then
            addon.Alerts:Remove(alert.id)
        end
    end
end

-- Raises what is due; returns the time of the next alert or expiry, or nil
local function Raise()
    local data, now = addon.ArticleData, Now()
    local articles = data:GetAlertArticles()
    local current, nextTime = {}, nil
    for _, article in ipairs(articles) do
        current[data:AlertKey(article)] = true
    end
    RemoveOutdated(current)

    for _, article in ipairs(articles) do
        if article.expires then
            nextTime = Earlier(nextTime, article.expires + 1)
        end
        if not data:IsAlerted(article) and data:CanSee(article) then
            if article.alertAt and article.alertAt > now then
                nextTime = Earlier(nextTime, article.alertAt)
            else
                -- The author is only reminded of alerts with a time
                if article.alertAt or not data:IsOwnArticle(article) then
                    addon.Alerts:Push(article.alertIcon, (article.alertText:gsub("|", "||")),
                        data:AlertKey(article))
                end
                data:MarkAlerted(article)
            end
        end
    end
    return nextTime
end

function ArticleAlerts:Check()
    -- Without the guild data the articles look gone
    if not self.active or not self.ready or self.checking or not addon.Storage:GuildKey()
        or not addon.ArticleDatabase:IsAvailable() then
        return
    end
    self.checking = true
    local ok, nextTime = pcall(Raise)
    self.checking = false
    if not ok then
        addon.log.error("Article alerts failed: %s", tostring(nextTime))
        return
    end
    self:Schedule(nextTime)
end

function ArticleAlerts:Schedule(at)
    if not at or (self.timerAt and self.timerAt <= at) or not (_G.C_Timer and _G.C_Timer.After) then
        return
    end
    self.timerAt = at
    self.generation = self.generation + 1
    local generation = self.generation
    _G.C_Timer.After(math.max(1, at - Now()), function()
        if generation == self.generation then
            self.timerAt = nil
            self:Check()
        end
    end)
end

function ArticleAlerts:Start()
    self.active = true
    for _, eventName in ipairs({ "ARTICLES_CHANGED", "TAGS_CHANGED", "ROLE_CHANGED" }) do
        addon.events:Register("news.alerts", eventName, function()
            self:Check()
        end)
    end
    if not (_G.C_Timer and _G.C_Timer.After) then
        self.ready = true
    end
    if self.ready then
        self:Check()
    elseif not self.waiting then
        self.waiting = true
        _G.C_Timer.After(LOGIN_DELAY, function()
            self.ready = true
            self:Check()
        end)
    end
end

function ArticleAlerts:Stop()
    self.active = false
    self.timerAt = nil
    self.generation = self.generation + 1
end

addon.NewsUI.Alerts = ArticleAlerts
