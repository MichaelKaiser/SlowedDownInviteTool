-- SlowedDownInviteTool - Article Form
-- Edits one article: headline, expiry date, teaser flag, read tags and the Markdown body.

local addonName, addon = ...

local ArticleForm = {}
ArticleForm.__index = ArticleForm

local TAG_ROW_HEIGHT = 20
local MAX_TAG_ROWS = 8

addon.NewsUI = addon.NewsUI or {}

-- The client returns a typed pipe as "||"
local function ReadText(box)
    return ((box:GetText() or ""):gsub("||", "|"))
end

local function WriteText(box, text)
    box:SetText(((text or ""):gsub("|", "||")))
end

local function CreateLabel(parent, text, x, y)
    local label = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetText(text)
    addon.Styles.ApplyTextStyle(label, "secondary")
    return label
end

local function CreateCheck(parent, x, y, text)
    local check = { checkbox = addon.Checkbox:new(parent, x, y, 16) }
    check.label = CreateLabel(parent, text, x + 22, y - 2)
    check.checkbox:SetChecked(false)
    return check
end

-- callbacks = { discard, save, publish }
function ArticleForm:new(window, parent, width, height, callbacks)
    local self = setmetatable({ window = window, width = width, height = height, tags = {} }, ArticleForm)
    local database = addon.ArticleDatabase
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(width, height)
    self.frame = frame

    CreateLabel(frame, addon.L("ARTICLE_TITLE"), 0, 0)
    local background
    self.titleInput, background = window:CreateInput(frame, width)
    background:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -14)
    self.titleInput:SetMaxLetters(database.MAX_TITLE_LENGTH)

    CreateLabel(frame, addon.L("ARTICLE_EXPIRES"), 0, -48)
    self.expiresInput, background = window:CreateInput(frame, 90)
    background:SetPoint("TOPLEFT", frame, "TOPLEFT", 72, -42)
    self.expiresInput:SetMaxLetters(10)
    self.teaser = CreateCheck(frame, 176, -44, addon.L("ARTICLE_TEASER"))

    self.tagsButton = addon.Styles.CreateFlatButton(frame, nil, width, 22, "")
    self.tagsButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -70)
    self.tagsButton:SetScript("OnClick", function() self:ToggleTags() end)
    -- Many tag names are cut off instead of leaving the button
    self.tagsButton.label:SetWidth(width - 12)
    self.tagsButton.label:SetWordWrap(false)

    CreateLabel(frame, addon.L("ARTICLE_BODY"), 0, -104)
    self.previewButton = addon.Styles.CreateFlatButton(frame, nil, 90, 22, addon.L("ARTICLE_PREVIEW"))
    self.previewButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -96)
    self.previewButton:SetScript("OnClick", function() self:SetPreview(not self.previewing) end)

    self:CreateBody(width, height - 122 - 74)

    self.markUnread = CreateCheck(frame, 0, -(height - 68), addon.L("ARTICLE_MARK_UNREAD"))

    self.status = window:CreateStatusText(frame, width)
    self.status:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 30)

    local function Button(key, offset, buttonWidth, style, callback)
        local button = addon.Styles.CreateFlatButton(frame, nil, buttonWidth, 26, addon.L(key), style)
        button:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", offset, 0)
        button:SetScript("OnClick", callback)
        return button
    end
    local third = math.floor((width - 12) / 3)
    self.discardButton = Button("ARTICLE_DISCARD", 0, third, "danger", callbacks.discard)
    self.saveButton = Button("BUTTON_SAVE", third + 6, third, nil, callbacks.save)
    self.publishButton = Button("ARTICLE_PUBLISH", 2 * (third + 6), third, nil, callbacks.publish)

    frame:Hide()
    return self
end

function ArticleForm:CreateBody(width, height)
    local box = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    box:SetSize(width, height)
    box:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -122)
    box:SetBackdrop(addon.Styles.Backdrops.Minimal)
    box:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
    box:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    box:EnableMouse(true)

    local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 6, -4)
    scroll:SetSize(width - 30, height - 8)
    local input = CreateFrame("EditBox", nil, scroll)
    input:SetMultiLine(true)
    input:SetAutoFocus(false)
    input:SetFontObject("ChatFontNormal")
    input:SetTextColor(0.9, 0.9, 0.95, 1)
    input:SetWidth(width - 30)
    input:SetHeight(height - 8)
    input:SetMaxLetters(addon.ArticleDatabase.MAX_BODY_LENGTH)
    input:SetScript("OnEscapePressed", function(edit) edit:ClearFocus() end)
    -- Keeps the cursor visible while typing
    input:SetScript("OnCursorChanged", function(_, _, y, _, lineHeight)
        local offset, visible = scroll:GetVerticalScroll(), height - 8
        if -y < offset then
            scroll:SetVerticalScroll(-y)
        elseif -y + lineHeight > offset + visible then
            scroll:SetVerticalScroll(-y + lineHeight - visible)
        end
    end)
    scroll:SetScrollChild(input)
    box:SetScript("OnMouseDown", function() input:SetFocus() end)
    self.bodyInput, self.bodyScroll = input, scroll

    self.preview = addon.MarkdownView:new(box, width - 30, height - 8)
    self.preview.scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 6, -4)
    self.preview:SetShown(false)
end

function ArticleForm:SetPreview(previewing)
    self.previewing = previewing and true or false
    self.bodyInput:ClearFocus()
    self.bodyScroll:SetShown(not self.previewing)
    self.preview:SetShown(self.previewing)
    self.previewButton:SetText(addon.L(self.previewing and "ARTICLE_WRITE" or "ARTICLE_PREVIEW"))
    if self.previewing then
        self.preview:Render(ReadText(self.bodyInput))
    end
