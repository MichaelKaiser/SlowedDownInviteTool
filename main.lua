-- SlowedDownInviteTool - Main Entry Point
-- Addon Initialization and Global Setup

local addonName, addon = ...
_G[addonName] = addon

-- ============================================================================
-- Version & Metadata
-- ============================================================================

-- The TOC is the single source of truth: release builds only rewrite its "## Version" line.
local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
addon.VERSION = getMetadata and getMetadata(addonName, "Version") or "0.1.0"
addon.AUTHOR = "SlowedDown Dev Team"
addon.DEBUG = false

-- ============================================================================
-- Namespace Setup
-- ============================================================================

-- Created in src/core/namespace.lua (loaded first); keep already registered modules.
addon.db = addon.db or {}           -- Database & Settings
addon.data = addon.data or {}       -- Event Data
addon.ui = addon.ui or {}           -- UI Components
addon.events = addon.events or {}   -- Event System
addon.utils = addon.utils or {}     -- Utility Functions
addon.core = addon.core or {}       -- Core Functions

-- ============================================================================
-- Logger System
-- ============================================================================

local function log(level, message, ...)
    if addon.DEBUG or level == "error" then
        local timestamp = date("%H:%M:%S")
        local levelText = string.format("[%s]", level:upper())
        local formatted = string.format(message, ...)
        print(string.format("|cFF87CEEB[%s]|r %s %s: %s", timestamp, addonName, levelText, formatted))
    end
end

addon.log = {
    info = function(msg, ...) log("info", msg, ...) end,
    debug = function(msg, ...) log("debug", msg, ...) end,
    warn = function(msg, ...) log("warn", msg, ...) end,
    error = function(msg, ...) log("error", msg, ...) end,
}

-- ============================================================================
-- Addon Lifecycle
-- ============================================================================

local function OnAddonLoaded(_, loadedAddonName)
    if loadedAddonName ~= addonName then return end
    
    addon.log.info("Loading %s v%s", addonName, addon.VERSION)
    
    -- Initialize configuration
    addon.log.debug("Initializing configuration...")
    if not SDIT_Config then
        SDIT_Config = {
            showMinimapButton = true,
            windowWidth = 400,
            windowHeight = 600,
            borderWidth = 1,
            backgroundColor = { r = 0.1, g = 0.1, b = 0.1, a = 0.9 },
            fontName = "Fonts\\FRIZQT__.TTF",
            fontSize = 12,
            windowX = 100,
            windowY = 100,
            minimized = false,
        }
    end
    
    if not SDIT_Data then
        SDIT_Data = {
            eventName = "",
            instance = "",
            members = {},
            selectedMembers = {},
        }
    end
    
    if not SDIT_WindowState then
        SDIT_WindowState = {
            expandedCategories = {},
            expandedRoles = {},
        }
    end
    
    addon.log.debug("Configuration initialized")
    addon.log.info("%s ready!", addonName)
end

local function OnPlayerLogin()
    addon.log.debug("Player logged in")
end

-- ============================================================================
-- Frame Setup for Events
-- ============================================================================

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        OnAddonLoaded(self, ...)
    elseif event == "PLAYER_LOGIN" then
        OnPlayerLogin()
    end
end)

-- ============================================================================
-- Slash Commands
-- ============================================================================

SLASH_SDIT1 = "/sdit"
SLASH_SDIT2 = "/sloweddowninvitetool"

local function ShowHelp()
    local help = {
        "|cFF87CEEB=== SlowedDownInviteTool ===|r",
        "",
        "|cFFFFD700Commands:|r",
        "  |cFFBFFFFF/sdit|r                - Open main window",
        "  |cFFBFFFFF/sdit config|r         - Open configuration",
        "  |cFFBFFFFF/sdit debug|r          - Toggle debug mode",
        "  |cFFBFFFFF/sdit help|r           - Show this message",
        "",
        "|cFFFFD700Version:|r " .. addon.VERSION,
        "",
    }
    for _, line in ipairs(help) do
        print(line)
    end
end

local function HandleSlashCommand(msg, editbox)
    msg = msg:trim():lower()
    
    if msg == "config" then
        addon.log.info("Configuration not yet implemented")
        
    elseif msg == "debug" then
        addon.DEBUG = not addon.DEBUG
        local status = addon.DEBUG and "|cFF00FF00ENABLED|r" or "|cFFFF0000DISABLED|r"
        print(string.format("[%s] Debug mode %s", addonName, status))
        
    elseif msg == "help" or msg == "" then
        ShowHelp()
        
    else
        addon.log.warn("Unknown command: %s", msg)
        ShowHelp()
    end
end

SlashCmdList["SDIT"] = HandleSlashCommand

-- ============================================================================
-- Debug Output
-- ============================================================================

addon.log.info("Main addon file loaded")

if addon.DEBUG then
    addon.log.debug("WoW Forever Interface: 16001")
    addon.log.debug("Addon Namespace: %s", addonName)
end
