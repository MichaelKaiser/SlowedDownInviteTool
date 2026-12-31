-- SlowedDownInviteTool - Articles Tab
-- Headlines on the left, the chosen article or the form on the right.

local addonName, addon = ...

addon.NewsUI = addon.NewsUI or {}

local LIST_WIDTH = 170
local ROW_HEIGHT = 34
local SELECTED_COLOR = { 0.32, 0.27, 0.05, 0.9 }

local ERRORS = {
    forbidden = "GUILD_FORBIDDEN",
    unavailable = "ARTICLE_UNAVAILABLE",
    invalid_title = "ARTICLE_INVALID_TITLE",
    invalid_body = "ARTICLE_INVALID_BODY",
    invalid_date = "ARTICLE_INVALID_DATE",
    expired = "ARTICLE_EXPIRED_DATE",
    too_many = "ARTICLE_TOO_MANY",
    invalid_alert_icon = "ARTICLE_SAVE_FAILED",
    invalid_alert_text = "ARTICLE_INVALID_ALERT_TEXT",
    invalid_alert_time = "ARTICLE_INVALID_ALERT_TIME",
    alert_past = "ARTICLE_ALERT_PAST",
    alert_after_expiry = "ARTICLE_ALERT_AFTER_EXPIRY",
}

local ArticlesTab = {}
ArticlesTab.__index = ArticlesTab

local function Data()
    return addon.ArticleData
end

function ArticlesTab:new(window, panel)
    local self = setmetatable({ window = window, panel = panel, mode = "none", entries = {} }, ArticlesTab)
    local layout = window.LAYOUT
    local padding = layout.padding
    local height = window.content:GetHeight() - 2 * padding
    local rightX = padding + LIST_WIDTH + layout.scrollbarInset + 8
    local rightWidth = window.content:GetWidth() - rightX - padding

    self.list = window:CreateRowList(panel, LIST_WIDTH, height - layout.buttonHeight - padding, ROW_HEIGHT)
    self.list.scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", padding, -padding)

    self.newButton = addon.Styles.CreateFlatButton(
        panel, nil, LIST_WIDTH, layout.buttonHeight, addon.L("ARTICLE_NEW"))
    self.newButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", padding, padding)
    self.newButton:SetScript("OnClick", function() self:NewArticle() end)

    self.hint = panel:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.hint:SetPoint("TOPLEFT", panel, "TOPLEFT", rightX, -padding)
    self.hint:SetWidth(rightWidth)
    self.hint:SetJustifyH("LEFT")
    addon.Styles.ApplyTextStyle(self.hint, "secondary")

    self.view = addon.MarkdownView:new(panel, rightWidth - layout.scrollbarInset,
        height - layout.buttonHeight - 8)
    self.view.scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", rightX, -padding)

    self.editButton = addon.Styles.CreateFlatButton(
        panel, nil, layout.buttonWidth, layout.buttonHeight, addon.L("ARTICLE_EDIT"))
    self.editButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", rightX, padding)
    self.editButton:SetScript("OnClick", function() self:Edit() end)

    self.deleteButton = addon.Styles.CreateFlatButton(
        panel, nil, layout.buttonWidth, layout.buttonHeight, addon.L("BUTTON_DELETE"), "danger")
    self.deleteButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -padding, padding)
    self.deleteButton:SetScript("OnClick", function() self:Delete() end)

    self.form = addon.NewsUI.ArticleForm:new(window, panel, rightWidth, height, {
        discard = function() self:Discard() end,
        save = function() self:Save() end,
        publish = function() self:Publish() end,
    })
    self.form.frame:SetPoint("TOPLEFT", panel, "TOPLEFT", rightX, -padding)

    self:RenderList()
    self:SetMode("none")
    addon.NewsUI.tab = self
    return self
end

-- Whether the player can see the tab right now
function ArticlesTab:IsWatched()
    return self.window:IsShown() and self.window.activeTab == "news" and not self.window.isMinimized
end

-- ============================================================================
-- Headline list
-- ============================================================================

function ArticlesTab:CreateRow(row)
    local function Line(y, font)
        local text = row.frame:CreateFontString(nil, "ARTWORK", font)
        text:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 6, y)
        text:SetWidth(LIST_WIDTH - 10)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        return text
    end
    row.title = Line(-4, "SDIT_FontNormal")
    row.meta = Line(-19, "SDIT_FontSmall")
    row.frame:SetScript("OnClick", function() self:Select(row.entry.id) end)
end

