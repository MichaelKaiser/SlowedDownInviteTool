-- SlowedDownInviteTool - "Slowed Down Daily"
-- A newspaper page with the teased articles. It opens by itself after the login while teased
-- articles are unread, never in combat or in an instance.

local addonName, addon = ...

addon.NewsUI = addon.NewsUI or {}

local WIDTH, HEIGHT = 640, 560
local PAGE_WIDTH = 580
local PAGE_HEIGHT = HEIGHT - 116
local COLUMN_GAP = 24
local TEASER_WORDS = 30
-- After the article synchronization of the login
local LOGIN_DELAY = 25
-- Articles that arrive later than this after the login wait for the next one
local LATE_ARRIVAL = 300
local REDRAW_DELAY = 0.2

local INK = { 0.14, 0.09, 0.03 }
local MUTED = { 0.36, 0.26, 0.14 }
local LINK_COLOR = "ff8c1405"
local LINK_PREFIX = "addon:" .. addonName .. ":"
local MASTHEAD_FONT = addon.ASSET_PATH .. "fonts/UnifrakturMaguntia-Book.ttf"
local HEADLINE_FONT = addon.ASSET_PATH .. "fonts/OldStandard-Bold.ttf"
local BODY_FONT = addon.ASSET_PATH .. "fonts/OldStandard-Regular.ttf"
local DATE_FONT = addon.ASSET_PATH .. "fonts/OldStandard-Italic.ttf"
local FALLBACK_FONT = "Fonts\\MORPHEUS.ttf"

local Daily = { strings = {}, lines = {} }

local function Now()
    return (_G.GetTime or os.clock)()
end

local function Busy()
    if _G.InCombatLockdown and InCombatLockdown() then
        return true
    end
    return _G.IsInInstance ~= nil and IsInInstance() and true or false
end

local function SetFont(fontString, path, size)
    if fontString:SetFont(path, size, "") == false then
        fontString:SetFont(FALLBACK_FONT, size, "")
    end
end

-- Draws the text again even when it did not change
local function SetText(fontString, value)
    fontString:SetText("")
    fontString:SetText(value)
end

-- The client reads a font file at its first use and may not draw text that was set before. Using
-- every font at load time has them ready when the page opens.
if CreateFrame then
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1)
    holder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    holder:SetAlpha(0)
    for _, path in ipairs({ MASTHEAD_FONT, HEADLINE_FONT, BODY_FONT, DATE_FONT }) do
        local text = holder:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
        SetFont(text, path, 12)
        text:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
        text:SetText("Slowed Down Daily")
    end
end

local function Text(parent, path, size, color, justify)
    local text = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    SetFont(text, path, size)
    text:SetTextColor(color[1], color[2], color[3], 1)
    text:SetShadowOffset(0, 0)
    text:SetJustifyH(justify or "LEFT")
    text:SetJustifyV("TOP")
    text:SetWordWrap(true)
    return text
end

local function Acquire(pool, create)
    local index = pool.used + 1
    pool.used = index
    local object = pool[index]
    if not object then
        object = create()
        pool[index] = object
    end
    object:ClearAllPoints()
    object:Show()
    return object
end

local function Rule(parent, y, height)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(INK[1], INK[2], INK[3], 0.8)
    line:SetSize(PAGE_WIDTH, height)
    line:SetPoint("TOP", parent, "TOP", 0, y)
end

