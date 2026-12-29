-- SlowedDownInviteTool - Addon Core
-- Main addon lifecycle and initialization

local addonName, addon = ...

-- ============================================================================
-- Addon State
-- ============================================================================

local addonState = {
    isLoaded = false,
    isPlayerLoggedIn = false,
    isInitialized = false,
}

-- ============================================================================
-- Initialization Sequence
-- ============================================================================

local function InitializeAddon()
    if addonState.isInitialized then
        return
    end
    
    addon.log.info("Initializing addon core...")
    
    -- Initialize configuration
    addon.config:Init()
    addon.data:Init()
    addon.windowState:Init()
    
    -- Setup core systems
    addon.log.debug("Setting up event listeners...")
    
    -- Listen for group changes
    addon.events:RegisterEvent("GROUP_CHANGED", function()
        addon.log.debug("Group composition changed")
    end)
    
    -- Listen for guild roster changes
    addon.events:RegisterEvent("GUILD_ROSTER_CHANGED", function()
        addon.log.debug("Guild roster updated")
    end)
    
    addonState.isInitialized = true
    addon.log.info("Addon core initialized successfully")
end

-- ============================================================================
-- Player Login Handler
-- ============================================================================

local function OnPlayerLogin()
    if addonState.isPlayerLoggedIn then
        return
    end
    
    addonState.isPlayerLoggedIn = true
    
    local classFileName
    if UnitClass then
        classFileName = select(2, UnitClass("player"))
    end
    addon.log.info("Player logged in - %s (%s)", addon.GuildMemberAPI.ColorName(
        addon.GuildMemberAPI.GetCharacterName("player"), classFileName), GetRealmName())
    addon.log.debug("Addon status: Loaded=%s, Initialized=%s", 
        tostring(addonState.isLoaded), 
        tostring(addonState.isInitialized))
    
    -- Ensure addon is fully initialized
    if addonState.isLoaded and not addonState.isInitialized then
        InitializeAddon()
    end
end

-- ============================================================================
-- Addon Loaded Handler
-- ============================================================================

local function OnAddonLoaded(_, loadedAddonName)
    if loadedAddonName ~= addonName then return end
    
    addon.log.info("Addon loaded: %s v%s", addonName, tostring(addon.VERSION))
    addonState.isLoaded = true
    
    -- If player is already logged in, initialize now
    if (IsLoggedIn or IsPlayerLoggedIn)() then
        InitializeAddon()
        OnPlayerLogin()
    end
end

-- ============================================================================
-- Setup Event Frame for Lifecycle Events
-- ============================================================================

local lifecycleFrame = CreateFrame("Frame")
lifecycleFrame:RegisterEvent("ADDON_LOADED")
lifecycleFrame:RegisterEvent("PLAYER_LOGIN")

lifecycleFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        OnAddonLoaded(self, ...)
    elseif event == "PLAYER_LOGIN" then
        OnPlayerLogin()
    end
end)

-- ============================================================================
-- Public API for Addon State
-- ============================================================================

addon.core.state = {
    IsLoaded = function() return addonState.isLoaded end,
    IsPlayerLoggedIn = function() return addonState.isPlayerLoggedIn end,
    IsInitialized = function() return addonState.isInitialized end,
}

-- ============================================================================
-- Debug Command to Check Status
-- ============================================================================

local function PrintAddonStatus()
    addon.log.info("=== %s Status ===", addonName)
    addon.log.info("Version: %s", tostring(addon.VERSION))
    addon.log.info("Loaded: %s", tostring(addonState.isLoaded))
    addon.log.info("Player Logged In: %s", tostring(addonState.isPlayerLoggedIn))
    addon.log.info("Initialized: %s", tostring(addonState.isInitialized))
    addon.log.info("Debug Mode: %s", tostring(addon.DEBUG))
end

addon.core.PrintStatus = PrintAddonStatus

addon.log.debug("Addon core module loaded")
