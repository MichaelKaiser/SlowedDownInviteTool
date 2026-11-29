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

local function parseString(str, pos)
    pos = pos + 1  -- Skip opening quote
    local result = ""
    
    while pos <= #str do
        local char = str:sub(pos, pos)
        
        if char == '"' then
            return result, pos + 1
        elseif char == '\\' then
            pos = pos + 1
            if pos > #str then
                return nil, "Unterminated string escape"
            end
            
            local escapeChar = str:sub(pos, pos)
            if escapeChar == '"' then
                result = result .. '"'
            elseif escapeChar == '\\' then
                result = result .. '\\'
            elseif escapeChar == '/' then
                result = result .. '/'
            elseif escapeChar == 'b' then
                result = result .. '\b'
            elseif escapeChar == 'f' then
                result = result .. '\f'
            elseif escapeChar == 'n' then
                result = result .. '\n'
            elseif escapeChar == 'r' then
                result = result .. '\r'
            elseif escapeChar == 't' then
                result = result .. '\t'
            elseif escapeChar == 'u' then
                -- Unicode escape - simplified (store as-is)
                result = result .. escapeChar
            else
                result = result .. escapeChar
            end
        else
            result = result .. char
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
    pos = pos + 1  -- Skip opening bracket
    pos = skipWhitespace(str, pos)
    
    -- Empty array
    if str:sub(pos, pos) == ']' then
        return array, pos + 1
    end
    
    while true do
        local value, nextPos = parseValue(str, pos)
        
        if nextPos == nil then
            return nil, value  -- Error message in second return
        end
        
        table.insert(array, value)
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
        
        local key, nextPos = parseString(str, pos)
        
        if nextPos == nil then
            return nil, key  -- Error message
        end
        
        pos = nextPos
        pos = skipWhitespace(str, pos)
        
        -- Parse colon
        if str:sub(pos, pos) ~= ':' then
            return nil, "Expected ':' after object key"
        end
        
        pos = pos + 1
        
        -- Parse value
        local value, nextPos = parseValue(str, pos)
        
        if nextPos == nil then
            return nil, value  -- Error message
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

function JSON:Decode(jsonStr)
    if not jsonStr or type(jsonStr) ~= "string" then
        return nil, "Input must be a string"
    end
    
    if jsonStr == "" then
        return nil, "Empty JSON string"
    end
    
    local value, pos = parseValue(jsonStr, 1)
    
    if pos == nil then
        return nil, value  -- Error message
    end
    
    -- Ensure we consumed all input (except trailing whitespace)
    local endPos = skipWhitespace(jsonStr, pos)
    
    if endPos <= #jsonStr then
        return nil, "Unexpected characters after JSON value at position " .. endPos
    end
    
    return value
end

function JSON:Encode(value)
    if value == nil then
        return "null"
    elseif type(value) == "boolean" then
        return value and "true" or "false"
    elseif type(value) == "number" then
        return tostring(value)
    elseif type(value) == "string" then
        -- Escape special characters
        local escaped = value
            :gsub('\\', '\\\\')
            :gsub('"', '\\"')
            :gsub('\n', '\\n')
            :gsub('\r', '\\r')
            :gsub('\t', '\\t')
        return '"' .. escaped .. '"'
    elseif type(value) == "table" then
        -- Check if array or object
        local isArray = false
        local maxIndex = 0
        
        for key in pairs(value) do
            if type(key) == "number" and key > 0 and key == math.floor(key) then
                maxIndex = math.max(maxIndex, key)
                isArray = true
            else
                isArray = false
                break
            end
        end
        
        if isArray then
            -- Encode as array
            local parts = {}
            for i = 1, maxIndex do
                table.insert(parts, self:Encode(value[i]))
            end
            return '[' .. table.concat(parts, ',') .. ']'
        else
            -- Encode as object
            local parts = {}
            for key, val in pairs(value) do
                if type(key) == "string" then
                    table.insert(parts, self:Encode(key) .. ':' .. self:Encode(val))
                end
            end
            return '{' .. table.concat(parts, ',') .. '}'
        end
    else
        return "null"  -- Unknown type
    end
end

-- ============================================================================
-- Export to Addon Namespace
-- ============================================================================

addon.JSON = JSON
addon.core.JSON = JSON

addon.log.debug("JSON parser module loaded")

return JSON
