-- SlowedDownInviteTool - Configuration Framework
-- Manages addon settings and saved variables

local addonName, addon = ...

-- ============================================================================
-- Configuration Manager
-- ============================================================================

-- Thin facade over SettingsManager, which owns the defaults and the SDIT_Config layout.
local ConfigManager = {}

-- Initialize configuration
function ConfigManager:Init()
    addon.SettingsManager:InitializeConfig()
    addon.SettingsManager:ValidateConfig()
    
    addon.log.debug("Configuration initialized")
end

-- Get a top-level config value (e.g. "window" or "appearance")
function ConfigManager:Get(key)
    return addon.SettingsManager:GetConfig()[key]
end

-- Set a top-level config value
function ConfigManager:Set(key, value)
    addon.SettingsManager:GetConfig()[key] = value
    addon.log.debug("Config changed: %s = %s", key, tostring(value))
end

-- Get all config
function ConfigManager:GetAll()
    return addon.SettingsManager:GetConfig()
end

-- Reset to defaults
function ConfigManager:Reset()
    addon.SettingsManager:ResetToDefaults()
end

-- ============================================================================
-- Data Manager
-- ============================================================================

local DataManager = {}

local function EnsureData()
    if not SDIT_Data then
        SDIT_Data = {}
    end
    
    SDIT_Data.eventName = SDIT_Data.eventName or ""
    SDIT_Data.instance = SDIT_Data.instance or ""
    SDIT_Data.members = SDIT_Data.members or {}
    SDIT_Data.selectedMembers = SDIT_Data.selectedMembers or {}
    
    return SDIT_Data
end

-- Initialize data storage
function DataManager:Init()
    EnsureData()
    
    addon.log.debug("Data storage initialized")
end

-- Load event data
function DataManager:LoadEventData(eventName, instance, members)
    local data = EnsureData()
    data.eventName = eventName or ""
    data.instance = instance or ""
    data.members = members or {}
    data.selectedMembers = {}
    
    addon.log.info("Event data loaded: %s (%d members)", tostring(eventName), #data.members)
end

-- Get event data
function DataManager:GetEventData()
    local data = EnsureData()
    return {
        eventName = data.eventName,
        instance = data.instance,
        members = data.members,
    }
end

-- Get member
function DataManager:GetMember(index)
    return EnsureData().members[index]
end

-- Get all members
function DataManager:GetAllMembers()
    return EnsureData().members
end

-- Update member
function DataManager:UpdateMember(index, memberData)
    local member = EnsureData().members[index]
    if member then
        for key, value in pairs(memberData) do
            member[key] = value
        end
        addon.log.debug("Member updated at index %d", index)
    end
end

-- Clear event data
function DataManager:ClearEventData()
    local data = EnsureData()
    data.eventName = ""
    data.instance = ""
    data.members = {}
    data.selectedMembers = {}
    addon.log.info("Event data cleared")
end

-- ============================================================================
-- Window State Manager
-- ============================================================================

local WindowStateManager = {}

local function EnsureState()
    if not SDIT_WindowState then
        SDIT_WindowState = {}
    end
    
    SDIT_WindowState.expandedCategories = SDIT_WindowState.expandedCategories or {}
    SDIT_WindowState.expandedRoles = SDIT_WindowState.expandedRoles or {}
    
    return SDIT_WindowState
end

-- Initialize window state
function WindowStateManager:Init()
    EnsureState()
    
    addon.log.debug("Window state initialized")
end

-- Toggle category expansion
function WindowStateManager:ToggleCategory(categoryName)
    local categories = EnsureState().expandedCategories
    categories[categoryName] = not categories[categoryName]
    
    return categories[categoryName]
end

-- Check if category is expanded
function WindowStateManager:IsCategoryExpanded(categoryName)
    return EnsureState().expandedCategories[categoryName] or false
end

-- Toggle role expansion
function WindowStateManager:ToggleRole(roleName)
    local roles = EnsureState().expandedRoles
    roles[roleName] = not roles[roleName]
    
    return roles[roleName]
end

-- Check if role is expanded
function WindowStateManager:IsRoleExpanded(roleName)
    return EnsureState().expandedRoles[roleName] or false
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
