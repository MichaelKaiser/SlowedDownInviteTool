-- SlowedDownInviteTool - Markdown
-- The part of Markdown the client can show: headings, paragraphs, lists, quotes, rules, tables,
-- bold, italic and links. Images and code blocks are not supported.

local addonName, addon = ...

local Markdown = {}

local function Trim(text)
    return (text:match("^%s*(.-)%s*$"))
end

-- Cells of a table row; "\|" is a literal pipe
local function Cells(line)
    line = Trim(line:gsub("\\|", "\1"))
    line = line:gsub("^|", ""):gsub("|$", "")
    local cells = {}
    for cell in (line .. "|"):gmatch("([^|]*)|") do
        cells[#cells + 1] = Trim((cell:gsub("\1", "|")))
    end
    return cells
end

-- Alignment per column when the line separates a table header, otherwise nil
local function Separator(line)
    if not line or not line:find("-", 1, true) or not line:find("|", 1, true) then
        return nil
    end
    local aligns = {}
    for index, cell in ipairs(Cells(line)) do
        local left, right = cell:match("^(:?)%-+(:?)$")
        if not left then
            return nil
        end
        aligns[index] = (left == ":" and right == ":" and "CENTER") or (right == ":" and "RIGHT") or "LEFT"
    end
    return aligns
end

local function IsRule(line)
    local marks = line:gsub("%s", "")
    return #marks >= 3 and (marks:match("^%-+$") or marks:match("^%*+$") or marks:match("^_+$")) ~= nil
end

-- Returns a list of blocks: { type = "heading", level, text }, "paragraph" { text },
-- "item" { marker (nil for a bullet), indent, text }, "quote" { text }, "rule" and
-- "table" { header = cells, rows = { cells }, aligns }.
function Markdown.Parse(text)
    local lines = {}
    for line in (tostring(text or ""):gsub("\r\n?", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        lines[#lines + 1] = line
    end

    local blocks = {}
    -- The block that following lines continue
    local open
    local function Add(block)
        blocks[#blocks + 1] = block
        open = block
    end

    local index = 1
    while index <= #lines do
        local line = lines[index]
        local level, heading = line:match("^%s*(#+)%s+(.*)$")
        local indent, bulletText = line:match("^(%s*)[%-%*%+]%s+(.*)$")
        local numberIndent, number, numberText = line:match("^(%s*)(%d+)[%.%)]%s+(.*)$")
        local quote = line:match("^%s*>%s?(.*)$")
        local aligns = line:find("|", 1, true) and Separator(lines[index + 1])

        if Trim(line) == "" or line:match("^%s*```") then
            open = nil
        elseif level then
            Add({ type = "heading", level = math.min(#level, 3), text = Trim((heading:gsub("%s+#+%s*$", ""))) })
            open = nil
        elseif IsRule(line) then
            Add({ type = "rule" })
            open = nil
        elseif aligns then
            local block = { type = "table", header = Cells(line), aligns = aligns, rows = {} }
            index = index + 2
            while lines[index] and lines[index]:find("|", 1, true) do
                block.rows[#block.rows + 1] = Cells(lines[index])
                index = index + 1
            end
            index = index - 1
            Add(block)
            open = nil
        elseif indent then
            Add({ type = "item", indent = math.min(math.floor(#indent / 2), 3), text = bulletText })
        elseif numberIndent then
            Add({
                type = "item", marker = number .. ".", indent = math.min(math.floor(#numberIndent / 2), 3),
                text = numberText,
            })
        elseif quote then
            if open and open.type == "quote" then
                open.text = open.text .. "\n" .. quote
            else
                Add({ type = "quote", text = quote })
            end
        elseif open and open.type == "item" then
            open.text = open.text .. " " .. Trim(line)
        elseif open and open.type == "paragraph" then
            -- Line breaks are kept, as players expect it from chat like editors
            open.text = open.text .. "\n" .. Trim(line)
        else
            Add({ type = "paragraph", text = Trim(line) })
        end
        index = index + 1
    end
    return blocks
end

-- Calls convert for bold and italic parts; underscores only count at word borders.
local function Emphasis(text, bold, italic)
    text = text:gsub("%*%*%*(.-)%*%*%*", bold)
    text = text:gsub("%*%*(.-)%*%*", bold)
    text = text:gsub("%f[%w_]__(%S.-)__%f[^%w_]", bold)
    text = text:gsub("%*([^%*\n]+)%*", italic)
    text = text:gsub("%f[%w_]_([^_\n]+)_%f[^%w_]", italic)
    return text
end

local function Links(text, linked)
    text = text:gsub("!%[([^%]]*)%]%([^%)]*%)", "%1")
    text = text:gsub("%[([^%]]+)%]%(([^%)]*)%)", linked)
    return (text:gsub("`([^`\n]*)`", "%1"))
end

local ESCAPABLE = "([\\`%*_%[%]#|])"

local function Protect(text)
    return (text:gsub("\\" .. ESCAPABLE, function(char)
        return "\2" .. char:byte() .. "\3"
    end))
end

local function Restore(text)
    return (text:gsub("\2(%d+)\3", function(code)
        return string.char(tonumber(code))
    end))
end

-- Text of a block as shown by a font string; colors = { bold = "ffrrggbb", italic = "ffrrggbb" }
function Markdown.Inline(text, colors)
    local function Color(color)
        return function(part)
            return "|c" .. color .. part .. "|r"
        end
    end
    -- A pipe would start a color or link code of the client, so escaped ones are doubled as well
    text = Protect(text):gsub("|", "||"):gsub("\002124\003", "\002124\003\002124\003")
    text = Links(text, function(label, url)
        return url == "" and label or (label .. " (" .. url .. ")")
    end)
    return Restore(Emphasis(text, Color(colors.bold), Color(colors.italic)))
end

local function Strip(text)
    local function Same(part)
        return part
    end
    text = Links(Protect(text), Same)
    return Restore(Emphasis(text, Same, Same))
end

-- The words of the text without formatting; tables and rules are left out.
function Markdown.Words(text)
    local words = {}
    for _, block in ipairs(Markdown.Parse(text)) do
        if block.text then
            for word in Strip(block.text):gmatch("%S+") do
                words[#words + 1] = word
            end
        end
    end
    return words
end

-- At most the first `limit` words, as one line safe for font strings
function Markdown.Teaser(text, limit)
    local words = Markdown.Words(text)
    for index = #words, limit + 1, -1 do
        words[index] = nil
    end
    return (table.concat(words, " "):gsub("|", "||"))
end

addon.Markdown = Markdown
addon.utils.Markdown = Markdown

return Markdown
