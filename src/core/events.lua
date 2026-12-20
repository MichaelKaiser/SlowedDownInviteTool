-- SlowedDownInviteTool - Event Management System
-- Handles internal addon events and WoW API events

local addonName, addon = ...

-- ============================================================================
-- Event Registry
-- ============================================================================

local eventRegistry = {}

-- ============================================================================
-- Event Manager
-- ============================================================================

local EventManager = {}

-- Register a custom addon event listener
function EventManager:RegisterEvent(eventName, callback)
    if not eventRegistry[eventName] then
        eventRegistry[eventName] = {}
    end
    
    table.insert(eventRegistry[eventName], callback)
    addon.log.debug("Event registered: %s", eventName)
end

-- Unregister an event listener
function EventManager:UnregisterEvent(eventName, callback)
    if not eventRegistry[eventName] then
        return
    end
    
    for i, cb in ipairs(eventRegistry[eventName]) do
        if cb == callback then
            table.remove(eventRegistry[eventName], i)
            addon.log.debug("Event unregistered: %s", eventName)
            break
        end
    end
end

-- Fire a custom addon event
function EventManager:FireEvent(eventName, ...)
    if not eventRegistry[eventName] then
        return
    end
    
    addon.log.debug("Event fired: %s", eventName)
    
    for _, callback in ipairs(eventRegistry[eventName]) do
        local success, errorMsg = pcall(callback, eventName, ...)
        if not success then
            addon.log.error("Error in event handler for %s: %s", eventName, tostring(errorMsg))
        end
    end
end

-- ============================================================================
-- WoW Event Handler
-- ============================================================================

local function CreateWoWEventFrame()
    local frame = CreateFrame("Frame")
    
    -- Not every client version knows every event (e.g. GROUP_ROSTER_UPDATE vs.
    -- legacy PARTY_MEMBERS_CHANGED), so registration must not raise errors.
    local function SafeRegister(eventName)
        local ok = pcall(frame.RegisterEvent, frame, eventName)
        if not ok then
            addon.log.debug("WoW event not available on this client: %s", eventName)
        end
    end
    
    SafeRegister("ADDON_LOADED")
    SafeRegister("PLAYER_LOGIN")
    SafeRegister("GROUP_ROSTER_UPDATE")
    SafeRegister("RAID_ROSTER_UPDATE")
    SafeRegister("GUILD_ROSTER_UPDATE")
    SafeRegister("PLAYER_ENTERING_WORLD")
    SafeRegister("ZONE_CHANGED")
    SafeRegister("ZONE_CHANGED_INDOORS")
    SafeRegister("ZONE_CHANGED_NEW_AREA")
    
    frame:SetScript("OnEvent", function(self, event, ...)
        addon.log.debug("WoW Event: %s", event)
        
        if event == "GROUP_ROSTER_UPDATE" or event == "RAID_ROSTER_UPDATE" then
            EventManager:FireEvent("GROUP_CHANGED", ...)
        elseif event == "GUILD_ROSTER_UPDATE" then
            EventManager:FireEvent("GUILD_ROSTER_CHANGED", ...)
        elseif event == "PLAYER_ENTERING_WORLD"
            or event == "ZONE_CHANGED"
            or event == "ZONE_CHANGED_INDOORS"
            or event == "ZONE_CHANGED_NEW_AREA" then
            EventManager:FireEvent("PLAYER_ZONE_CHANGED", ...)
        end
    end)
    
    return frame
end

-- ============================================================================
-- Custom Events Definition
-- ============================================================================

local CUSTOM_EVENTS = {
    -- Data Events
    "EVENT_DATA_IMPORTED",      -- When JSON data is imported
    "EVENT_DATA_CLEARED",       -- When event data is cleared
    "EVENT_MEMBER_CHANGED",     -- When a member's data changes
    "CHARACTER_DB_CHANGED",     -- When the character assignment database changes
    
    -- UI Events
    "UI_WINDOW_OPENED",         -- When main window opens
    "UI_WINDOW_CLOSED",         -- When main window closes
    "UI_WINDOW_MINIMIZED",      -- When window is minimized
    "UI_WINDOW_RESTORED",       -- When window is restored
    
    -- Group Events
    "GROUP_CHANGED",            -- When party/raid composition changes
    "GUILD_ROSTER_CHANGED",     -- When guild roster updates
    "PLAYER_ZONE_CHANGED",      -- When player changes zone
    
    -- Action Events
    "ACTION_INVITE_STARTED",    -- When bulk invite starts
    "ACTION_INVITE_COMPLETED",  -- When bulk invite finishes
    "ACTION_INVITE_FAILED",     -- When invite fails
}

-- ============================================================================
-- Throttle/Debounce Utilities
-- ============================================================================

local throttleCache = {}

local function Throttle(key, func, delay)
    if not throttleCache[key] then
        throttleCache[key] = {
            lastCall = 0,
            timer = nil,
        }
    end
    
    local cache = throttleCache[key]
    local now = GetTime()
    
    if now - cache.lastCall >= delay then
        cache.lastCall = now
        func()
    else
        if cache.timer then
            return
        end
        
        cache.timer = C_Timer.NewTimer(delay - (now - cache.lastCall), function()
            cache.lastCall = GetTime()
            cache.timer = nil
            func()
        end)
    end
end

local function Debounce(key, func, delay)
    if not throttleCache[key] then
        throttleCache[key] = {
            timer = nil,
        }
    end
    
    local cache = throttleCache[key]
    
    if cache.timer then
        cache.timer:Cancel()
    end
    
    cache.timer = C_Timer.NewTimer(delay, function()
        cache.timer = nil
        func()
    end)
end

-- ============================================================================
-- Export Event Manager
-- ============================================================================

addon.events = EventManager

-- Setup WoW event frame
local wowEventFrame = CreateWoWEventFrame()

-- ============================================================================
-- Public API
-- ============================================================================

addon.core.events = {
    RegisterEvent = function(eventName, callback) 
        EventManager:RegisterEvent(eventName, callback)
    end,
    UnregisterEvent = function(eventName, callback) 
        EventManager:UnregisterEvent(eventName, callback)
    end,
    FireEvent = function(eventName, ...) 
        EventManager:FireEvent(eventName, ...)
    end,
    Throttle = Throttle,
    Debounce = Debounce,
}

addon.log.debug("Event management system loaded")
