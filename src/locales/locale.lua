-- SlowedDownInviteTool - Localization Manager
-- Manages language strings based on player client locale
-- Phase 10: Extended with formatting and pluralization support

local GetLocale = GetLocale
local addonName, addon = ...

-- ============================================================================
-- Locale Lookup
-- ============================================================================

-- locale.lua is loaded before enUS.lua and deDE.lua (see TOC), so the string
-- tables are resolved lazily on every lookup instead of being captured here.
local L = {}
L.activeLocale = GetLocale()

local function GetStrings()
    if L.activeLocale == "deDE" then
        return addon.L_deDE
    end
    return addon.L_enUS
end

setmetatable(L, {
    __index = function(t, key)
        local strings = GetStrings()
        local value = strings and strings[key]
        
        if value == nil and addon.L_enUS then
            value = addon.L_enUS[key]
        end
        
        if value ~= nil then
            return value
        end
        
        if addon.DEBUG and addon.log then
            addon.log.warn("Missing localization key: %s", tostring(key))
        end
        return key
    end,
    __call = function(t, key)
        return t[key]
    end,
})

-- ============================================================================
-- Localization Helpers (Phase 10)
-- ============================================================================

-- Format number with locale-specific separators (German: 1.000,50 / English: 1,000.50)
local function FormatNumber(num, useDecimals)
    num = tonumber(num) or 0
    
    local thousandsSeparator, decimalSeparator = ",", "."
    if L.activeLocale == "deDE" then
        thousandsSeparator, decimalSeparator = ".", ","
    end
    
    local absolute = math.abs(num)
    local integerPart, fraction
    if useDecimals then
        integerPart, fraction = string.format("%.2f", absolute):match("^(%d+)%.(%d+)$")
    else
        integerPart = string.format("%d", math.floor(absolute))
    end
    
    local grouped = integerPart:reverse():gsub("(%d%d%d)", "%1" .. thousandsSeparator)
    grouped = grouped:reverse()
    if grouped:sub(1, 1) == thousandsSeparator then
        grouped = grouped:sub(2)
    end
    
    local result = grouped
    if fraction then
        result = result .. decimalSeparator .. fraction
    end
    
    local isZero = integerPart == "0" and (not fraction or tonumber(fraction) == 0)
    if num < 0 and not isZero then
        result = "-" .. result
    end
    
    return result
end

-- German and English share the same rules: 1 = singular, everything else = plural
local function Pluralize(singular, plural, count)
    if count == 1 then
        return singular
    end
    return plural
end

-- Format count with plural support (e.g., "3 members")
local function FormatCount(count, singularKey, pluralKey)
    local singular = L[singularKey] or singularKey
    local plural = L[pluralKey] or pluralKey
    local text = Pluralize(singular, plural, count)
    return string.format("%d %s", count, text)
end

-- Look up a key and apply string.format when the template contains format specifiers
local function LocalizeFormat(key, ...)
    local template = L[key] or key
    if template:find("%%") then
        return string.format(template, ...)
    end
    return template
end

-- Make string safe for use in Lua strings (escape quotes, etc)
local function EscapeString(str)
    return (str:gsub("\\", "\\\\"):gsub("\"", "\\\""))
end

-- ============================================================================
-- Make Localization Global
-- ============================================================================

_G[addonName .. "_L"] = L
addon.L = L

-- Export helper functions
L.FormatNumber = FormatNumber
L.Pluralize = Pluralize
L.FormatCount = FormatCount
L.LocalizeFormat = LocalizeFormat
L.EscapeString = EscapeString

-- ============================================================================
-- Debug Info
-- ============================================================================

if addon.DEBUG and addon.log then
    addon.log.debug("Locale loaded: %s", L.activeLocale)
end

return L
