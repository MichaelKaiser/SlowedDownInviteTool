-- SlowedDownInviteTool - Markdown View
-- A scrolled area that shows a headline and Markdown. Built from font strings and lines, as the
-- HTML widget of the client has no tables.

local addonName, addon = ...

local MarkdownView = {}
MarkdownView.__index = MarkdownView

local COLORS = { bold = "ffffd100", italic = "ff9fc5ff" }
local TEXT = { 0.9, 0.9, 0.95 }
local MUTED = { 0.6, 0.6, 0.65 }
local HEADING = { 1, 0.82, 0 }
local LINE = { 0.4, 0.4, 0.48 }
local HEADING_SIZES = { 8, 5, 2 }
local BLOCK_GAP = 8
local CELL_PADDING = 4
local INDENT = 14

local function FontPath()
    return addon.FontManager and addon.FontManager:GetSelectedPath() or "Fonts\\FRIZQT__.TTF"
end

local function FontSize()
    return addon.FontManager and addon.FontManager:GetSize() or 12
end

function MarkdownView:new(parent, width, height)
    local self = setmetatable({ strings = {}, lines = {}, width = width }, MarkdownView)
    self.scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    self.scroll:SetSize(width, height)
    self.content = CreateFrame("Frame", nil, self.scroll)
    self.content:SetSize(width, height)
    self.scroll:SetScrollChild(self.content)
    self.height = height
    return self
end

function MarkdownView:SetShown(shown)
    self.scroll:SetShown(shown)
end

function MarkdownView:SetHeight(height)
    self.height = height
    self.scroll:SetHeight(height)
end

function MarkdownView:_Acquire(pool, create)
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

-- Places a text and returns its height.
function MarkdownView:_Text(text, x, y, width, size, color, justify)
    local fontString = self:_Acquire(self.strings, function()
        return self.content:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    end)
    fontString:SetFont(FontPath(), size, "")
    fontString:SetWidth(width)
    fontString:SetJustifyH(justify or "LEFT")
    fontString:SetJustifyV("TOP")
    fontString:SetWordWrap(true)
    fontString:SetTextColor(color[1], color[2], color[3], 1)
    fontString:SetPoint("TOPLEFT", self.content, "TOPLEFT", x, -y)
    fontString:SetText(text)
    local height = fontString:GetStringHeight()
    return height and height > 0 and height or size + 2
end

function MarkdownView:_Line(x, y, width, height, color)
    local line = self:_Acquire(self.lines, function()
        return self.content:CreateTexture(nil, "BACKGROUND")
    end)
    line:SetColorTexture(color[1], color[2], color[3], 1)
    line:SetSize(width, height)
    line:SetPoint("TOPLEFT", self.content, "TOPLEFT", x, -y)
end

-- Width each column wants, shrunk to the available width
function MarkdownView:_ColumnWidths(block, size)
    local widths, total = {}, 0
    local rows = { block.header }
    for _, row in ipairs(block.rows) do
        rows[#rows + 1] = row
    end
    for column = 1, #block.header do
        local widest = 20
        for _, row in ipairs(rows) do
            local text = addon.Markdown.Inline(row[column] or "", COLORS)
            local visible = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            -- An estimate: the client cannot measure a string before it is laid out
            widest = math.max(widest, addon.ArticleDatabase.Length(visible) * size * 0.55)
        end
        widths[column] = widest + 2 * CELL_PADDING
        total = total + widths[column]
    end
    local available = self.width - 2
    if total > available then
        -- Narrow columns keep their width; wide ones share the rest, but none gets too thin
        local share = available / #widths
        local minimum = share * 0.6
        local narrow, wide, count = 0, 0, 0
        for _, width in ipairs(widths) do
            if width <= share then
                narrow = narrow + width
            else
                wide = wide + width - minimum
                count = count + 1
            end
        end
        local rest = available - narrow - count * minimum
        for column, width in ipairs(widths) do
            if width > share then
                widths[column] = math.floor(minimum + rest * (width - minimum) / wide)
            end
        end
    end
    return widths
end

function MarkdownView:_Table(block, y, size)
    local widths = self:_ColumnWidths(block, size)
    local tableWidth = 0
    for _, width in ipairs(widths) do
        tableWidth = tableWidth + width
    end
    local top = y
    self:_Line(0, y, tableWidth, 1, LINE)

    local function Row(cells, color)
        local x, height = 0, size + 2
        for column, width in ipairs(widths) do
            local text = addon.Markdown.Inline(cells[column] or "", COLORS)
            height = math.max(height, self:_Text(text, x + CELL_PADDING, y + CELL_PADDING,
                width - 2 * CELL_PADDING, size, color, block.aligns[column]))
            x = x + width
        end
        y = y + height + 2 * CELL_PADDING
        self:_Line(0, y, tableWidth, 1, LINE)
    end

    Row(block.header, HEADING)
    for _, row in ipairs(block.rows) do
        Row(row, TEXT)
    end

    local x = 0
    self:_Line(0, top, 1, y - top, LINE)
    for _, width in ipairs(widths) do
        x = x + width
        self:_Line(x - 1, top, 1, y - top, LINE)
    end
    return y + 1
end

function MarkdownView:_Block(block, y, size)
    local width = self.width
    local inline = addon.Markdown.Inline
    if block.type == "heading" then
        local fontSize = size + HEADING_SIZES[block.level]
        return y + 4 + self:_Text(inline(block.text, COLORS), 0, y + 4, width, fontSize, HEADING)
    elseif block.type == "item" then
        local x = block.indent * INDENT
        self:_Text(block.marker or "-", x + 2, y, INDENT + 4, size, MUTED)
        x = x + INDENT + 6
        return y + self:_Text(inline(block.text, COLORS), x, y, width - x, size, TEXT)
    elseif block.type == "quote" then
        local height = self:_Text(inline(block.text, COLORS), INDENT, y, width - INDENT, size, MUTED)
        self:_Line(2, y, 2, height, LINE)
        return y + height
    elseif block.type == "rule" then
        self:_Line(0, y + 2, width, 1, LINE)
        return y + 6
    elseif block.type == "table" then
        return self:_Table(block, y, size)
    end
    return y + self:_Text(inline(block.text, COLORS), 0, y, width, size, TEXT)
end

function MarkdownView:Clear()
    for _, pool in ipairs({ self.strings, self.lines }) do
        pool.used = 0
        for _, object in ipairs(pool) do
            object:Hide()
        end
    end
end

-- title and meta (lines below the title) are plain text and optional.
function MarkdownView:Render(body, title, meta)
    self:Clear()
    local size = FontSize()
    local y = 0
    if title then
        y = y + self:_Text((title:gsub("|", "||")), 0, y, self.width, size + 6, TEXT) + 4
    end
    if meta then
        y = y + self:_Text((meta:gsub("|", "||")), 0, y, self.width, size - 2, MUTED) + 4
    end
    if title or meta then
        self:_Line(0, y, self.width, 1, LINE)
        y = y + BLOCK_GAP
    end

    local previous
    for _, block in ipairs(addon.Markdown.Parse(body)) do
        if previous then
            y = y + (previous == "item" and block.type == "item" and 2 or BLOCK_GAP)
        end
        y = self:_Block(block, y, size)
        previous = block.type
    end
    self.content:SetHeight(math.max(self.height, y + BLOCK_GAP))
    self.scroll:SetVerticalScroll(0)
end

addon.MarkdownView = MarkdownView
addon.ui.MarkdownView = MarkdownView

return MarkdownView
