-- SlowedDownInviteTool - Localization Manager
-- Manages language strings based on player client locale

local GetLocale = GetLocale
local addonName, addon = ...

-- ============================================================================
-- Load Localization Tables
-- ============================================================================

-- These will be populated by locale files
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
    -- Fallback: English
    L = addon.L_enUS or L_enUS
end

-- ============================================================================
-- Make Localization Global
-- ============================================================================

_G[addonName .. "_L"] = L
addon.L = L

-- ============================================================================
-- Debug Info
-- ============================================================================

if addon.DEBUG then
    addon.log.debug("Locale loaded: %s", activeLocale)
end

return L