function ArticlesTab:RenderList()
    local entries = Data():GetList()
    for index, entry in ipairs(entries) do
        local row = self.list:GetRow(index, function(row) self:CreateRow(row) end)
        row.entry = entry
        local title = entry.title ~= "" and entry.title or addon.L("ARTICLE_UNTITLED")
        row.title:SetText((entry.unread and "* " or "") .. (title:gsub("|", "||")))
        addon.Styles.ApplyTextStyle(row.title, "normal")
        if entry.unread then
            row.title:SetTextColor(1, 0.82, 0, 1)
        end

        local meta = Data():FormatDate(entry.created)
        if entry.draft then
            meta = addon.L(entry.new and "ARTICLE_DRAFT" or "ARTICLE_CHANGE_DRAFT")
        end
        row.meta:SetText(meta)
        addon.Styles.ApplyTextStyle(row.meta, entry.draft and "warning" or "secondary")

        if entry.id == self.selectedId then
            row.frame:SetBackdropColor(unpack(SELECTED_COLOR))
        elseif index % 2 == 0 then
            row.frame:SetBackdropColor(0.15, 0.15, 0.18, 0.6)
        else
            row.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.4)
        end
    end
    self.list:Update(#entries)
    self.entries = entries
    self.newButton:SetShown(Data():CanWrite())
end

local function FindEntry(entries, id)
    for _, entry in ipairs(entries) do
        if entry.id == id then
            return entry
        end
    end
    return nil
end

-- ============================================================================
-- Right side
-- ============================================================================

function ArticlesTab:SetMode(mode)
    self.mode = mode
    self.view:SetShown(mode == "view")
    self.editButton:SetShown(mode == "view" and Data():CanWrite())
    self.deleteButton:SetShown(mode == "view" and Data():CanDelete())
    self.form.frame:SetShown(mode == "form")
    self.hint:SetShown(mode == "none")
    if mode == "none" then
        self.hint:SetText(addon.L(#self.entries > 0 and "ARTICLE_SELECT" or "ARTICLE_NONE"))
    end
end

local function Meta(article)
    local data = Data()
    local meta = addon.L("ARTICLE_BY"):format(article.author, data:FormatDate(article.created))
    if article.editor then
        meta = meta .. "\n" .. addon.L("ARTICLE_EDITED_BY"):format(article.editor, data:FormatDate(article.rev))
    end
    if article.expires then
        meta = meta .. "\n" .. addon.L("ARTICLE_EXPIRES_ON"):format(data:FormatDate(article.expires))
    end
    return meta
end

-- Shows a published article; an unchanged one keeps its scroll position.
function ArticlesTab:ShowArticle(id)
    local article = id and Data():Get(id)
    if not article then
        self.selectedId, self.shownRev = nil, nil
        self:RenderList()
        self:SetMode("none")
        return false
    end
    local changed = self.mode ~= "view" or self.selectedId ~= id or self.shownRev ~= article.rev
    self.selectedId, self.shownRev = id, article.rev
    if changed then
        self.confirmDelete = false
        self.deleteButton:SetText(addon.L("BUTTON_DELETE"))
        self.view:Render(article.body, article.title, Meta(article))
    end
    self:SetMode("view")
    if self:IsWatched() then
        Data():MarkRead(id)
    end
    self:RenderList()
    return true
end

function ArticlesTab:OpenForm(values)
    self.selectedId = values.id
    self.confirmDiscard = false
    self.form:Load(values)
    self:SetMode("form")
    self:RenderList()
    self:CheckBase()
end

-- Warns when the article of the edited changes changed or was deleted meanwhile.
function ArticlesTab:CheckBase()
    if not self.form.base then
        return
    end
    local article = Data():Get(self.form.id)
    if not article then
        self.form:SetStatus(addon.L("ARTICLE_DELETED_MEANWHILE"), "warning")
    elseif article.rev ~= self.form.base then
        self.form:SetStatus(addon.L("ARTICLE_CHANGED_MEANWHILE"), "warning")
    end
end

local function StoreDraft(self)
    self.busy = true
    local saved, idOrReason = Data():SaveDraft(self.form:Read())
    self.busy = false
    if saved then
        self.form.id = idOrReason
        self.selectedId = idOrReason
        self.form:MarkClean()
    end
    return saved, idOrReason
end

-- Keeps what was typed as a draft before the form is left.
function ArticlesTab:AutoSave()
    if self.mode == "form" and self.form:IsDirty() and (self.form.id or not self.form:IsEmpty()) then
        StoreDraft(self)
    end
end

function ArticlesTab:Select(id)
    self:AutoSave()
    local entry = FindEntry(Data():GetList(), id)
    local draft = entry and entry.new and Data():GetDraft(id)
    if draft then
        self:OpenForm(draft)
        return true
    end
    return self:ShowArticle(id)
end

function ArticlesTab:NewArticle()
    self:AutoSave()
    self:OpenForm({ tags = {} })
end

function ArticlesTab:Edit()
    local article = self.selectedId and Data():Get(self.selectedId)
    if not article or not Data():CanWrite() then
        return
    end
    local draft = Data():GetDraft(article.id)
    if draft then
        draft.base = draft.base or article.rev
        self:OpenForm(draft)
        return
    end
    self:OpenForm({
        id = article.id,
        base = article.rev,
        title = article.title,
        body = article.body,
        expires = article.expires and Data():FormatDate(article.expires) or "",
        tags = article.tags,
        teaser = article.teaser,
        alert = article.alertIcon ~= nil,
        alertIcon = article.alertIcon,
        alertText = article.alertText,
        alertDate = article.alertAt and Data():FormatDate(article.alertAt) or "",
        alertTime = article.alertAt and date("%H:%M", article.alertAt) or "",
    })
end

function ArticlesTab:SetError(reason)
    self.form:SetStatus(addon.L(ERRORS[reason] or "ARTICLE_SAVE_FAILED"), "error")
end

function ArticlesTab:Save()
    local saved, reason = StoreDraft(self)
    if not saved then
        self:SetError(reason)
        return false
    end
    self:RenderList()
    self.form:SetStatus(addon.L("ARTICLE_SAVED"), "success")
    return true
end

function ArticlesTab:Publish()
    self.busy = true
    local published, idOrReason = Data():Publish(self.form:Read())
    self.busy = false
    if not published then
        self:SetError(idOrReason)
        return false
    end
    self.form:MarkClean()
    self.shownRev = nil
    self:ShowArticle(idOrReason)
    return true
end

-- The first click asks for confirmation when something would be lost.
function ArticlesTab:Discard()
    local id = self.form.id
    local losing = Data():GetDraft(id) ~= nil or (self.form:IsDirty() and not self.form:IsEmpty())
    if losing and not self.confirmDiscard then
        self.confirmDiscard = true
        self.form.discardButton:SetText(addon.L("ARTICLE_CONFIRM"))
        return false
    end
    self.busy = true
    if id then
        Data():DiscardDraft(id)
    end
    self.busy = false
    -- Leaving the form this way must not save it again
    self.mode, self.shownRev = "none", nil
    self:ShowArticle(id)
    return true
end

-- The first click asks for confirmation.
function ArticlesTab:Delete()
    if not self.confirmDelete then
        self.confirmDelete = true
        self.deleteButton:SetText(addon.L("ARTICLE_CONFIRM"))
        return false
    end
    self.busy = true
    local deleted = Data():Delete(self.selectedId)
    self.busy = false
    self.confirmDelete = false
    self.shownRev = nil
    self:ShowArticle(nil)
    return deleted
end

-- ============================================================================
-- Updates
-- ============================================================================

-- Data or rights changed
function ArticlesTab:Refresh()
    if self.busy then
        return
    end
    self:RenderList()
    if self.mode == "view" then
        self:ShowArticle(self.selectedId)
    elseif self.mode == "form" then
        self:CheckBase()
    else
        self:SetMode("none")
    end
end

function ArticlesTab:OnShow()
    -- The controller is reused after the module was disabled and enabled again
    addon.NewsUI.tab = self
    -- Subscribed on every show: disabling the module removes the subscriptions
    for _, eventName in ipairs({ "ARTICLES_CHANGED", "TAGS_CHANGED", "ROLE_CHANGED" }) do
        addon.events:Register("news.tab", eventName, function()
            self:Refresh()
        end)
    end
    addon.events:Register("news.tab", "ARTICLES_READ", function()
        self:RenderList()
    end)
    self:Refresh()
end

function ArticlesTab:OnHide()
    self:AutoSave()
end

function ArticlesTab:OnRelease()
    self:AutoSave()
    addon.events:UnregisterAll("news.tab")
    if addon.NewsUI.tab == self then
        addon.NewsUI.tab = nil
    end
end

-- Drafts survive a logout or reload
if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGOUT")
    frame:SetScript("OnEvent", function()
        if addon.NewsUI.tab then
            addon.NewsUI.tab:AutoSave()
        end
    end)
end

addon.NewsUI.ArticlesTab = ArticlesTab

function addon.NewsUI.RegisterSettingsTabs()
    addon.UI:RegisterSettingsTab("news", "news", "SETTINGS_TAB_NEWS", function(window, panel)
        return ArticlesTab:new(window, panel)
    end, nil, { fillsPanel = true })
end
