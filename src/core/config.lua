-- SlowedDownInviteTool - Configuration Framework
-- Manages addon settings and saved variables

local addonName, addon = ...
local L = addon.L

-- ============================================================================
-- Configuration Defaults
-- ============================================================================

local DEFAULT_CONFIG = {
    -- UI Settings
    showMinimapButton = true,
    windowWidth = 400,
    windowHeight = 600,
    borderWidth = 1,
    backgroundColor = { r = 0.1, g = 0.1, b = 0.1, a = 0.9 },
    fontName = "Fonts\\FRIZQT__.TTF",
    fontSize = 12,
    
    -- Window State
    windowX = 100,
    windowY = 100,
    minimized = false,
    
    -- Feature Flags
    enableDebug = false,
}

-- ============================================================================
-- Configuration Manager
-- ============================================================================

local ConfigManager = {}

-- Initialize configuration
function ConfigManager:Init()
    if not SDIT_Config then
        SDIT_Config = {}
    end
    
    -- Merge defaults with saved config
    for key, value in pairs(DEFAULT_CONFIG) do
        if SDIT_Config[key] == nil then
            if type(value) == "table" then
                SDIT_Config[key] = CopyTable(value)
            else
                SDIT_Config[key] = value
            end
        end
    end
    
    addon.log.debug("Configuration initialized")
end

-- Get a config value
function ConfigManager:Get(key)
    if SDIT_Config and SDIT_Config[key] ~= nil then
        return SDIT_Config[key]
    end
    return DEFAULT_CONFIG[key]
end

-- Set a config value
function ConfigManager:Set(key, value)
    if not SDIT_Config then
        SDIT_Config = {}
    end
    SDIT_Config[key] = value
    addon.log.debug("Config changed: %s = %s", key, tostring(value))
end

-- Get all config
function ConfigManager:GetAll()
    return SDIT_Config or {}
end

-- Reset to defaults
function ConfigManager:Reset()
    SDIT_Config = CopyTable(DEFAULT_CONFIG)
    addon.log.info("Configuration reset to defaults")
end

-- ============================================================================
-- Data Manager
-- ============================================================================

local DataManager = {}

-- Initialize data storage
function DataManager:Init()
    if not SDIT_Data then
        SDIT_Data = {
            eventName = "",
            instance = "",
            members = {},
            selectedMembers = {},
        }
    end
    
    addon.log.debug("Data storage initialized")
end

-- Load event data
function DataManager:LoadEventData(eventName, instance, members)
    SDIT_Data.eventName = eventName or ""
    SDIT_Data.instance = instance or ""
    SDIT_Data.members = members or {}
    SDIT_Data.selectedMembers = {}
    
    addon.log.info("Event data loaded: %s (%d members)", eventName, #members)
end

-- Get event data
function DataManager:GetEventData()
    return {
        eventName = SDIT_Data.eventName,
        instance = SDIT_Data.instance,
        members = SDIT_Data.members or {},
    }
end

-- Get member
function DataManager:GetMember(index)
    return SDIT_Data.members[index]
end

-- Get all members
function DataManager:GetAllMembers()
    return SDIT_Data.members or {}
end

-- Update member
function DataManager:UpdateMember(index, memberData)
    if SDIT_Data.members[index] then
        for key, value in pairs(memberData) do
            SDIT_Data.members[index][key] = value
        end
        addon.log.debug("Member updated at index %d", index)
    end
end

-- Clear event data
function DataManager:ClearEventData()
    SDIT_Data.eventName = ""
    SDIT_Data.instance = ""
    SDIT_Data.members = {}
    SDIT_Data.selectedMembers = {}
    addon.log.info("Event data cleared")
end

-- ============================================================================
-- Window State Manager
-- ============================================================================

local WindowStateManager = {}

-- Initialize window state
function WindowStateManager:Init()
    if not SDIT_WindowState then
        SDIT_WindowState = {
            expandedCategories = {},
            expandedRoles = {},
        }
    end
    
    addon.log.debug("Window state initialized")
end

-- Toggle category expansion
function WindowStateManager:ToggleCategory(categoryName)
    if not SDIT_WindowState.expandedCategories then
        SDIT_WindowState.expandedCategories = {}
    end
    
    SDIT_WindowState.expandedCategories[categoryName] = 
        not SDIT_WindowState.expandedCategories[categoryName]
    
    return SDIT_WindowState.expandedCategories[categoryName]
end

-- Check if category is expanded
function WindowStateManager:IsCategoryExpanded(categoryName)
    if not SDIT_WindowState.expandedCategories then
        return false
    end
    return SDIT_WindowState.expandedCategories[categoryName] or false
end

-- Toggle role expansion
function WindowStateManager:ToggleRole(roleName)
    if not SDIT_WindowState.expandedRoles then
        SDIT_WindowState.expandedRoles = {}
    end
    
    SDIT_WindowState.expandedRoles[roleName] = 
        not SDIT_WindowState.expandedRoles[roleName]
    
    return SDIT_WindowState.expandedRoles[roleName]
end

-- Check if role is expanded
function WindowStateManager:IsRoleExpanded(roleName)
    if not SDIT_WindowState.expandedRoles then
        return false
    end
    return SDIT_WindowState.expandedRoles[roleName] or false
end

-- ============================================================================
-- Export Managers to Addon Namespace
-- ============================================================================

addon.config = ConfigManager
addon.data = DataManager
addon.windowState = WindowStateManager

-- ============================================================================
-- Public API
-- ============================================================================

addon.core.config = ConfigManager
addon.core.data = DataManager
addon.core.windowState = WindowStateManager

addon.log.debug("Configuration framework loaded")