end

-- ============================================================================
-- Read tags
-- ============================================================================

function ArticleForm:UpdateTagsButton()
    local names = {}
    for _, tag in ipairs(addon.TagData:GetTags()) do
        if self.tags[tag.id] then
            names[#names + 1] = tag.name
        end
    end
    local text = addon.L("ARTICLE_EVERYONE")
    if #names > 0 then
        text = table.concat(names, ", ")
    elseif next(self.tags) then
        -- Only deleted tags are left
        text = addon.L("ARTICLE_NOBODY")
    end
    self.tagsButton:SetText(addon.L("ARTICLE_VISIBLE_FOR") .. " " .. (text:gsub("|", "||")))
end

function ArticleForm:SetTag(id, selected)
    self.tags[id] = selected or nil
    self:UpdateTagsButton()
    self:RenderTags()
end

function ArticleForm:RenderTags()
    local tags = addon.TagData:GetTags()
    for index, tag in ipairs(tags) do
        local row = self.tagList:GetRow(index, function(row)
            row.checkbox = addon.Checkbox:new(row.frame, 4, -2, 16)
            row.name = self.window:CreateCell(row.frame, 26, self.width - 60, "")
            row.frame:SetScript("OnClick", function() self:SetTag(row.id, not self.tags[row.id]) end)
            row.checkbox.onStateChanged = function() self:SetTag(row.id, row.checkbox:IsChecked()) end
        end)
        row.id = tag.id
        row.name:SetText(tag.name)
        row.checkbox:SetChecked(self.tags[tag.id] == true)
    end
    local rows = math.max(1, math.min(#tags, MAX_TAG_ROWS))
    self.tagList:Update(#tags)
    -- The list keeps its first height, which would scroll into empty space
    self.tagList.content:SetHeight(math.max(rows, #tags) * TAG_ROW_HEIGHT)
    self.tagList.scroll:SetHeight(rows * TAG_ROW_HEIGHT)
    self.tagPopup:SetHeight(rows * TAG_ROW_HEIGHT + 8)
end

function ArticleForm:ToggleTags()
    if not self.tagPopup then
        local popup = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
        popup:SetWidth(self.width)
        popup:SetPoint("TOPLEFT", self.tagsButton, "BOTTOMLEFT", 0, -2)
        popup:SetFrameStrata("DIALOG")
        popup:SetBackdrop(addon.Styles.Backdrops.Minimal)
        popup:SetBackdropColor(0.08, 0.08, 0.1, 1)
        popup:SetBackdropBorderColor(0.4, 0.4, 0.45, 1)
        popup:EnableMouse(true)
        popup:Hide()
        self.tagPopup = popup
        self.tagList = self.window:CreateRowList(popup, self.width - 30, MAX_TAG_ROWS * TAG_ROW_HEIGHT,
            TAG_ROW_HEIGHT)
        self.tagList.scroll:SetPoint("TOPLEFT", popup, "TOPLEFT", 4, -4)
    end
    if self.tagPopup:IsShown() then
        self.tagPopup:Hide()
    else
        self.tagPopup:Show()
        self:RenderTags()
    end
end

-- ============================================================================
-- Content
-- ============================================================================

local function Snapshot(values)
    local tags = {}
    for id in pairs(values.tags) do
        tags[#tags + 1] = id
    end
    table.sort(tags)
    return table.concat({
        values.title, values.body, values.expires, table.concat(tags, "+"),
        tostring(values.teaser), tostring(values.markUnread),
    }, "\31")
end

-- values = { id, title, body, expires, tags, teaser, markUnread, base }; base marks changes of a
-- published article.
function ArticleForm:Load(values)
    self.id, self.base = values.id, values.base
    self.titleInput:ClearFocus()
    self.expiresInput:ClearFocus()
    WriteText(self.titleInput, values.title)
    WriteText(self.bodyInput, values.body)
    WriteText(self.expiresInput, values.expires)
    self.bodyScroll:SetVerticalScroll(0)
    self.teaser.checkbox:SetChecked(values.teaser == true)
    self.markUnread.checkbox:SetChecked(values.markUnread == true)
    if self.base then
        self.markUnread.checkbox:Show()
        self.markUnread.label:Show()
    else
        self.markUnread.checkbox:Hide()
        self.markUnread.label:Hide()
    end
    self.tags = {}
    for id in pairs(values.tags or {}) do
        self.tags[id] = true
    end
    self:UpdateTagsButton()
    if self.tagPopup then
        self.tagPopup:Hide()
    end
    self:SetPreview(false)
    self.status:SetText("")
    self.discardButton:SetText(addon.L("ARTICLE_DISCARD"))
    self:MarkClean()
end

function ArticleForm:Read()
    local tags = {}
    for id in pairs(self.tags) do
        tags[id] = true
    end
    return {
        id = self.id,
        base = self.base,
        title = ReadText(self.titleInput),
        body = ReadText(self.bodyInput),
        expires = ReadText(self.expiresInput),
        tags = tags,
        teaser = self.teaser.checkbox:IsChecked(),
        markUnread = self.base ~= nil and self.markUnread.checkbox:IsChecked(),
    }
end

function ArticleForm:MarkClean()
    self.clean = Snapshot(self:Read())
end

function ArticleForm:IsDirty()
    return Snapshot(self:Read()) ~= self.clean
end

function ArticleForm:IsEmpty()
    local values = self:Read()
    return values.title:match("%S") == nil and values.body:match("%S") == nil
end

function ArticleForm:SetStatus(message, style)
    self.window:SetStatus(self.status, message, style or "normal")
end

addon.NewsUI.ArticleForm = ArticleForm