function Daily:Create()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(110)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetScript("OnMouseDown", function() frame:StartMoving() end)
    frame:SetScript("OnMouseUp", function() frame:StopMovingOrSizing() end)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropBorderColor(0.45, 0.32, 0.16, 1)
    self.frame = frame

    -- The plain color shows where the client lacks the parchment texture
    local paper = frame:CreateTexture(nil, "BACKGROUND")
    paper:SetColorTexture(0.85, 0.76, 0.57, 1)
    paper:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    paper:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    local parchment = frame:CreateTexture(nil, "BORDER")
    parchment:SetTexture("Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal")
    parchment:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    parchment:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)

    local masthead = Text(frame, MASTHEAD_FONT, 40, INK, "CENTER")
    masthead:SetPoint("TOP", frame, "TOP", 0, -16)
    masthead:SetWidth(PAGE_WIDTH)
    self.masthead = masthead
    Rule(frame, -68, 2)
    self.dateline = Text(frame, DATE_FONT, 12, MUTED, "CENTER")
    self.dateline:SetPoint("TOP", frame, "TOP", 0, -74)
    self.dateline:SetWidth(PAGE_WIDTH)
    Rule(frame, -92, 1)
    Rule(frame, -95, 1)

    self.closeButton = addon.Styles.CreateFlatButton(frame, nil, 24, 24, addon.L("BUTTON_CLOSE"),
        "danger", "SDIT_FontClose")
    self.closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -8)
    self.closeButton:SetScript("OnClick", function() frame:Hide() end)

    self.scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    self.scroll:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
    self.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -104)
    self.content = CreateFrame("Frame", nil, self.scroll)
    self.content:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
    self.scroll:SetScrollChild(self.content)
    -- For the "read on" links within the teasers; the window can still be dragged there
    self.content:EnableMouse(true)
    self.content:SetScript("OnMouseDown", function() frame:StartMoving() end)
    self.content:SetScript("OnMouseUp", function() frame:StopMovingOrSizing() end)
    self.content:SetHyperlinksEnabled(true)
    self.content:SetScript("OnHyperlinkClick", function(_, link)
        if link:sub(1, #LINK_PREFIX) == LINK_PREFIX then
            self:Open(link:sub(#LINK_PREFIX + 1))
        end
    end)
    frame:Hide()
end

function Daily:Line(x, y, width, height)
    local line = Acquire(self.lines, function()
        return self.content:CreateTexture(nil, "ARTWORK")
    end)
    line:SetColorTexture(INK[1], INK[2], INK[3], 0.5)
    line:SetSize(width, height)
    line:SetPoint("TOPLEFT", self.content, "TOPLEFT", x, -y)
end

function Daily:Text(value, x, y, width, path, size)
    local text = Acquire(self.strings, function()
        return Text(self.content, path, size, INK)
    end)
    SetFont(text, path, size)
    text:SetWidth(width)
    text:SetPoint("TOPLEFT", self.content, "TOPLEFT", x, -y)
    SetText(text, value)
    local height = text:GetStringHeight()
    return height and height > 0 and height or size + 2
end

-- One teaser in a column; returns the y below it.
function Daily:Article(article, x, y, width, headlineSize, bodySize)
    y = y + self:Text((article.title:gsub("|", "||")), x, y, width, HEADLINE_FONT, headlineSize) + 4
    local teaser = addon.Markdown.Teaser(article.body, TEASER_WORDS):gsub("[%.,:;]+$", "")
    local link = "|c" .. LINK_COLOR .. "|H" .. LINK_PREFIX .. article.id .. "|h"
        .. addon.L("DAILY_READ_MORE") .. "|h|r"
    return y + self:Text(teaser .. "... " .. link, x, y, width, BODY_FONT, bodySize) + 8
end

function Daily:Render(teasers)
    for _, pool in ipairs({ self.strings, self.lines }) do
        pool.used = 0
        for _, object in ipairs(pool) do
            object:Hide()
        end
    end

    self.shownTeasers = teasers
    SetText(self.masthead, addon.L("DAILY_TITLE"))
    SetText(self.dateline, addon.ArticleData:FormatDate((_G.time or os.time)()))
    local y = 0
    if #teasers == 0 then
        y = self:Text(addon.L("DAILY_EMPTY"), 0, 20, PAGE_WIDTH, BODY_FONT, 14) + 20
    else
        -- The newest article leads across the page, the others share two columns
        y = self:Article(teasers[1], 0, y, PAGE_WIDTH, 24, 15)
        if #teasers > 1 then
            local columnWidth = (PAGE_WIDTH - COLUMN_GAP) / 2
            local top = y + 4
            local heights = { top + 8, top + 8 }
            for index = 2, #teasers do
                local column = heights[1] <= heights[2] and 1 or 2
                local x = (column - 1) * (columnWidth + COLUMN_GAP)
                if heights[column] > top + 8 then
                    self:Line(x, heights[column], columnWidth, 1)
                    heights[column] = heights[column] + 10
                end
                heights[column] = self:Article(teasers[index], x, heights[column], columnWidth, 16, 13)
            end
            self:Line(0, top, PAGE_WIDTH, 1)
            y = math.max(heights[1], heights[2])
            self:Line(columnWidth + COLUMN_GAP / 2, top + 8, 1, y - top - 8)
        end
    end
    self.content:SetHeight(math.max(PAGE_HEIGHT, y + 8))
end

function Daily:Show(teasers)
    if not self.frame then
        self:Create()
    end
    self:Render(teasers)
    self.scroll:SetVerticalScroll(0)
    self.frame:Show()
    -- Once more when the page is on screen: draws what was missing and corrects the heights
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(REDRAW_DELAY, function()
            if self:IsShown() then
                self:Render(self.shownTeasers)
            end
        end)
    end
end

function Daily:IsShown()
    return self.frame ~= nil and self.frame:IsShown() and true or false
end

function Daily:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

local function CurrentTeasers()
    local teasers = addon.ArticleData:GetTeasers(true)
    if #teasers == 0 then
        teasers = addon.ArticleData:GetTeasers(false)
    end
    return teasers
end

-- With an article id: shows it in the main window. Without: the page, with the unread teasers or
-- otherwise all of them.
function Daily:Open(articleId)
    if articleId then
        if addon.UI:Open("news.article", articleId) then
            self:Hide()
        end
        return true
    end
    self:Show(CurrentTeasers())
    return true
end

-- ============================================================================
-- Opening after the login
-- ============================================================================

function Daily:TryAutoShow()
    if not self.active or self.autoShown or not self.readyAt then
        return
    end
    if Now() - self.readyAt > LATE_ARRIVAL and not self.waiting then
        return
    end
    local teasers = addon.ArticleData:GetTeasers(true)
    if #teasers == 0 then
        return
    end
    if Busy() then
        self:WaitUntilFree()
        return
    end
    self.autoShown, self.waiting = true, false
    self:Show(teasers)
end

function Daily:WaitUntilFree()
    self.waiting = true
    if not self.eventFrame then
        self.eventFrame = CreateFrame("Frame")
        self.eventFrame:SetScript("OnEvent", function()
            if self.waiting then
                self:TryAutoShow()
            end
        end)
    end
    self.eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    self.eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
end

function Daily:OnChanged()
    if self:IsShown() then
        self:Render(CurrentTeasers())
    else
        self:TryAutoShow()
    end
end

function Daily:Start()
    self.active = true
    addon.events:Register("news.daily", "ARTICLES_CHANGED", function()
        self:OnChanged()
    end)
    if not self.readyAt and _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(LOGIN_DELAY, function()
            self.readyAt = self.readyAt or Now()
            self:TryAutoShow()
        end)
    end
end

function Daily:Stop()
    self.active = false
    self:Hide()
end

addon.NewsUI.Daily = Daily
