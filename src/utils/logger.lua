-- SlowedDownInviteTool - Logger Utility
-- Advanced logging with filtering and formatting

local addonName, addon = ...

-- ============================================================================
-- Logger Configuration
-- ============================================================================

local LOG_LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4,
}

local LOG_LEVEL_NAMES = {
    [LOG_LEVELS.DEBUG] = "DEBUG",
    [LOG_LEVELS.INFO] = "INFO",
    [LOG_LEVELS.WARN] = "WARN",
    [LOG_LEVELS.ERROR] = "ERROR",
}

local LOG_COLORS = {
    [LOG_LEVELS.DEBUG] = "|cFF00CCFF",  -- Cyan
    [LOG_LEVELS.INFO] = "|cFF87CEEB",   -- Sky Blue
    [LOG_LEVELS.WARN] = "|cFFFFD700",   -- Gold
    [LOG_LEVELS.ERROR] = "|cFFFF0000",  -- Red
}

-- ============================================================================
-- Logger Class
-- ============================================================================

local Logger = {}
Logger.__index = Logger

function Logger:new(moduleName)
    local self = setmetatable({}, Logger)
    self.moduleName = moduleName or "SDIT"
    self.minLevel = LOG_LEVELS.INFO
    self.enableChat = true
    self.enableFile = false
    self.logHistory = {}
    self.maxHistory = 100
    return self
end

-- Set minimum log level
function Logger:SetLevel(level)
    self.minLevel = level
end

-- Enable/disable chat output
function Logger:EnableChat(enabled)
    self.enableChat = enabled
end

-- Enable/disable file logging (future feature)
function Logger:EnableFile(enabled)
    self.enableFile = enabled
end

-- Format log message
function Logger:FormatMessage(level, message, ...)
    local timestamp = date("%H:%M:%S")
    local levelName = LOG_LEVEL_NAMES[level] or "UNKNOWN"
    local color = LOG_COLORS[level] or "|cFFFFFFFF"
    
    local formatted = string.format(message, ...)
    
    local fullMessage = string.format(
        "%s|r [%s] |cFF808080%s|r %s: %s",
        color,
        timestamp,
        self.moduleName,
        levelName,
        formatted
    )
    
    return fullMessage
end

-- Log message
function Logger:Log(level, message, ...)
    if level < self.minLevel then
        return
    end
    
    local fullMessage = self:FormatMessage(level, message, ...)
    
    if self.enableChat then
        print(fullMessage)
    end
    
    -- Store in history
    table.insert(self.logHistory, {
        level = level,
        message = string.format(message, ...),
        timestamp = GetTime(),
    })
    
    -- Trim history if too large
    if #self.logHistory > self.maxHistory then
        table.remove(self.logHistory, 1)
    end
end

-- Convenience methods
function Logger:Debug(message, ...)
    self:Log(LOG_LEVELS.DEBUG, message, ...)
end

function Logger:Info(message, ...)
    self:Log(LOG_LEVELS.INFO, message, ...)
end

function Logger:Warn(message, ...)
    self:Log(LOG_LEVELS.WARN, message, ...)
end

function Logger:Error(message, ...)
    self:Log(LOG_LEVELS.ERROR, message, ...)
end

-- Get log history
function Logger:GetHistory(filterLevel)
    if not filterLevel then
        return self.logHistory
    end
    
    local filtered = {}
    for _, entry in ipairs(self.logHistory) do
        if entry.level >= filterLevel then
            table.insert(filtered, entry)
        end
    end
    return filtered
end

-- Clear log history
function Logger:ClearHistory()
    self.logHistory = {}
end

-- Print last N logs
function Logger:PrintRecent(count)
    count = count or 10
    local history = self:GetHistory()
    
    print(string.format("[%s] Last %d log entries:", self.moduleName, math.min(count, #history)))
    
    for i = math.max(1, #history - count + 1), #history do
        local entry = history[i]
        local levelColor = LOG_COLORS[entry.level] or "|cFFFFFFFF"
        print(string.format(
            "%s%s|r %s",
            levelColor,
            LOG_LEVEL_NAMES[entry.level],
            entry.message
        ))
    end
end

-- ============================================================================
-- Global Logger Instance
-- ============================================================================

local globalLogger = Logger:new("Slowed Down Tools")
globalLogger:SetLevel(LOG_LEVELS.DEBUG)

-- In game only errors are shown; everything else needs debug mode (/sdtools debug)
local function Write(level, msg, ...)
    if addon.DEBUG or level == LOG_LEVELS.ERROR then
        globalLogger:Log(level, msg, ...)
    end
end

addon.log = {
    info = function(msg, ...) Write(LOG_LEVELS.INFO, msg, ...) end,
    debug = function(msg, ...) Write(LOG_LEVELS.DEBUG, msg, ...) end,
    warn = function(msg, ...) Write(LOG_LEVELS.WARN, msg, ...) end,
    error = function(msg, ...) Write(LOG_LEVELS.ERROR, msg, ...) end,
}

-- ============================================================================
-- Export Logger
-- ============================================================================

addon.Logger = Logger
addon.logger = globalLogger
addon.core.Logger = Logger

addon.log.debug("Logger utility loaded")
