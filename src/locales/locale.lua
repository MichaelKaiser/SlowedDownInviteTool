-- SlowedDownInviteTool - Localization Manager
-- Manages language strings based on player client locale
-- Phase 10: Extended with formatting and pluralization support

local GetLocale = GetLocale
local addonName, addon = ...

-- ============================================================================
-- Load Localization Tables
-- ============================================================================

local L_deDE = {}
local L_enUS = {}

-- ============================================================================
-- Auto-detect and Set Active Locale
-- ============================================================================

local activeLocale = GetLocale()
local L = {}

if activeLocale == "deDE" then
    L = addon.L_deDE or L_deDE
elseif activeLocale == "enUS" or activeLocale == "enGB" then
    L = addon.L_enUS or L_enUS
else
    L = addon.L_enUS or L_enUS
end

-- ============================================================================
-- Localization Helpers (Phase 10)
-- ============================================================================

-- Format number with locale-specific thousands separator
local function FormatNumber(num)
    if activeLocale == "deDE" then
        -- German: use dot as thousands separator
        local str = tostring(math.floor(num))
        return str:gsub("(%d)(%d%d%d)$", "%1.%2"):gsub("(%d)(%d%d%d)%.", "%1.%2."):reverse():gsub("(%d%d%d)%.", "%1.")
    else
        -- English: use comma as thousands separator
        local str = tostring(math.floor(num))
        return str:gsub("(%d)(%d%d%d)$", "%1,%2"):gsub("(%d)(%d%d%d),", "%1,%2,"):reverse():gsub("(%d%d%d),", "%1,")
    end
end

-- Pluralize based on count (German has complex pluralization)
local function Pluralize(singular, plural, count)
    if activeLocale == "deDE" then
        -- German: 1 = singular, everything else = plural
        if count == 1 then
            return singular
        else
            return plural
        end
    else
        -- English: same rules as German
        if count == 1 then
            return singular
        else
            return plural
        end
    end
end

-- Format count with plural support (e.g., "3 members")
local function FormatCount(count, singularKey, pluralKey)
    local singular = L[singularKey] or singularKey
    local plural = L[pluralKey] or pluralKey
    local text = Pluralize(singular, plural, count)
    return string.format("%d %s", count, text)
end

-- Simple string interpolation: L["KEY_WITH_%s"] -> format("KEY_WITH_VALUE", value)
local function LocalizeFormat(key, ...)
    local template = L[key] or key
    if template:find("%%") then
        return string.format(template, ...)
    end
    return template
end

-- Make string safe for use in Lua strings (escape quotes, etc)
local function EscapeString(str)
    return str:gsub("\\", "\\\\"):gsub("\"", "\\\"")
end

-- Add metatable to L for missing key warnings
setmetatable(L, {
    __index = function(t, key)
        if addon.DEBUG then
            addon.log.warn("Missing localization key: %s", key)
        end
        return key
    end
})

-- ============================================================================
-- Make Localization Global
-- ============================================================================

_G[addonName .. "_L"] = L
addon.L = L

-- Export helper functions
addon.L.FormatNumber = FormatNumber
addon.L.Pluralize = Pluralize
addon.L.FormatCount = FormatCount
addon.L.LocalizeFormat = LocalizeFormat
addon.L.EscapeString = EscapeString
addon.L.activeLocale = activeLocale

-- ============================================================================
-- Debug Info
-- ============================================================================

if addon.DEBUG then
    addon.log.debug("Locale loaded: %s", activeLocale)
end

return L
