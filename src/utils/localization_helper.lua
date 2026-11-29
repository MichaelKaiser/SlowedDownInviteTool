-- SlowedDownInviteTool - Localization Helper Utilities
-- Phase 10: Advanced localization support with formatting and pluralization

local addonName, addon = ...

-- ============================================================================
-- Localization Helper Module
-- ============================================================================

local LocalizationHelper = {}

-- ============================================================================
-- Formatting Helpers
-- ============================================================================

-- Format number with thousands separator appropriate for locale
-- German: 1.000, English: 1,000
local function FormatNumber(num, useDecimals)
    if not num then
        return "0"
    end
    
    local locale = addon.L.activeLocale or GetLocale()
    local formatted
    
    if useDecimals and type(num) == "number" then
        formatted = string.format("%.2f", num)
    else
        formatted = tostring(math.floor(tonumber(num) or 0))
    end
    
    if locale == "deDE" then
        -- German: dot separator every 3 digits
        return formatted:gsub("(%d)(%d%d%d)$", "%1.%2")
                        :gsub("(%d)(%d%d%d)%.", "%1.%2."):reverse()
                        :gsub("(%d%d%d)%.", "%1.",1):reverse()
    else
        -- English: comma separator every 3 digits
        return formatted:gsub("(%d)(%d%d%d)$", "%1,%2")
                        :gsub("(%d)(%d%d%d),", "%1,%2,"):reverse()
                        :gsub("(%d%d%d),", "%1,",1):reverse()
    end
end

-- Format duration in seconds to readable format (e.g., "2h 30m")
local function FormatDuration(seconds)
    if not seconds or seconds < 0 then
        return "0s"
    end
    
    local locale = addon.L.activeLocale or GetLocale()
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    
    local parts = {}
    if h > 0 then
        if locale == "deDE" then
            table.insert(parts, h .. "h")
        else
            table.insert(parts, h .. "h")
        end
    end
    if m > 0 then
        if locale == "deDE" then
            table.insert(parts, m .. "m")
        else
            table.insert(parts, m .. "m")
        end
    end
    if s > 0 or #parts == 0 then
        if locale == "deDE" then
            table.insert(parts, s .. "s")
        else
            table.insert(parts, s .. "s")
        end
    end
    
    return table.concat(parts, " ")
end

-- Format percentage with locale-specific decimal separator
local function FormatPercent(value, decimals)
    decimals = decimals or 0
    value = tonumber(value) or 0
    
    local format = "%." .. decimals .. "f%%"
    return string.format(format, value)
end

-- ============================================================================
-- Pluralization Support
-- ============================================================================

-- Get correct plural form for German and English
-- Returns index: 1 for singular, 2 for plural
local function GetPluralForm(count)
    if tonumber(count) == 1 then
        return 1  -- singular
    else
        return 2  -- plural
    end
end

-- Format count with proper singular/plural noun
-- Example: FormatCountWithNoun(3, "MEMBER_SINGULAR", "MEMBER_PLURAL")
-- Returns: "3 members" or "3 Mitglieder"
local function FormatCountWithNoun(count, singularKey, pluralKey)
    if not count then count = 0 end
    count = tonumber(count)
    
    local form = GetPluralForm(count)
    local key = (form == 1) and singularKey or pluralKey
    local noun = addon.L[key] or key
    
    return FormatNumber(count) .. " " .. noun
end

-- Get plural form of noun directly (without count)
-- Note: German sometimes has 3 forms, but we support 2 for simplicity
local function GetPlural(singularKey, pluralKey, count)
    count = tonumber(count) or 2
    local form = GetPluralForm(count)
    local key = (form == 1) and singularKey or pluralKey
    return addon.L[key] or key
end

-- ============================================================================
-- String Formatting Helpers
-- ============================================================================

-- Safe sprintf-style formatting with L[] support
-- Example: FormatLocale("INVITE_SUCCESS", 5) -> "5 Mitglieder wurden eingeladen"
local function FormatLocale(key, ...)
    local template = addon.L[key] or key
    if template:find("%%") then
        return string.format(template, ...)
    end
    return template
end

-- Capitalize first letter of string
local function Capitalize(str)
    if not str or str == "" then return "" end
    return str:sub(1, 1):upper() .. str:sub(2)
end

-- Convert CamelCase to spaced text
-- Example: "charName" -> "Char Name"
local function UnCamelCase(str)
    if not str then return "" end
    return str:gsub("([a-z])([A-Z])", "%1 %2")
           :gsub("^%l", Capitalize)
end

-- Trim leading and trailing whitespace
local function Trim(str)
    if not str then return "" end
    return str:match("^%s*(.-)%s*$")
end

-- Truncate string to max length with ellipsis
local function Truncate(str, maxLen)
    if not str then return "" end
    if #str > maxLen then
        return str:sub(1, maxLen - 3) .. "..."
    end
    return str
end

-- ============================================================================
-- Module API
-- ============================================================================

LocalizationHelper.FormatNumber = FormatNumber
LocalizationHelper.FormatDuration = FormatDuration
LocalizationHelper.FormatPercent = FormatPercent
LocalizationHelper.GetPluralForm = GetPluralForm
LocalizationHelper.FormatCountWithNoun = FormatCountWithNoun
LocalizationHelper.GetPlural = GetPlural
LocalizationHelper.FormatLocale = FormatLocale
LocalizationHelper.Capitalize = Capitalize
LocalizationHelper.UnCamelCase = UnCamelCase
LocalizationHelper.Trim = Trim
LocalizationHelper.Truncate = Truncate

-- ============================================================================
-- Export Module
-- ============================================================================

addon.LocalizationHelper = LocalizationHelper

if addon.DEBUG then
    addon.log.debug("LocalizationHelper module loaded")
end

return LocalizationHelper
