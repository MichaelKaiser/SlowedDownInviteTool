-- SlowedDownInviteTool - JSON Parser Utility
-- Pure Lua JSON parser optimized for WoW Forever

local addonName, addon = ...

-- ============================================================================
-- JSON Parser Implementation
-- ============================================================================

local JSON = {}

-- ============================================================================
-- Whitespace and character utilities
-- ============================================================================

local function isWhitespace(char)
    return char == ' ' or char == '\t' or char == '\n' or char == '\r'
end

local function isDigit(char)
    return char >= '0' and char <= '9'
end

-- ============================================================================
-- Lexer / Tokenizer
-- ============================================================================

local function skipWhitespace(str, pos)
    while pos <= #str and isWhitespace(str:sub(pos, pos)) do
        pos = pos + 1
    end
    return pos
end

-- Every parse function returns (value, nextPos) on success and (nil, errorMessage) on failure.
local parseArray, parseObject

local simpleEscapes = {
    ['"'] = '"',
    ['\\'] = '\\',
    ['/'] = '/',
    b = '\b',
    f = '\f',
    n = '\n',
    r = '\r',
    t = '\t',
}

local function codepointToUtf8(cp)
    if cp < 0x80 then
        return string.char(cp)
    elseif cp < 0x800 then
        return string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40)
    elseif cp < 0x10000 then
        return string.char(0xE0 + math.floor(cp / 0x1000),
            0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
    end
    return string.char(0xF0 + math.floor(cp / 0x40000),
        0x80 + math.floor(cp / 0x1000) % 0x40,
        0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
end

local function parseString(str, pos)
    pos = pos + 1  -- Skip opening quote
    local parts = {}
    
    while pos <= #str do
        local char = str:sub(pos, pos)
        
        if char == '"' then
            return table.concat(parts), pos + 1
        elseif char == '\\' then
            pos = pos + 1
            if pos > #str then
                return nil, "Unterminated string escape"
            end
            
            local escapeChar = str:sub(pos, pos)
            if simpleEscapes[escapeChar] then
                parts[#parts + 1] = simpleEscapes[escapeChar]
            elseif escapeChar == 'u' then
                local hex = str:match("^%x%x%x%x", pos + 1)
                if not hex then
                    return nil, "Invalid unicode escape at position " .. pos
                end
                local codepoint = tonumber(hex, 16)
                pos = pos + 4
                
                -- Combine UTF-16 surrogate pairs
                if codepoint >= 0xD800 and codepoint <= 0xDBFF then
                    local low = str:match("^\\u(%x%x%x%x)", pos + 1)
                    local lowValue = low and tonumber(low, 16)
                    if lowValue and lowValue >= 0xDC00 and lowValue <= 0xDFFF then
                        codepoint = 0x10000 + (codepoint - 0xD800) * 0x400 + (lowValue - 0xDC00)
                        pos = pos + 6
                    end
                end
                
                parts[#parts + 1] = codepointToUtf8(codepoint)
            else
                return nil, "Invalid escape sequence '\\" .. escapeChar .. "' at position " .. pos
            end
        else
            parts[#parts + 1] = char
        end
        
        pos = pos + 1
    end
    
    return nil, "Unterminated string"
end

local function parseNumber(str, pos)
    local start = pos
    
    -- Handle negative sign
    if str:sub(pos, pos) == '-' then
        pos = pos + 1
    end
    
    -- Parse integer part
    if str:sub(pos, pos) == '0' then
        pos = pos + 1
    else
        while pos <= #str and isDigit(str:sub(pos, pos)) do
            pos = pos + 1
        end
    end
    
    -- Parse decimal part
    if str:sub(pos, pos) == '.' then
        pos = pos + 1
        if not isDigit(str:sub(pos, pos)) then
            return nil, "Invalid number at position " .. start
        end
        while pos <= #str and isDigit(str:sub(pos, pos)) do
            pos = pos + 1
        end
    end
    
    -- Parse exponent part
    if str:sub(pos, pos) == 'e' or str:sub(pos, pos) == 'E' then
        pos = pos + 1
        if str:sub(pos, pos) == '+' or str:sub(pos, pos) == '-' then
            pos = pos + 1
        end
        while pos <= #str and isDigit(str:sub(pos, pos)) do
            pos = pos + 1
        end
    end
    
    local numStr = str:sub(start, pos - 1)
    local num = tonumber(numStr)
    
    if not num then
        return nil, "Invalid number: " .. numStr
    end
    
    return num, pos
end

-- ============================================================================
-- Main Parser (Recursive Descent)
-- ============================================================================

local function parseValue(str, pos)
    pos = skipWhitespace(str, pos)
    
    if pos > #str then
        return nil, "Unexpected end of JSON"
    end
    
    local char = str:sub(pos, pos)
    
    -- Parse string
    if char == '"' then
        return parseString(str, pos)
    end
    
    -- Parse number
    if char == '-' or isDigit(char) then
        return parseNumber(str, pos)
    end
    
    -- Parse true
    if str:sub(pos, pos + 3) == 'true' then
        return true, pos + 4
    end
    
    -- Parse false
    if str:sub(pos, pos + 4) == 'false' then
        return false, pos + 5
    end
    
    -- Parse null
    if str:sub(pos, pos + 3) == 'null' then
        return nil, pos + 4
    end
    
    -- Parse array
    if char == '[' then
        return parseArray(str, pos)
    end
    
    -- Parse object
    if char == '{' then
        return parseObject(str, pos)
    end
    
    return nil, "Unexpected character: " .. char
end

function parseArray(str, pos)
    local array = {}
    local count = 0
    pos = pos + 1  -- Skip opening bracket
    pos = skipWhitespace(str, pos)
    
    -- Empty array
    if str:sub(pos, pos) == ']' then
        return array, pos + 1
    end
    
    while true do
        local value, nextPos = parseValue(str, pos)
        
        if type(nextPos) ~= "number" then
            return nil, nextPos
        end
        
        -- null leaves a hole so later items keep their index
        count = count + 1
        array[count] = value
        pos = nextPos
        pos = skipWhitespace(str, pos)
        
        if str:sub(pos, pos) == ']' then
            return array, pos + 1
        elseif str:sub(pos, pos) == ',' then
            pos = pos + 1
        else
            return nil, "Expected ',' or ']' in array"
        end
    end
end

function parseObject(str, pos)
    local object = {}
    pos = pos + 1  -- Skip opening brace
    pos = skipWhitespace(str, pos)
    
    -- Empty object
    if str:sub(pos, pos) == '}' then
        return object, pos + 1
    end
    
    while true do
        pos = skipWhitespace(str, pos)
        
        -- Parse key (must be string)
        if str:sub(pos, pos) ~= '"' then
            return nil, "Expected string key in object"
        end
        
        local key, keyEnd = parseString(str, pos)
        
        if type(keyEnd) ~= "number" then
            return nil, keyEnd
        end
        
        pos = keyEnd
        pos = skipWhitespace(str, pos)
        
        -- Parse colon
        if str:sub(pos, pos) ~= ':' then
            return nil, "Expected ':' after object key"
        end
        
        pos = pos + 1
        
        -- Parse value
        local value, nextPos = parseValue(str, pos)
        
        if type(nextPos) ~= "number" then
            return nil, nextPos
        end
        
        object[key] = value
        pos = nextPos
        pos = skipWhitespace(str, pos)
        
        if str:sub(pos, pos) == '}' then
            return object, pos + 1
        elseif str:sub(pos, pos) == ',' then
            pos = pos + 1
        else
            return nil, "Expected ',' or '}' in object"
        end
    end
end

-- ============================================================================
-- Public JSON Functions
-- ============================================================================

-- Decode returns the value, or nil plus an error message. A top-level "null" also yields nil (no error).
local function decode(jsonStr)
    if not jsonStr or type(jsonStr) ~= "string" then
        return nil, "Input must be a string"
    end
    
    if jsonStr == "" then
        return nil, "Empty JSON string"
    end
    
    local value, pos = parseValue(jsonStr, 1)
    
    if type(pos) ~= "number" then
        return nil, pos
    end
    
    -- Ensure we consumed all input (except trailing whitespace)
    local endPos = skipWhitespace(jsonStr, pos)
    
    if endPos <= #jsonStr then
        return nil, "Unexpected characters after JSON value at position " .. endPos
    end
    
    return value
end

local function encodeString(value)
    local escaped = value
        :gsub('\\', '\\\\')
        :gsub('"', '\\"')
        :gsub('\n', '\\n')
        :gsub('\r', '\\r')
        :gsub('\t', '\\t')
        :gsub('\b', '\\b')
        :gsub('\f', '\\f')
        :gsub('[%z\1-\31]', function(c) return string.format('\\u%04x', c:byte()) end)
    return '"' .. escaped .. '"'
end

local encodeValue

local function encodeTable(value)
    local isArray = true
    local maxIndex = 0
    local keys = {}
    
    for key in pairs(value) do
        if type(key) == "number" and key > 0 and key == math.floor(key) then
            maxIndex = math.max(maxIndex, key)
        else
            isArray = false
            if type(key) == "string" then
                keys[#keys + 1] = key
            end
        end
    end
    
    local parts = {}
    
    -- An empty table is encoded as an empty array
    if isArray then
        for i = 1, maxIndex do
            parts[i] = encodeValue(value[i])
        end
        return '[' .. table.concat(parts, ',') .. ']'
    end
    
    table.sort(keys)
    for _, key in ipairs(keys) do
        parts[#parts + 1] = encodeString(key) .. ':' .. encodeValue(value[key])
    end
    return '{' .. table.concat(parts, ',') .. '}'
end

function encodeValue(value)
    local valueType = type(value)
    
    if valueType == "boolean" then
        return value and "true" or "false"
    elseif valueType == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "null"
        end
        return tostring(value)
    elseif valueType == "string" then
        return encodeString(value)
    elseif valueType == "table" then
        return encodeTable(value)
    end
    
    return "null"  -- nil and unsupported types
end

-- Both JSON.Decode(str) and JSON:Decode(str) are supported.
local function supportBothCallStyles(fn)
    return function(first, ...)
        if first == JSON then
            return fn(...)
        end
        return fn(first, ...)
    end
end

JSON.Decode = supportBothCallStyles(decode)
JSON.Encode = supportBothCallStyles(encodeValue)

-- ============================================================================
-- Export to Addon Namespace
-- ============================================================================

addon.JSON = JSON
addon.core.JSON = JSON

addon.log.debug("JSON parser module loaded")

return JSON
