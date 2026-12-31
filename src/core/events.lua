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

local function Subscribe(eventName, callback, owner)
    if not eventRegistry[eventName] then
        eventRegistry[eventName] = {}
    end
    
    table.insert(eventRegistry[eventName], { callback = callback, owner = owner })
    addon.log.debug("Event registered: %s", eventName)
end

-- Removes the first (or, with `all`, every) subscription of an event that matches.
local function Unsubscribe(eventName, matches, all)
    local subscriptions = eventRegistry[eventName]
    if not subscriptions then
        return
    end
    
    local index = 1
    while index <= #subscriptions do
        if matches(subscriptions[index]) then
            -- An event that is being fired right now must not reach a removed listener
            table.remove(subscriptions, index).removed = true
            addon.log.debug("Event unregistered: %s", eventName)
            if not all then
                return
            end
        else
            index = index + 1
        end
    end
end

-- Register a custom addon event listener without an owner
function EventManager:RegisterEvent(eventName, callback)
    Subscribe(eventName, callback)
end

-- Unregister an event listener
function EventManager:UnregisterEvent(eventName, callback)
    Unsubscribe(eventName, function(subscription) return subscription.callback == callback end)
end

-- Register a listener for an owner ("<module>" or "<module>.<part>"). An owner has one callback
-- per event, so registering again replaces it instead of adding a second handler.
function EventManager:Register(owner, eventName, callback)
    for _, subscription in ipairs(eventRegistry[eventName] or {}) do
        if subscription.owner == owner then
            subscription.callback = callback
            return
        end
    end
    Subscribe(eventName, callback, owner)
end

function EventManager:Unregister(owner, eventName)
    Unsubscribe(eventName, function(subscription) return subscription.owner == owner end)
end

-- Removes every listener of an owner, including those of its parts.
function EventManager:UnregisterAll(owner)
    local partPrefix = owner .. "."
    for eventName in pairs(eventRegistry) do
        Unsubscribe(eventName, function(subscription)
            local name = subscription.owner
            return name ~= nil and (name == owner or name:sub(1, #partPrefix) == partPrefix)
        end, true)
    end
end

-- Fire a custom addon event
function EventManager:FireEvent(eventName, ...)
    if not eventRegistry[eventName] then
        return
    end
    
    addon.log.debug("Event fired: %s", eventName)
    
    -- Listeners may subscribe or unsubscribe while the event is delivered
    local subscriptions = {}
    for index, subscription in ipairs(eventRegistry[eventName]) do
        subscriptions[index] = subscription
    end
    for _, subscription in ipairs(subscriptions) do
        if not subscription.removed then
            local success, errorMsg = pcall(subscription.callback, eventName, ...)
            if not success then
                addon.log.error("Error in event handler for %s: %s", eventName, tostring(errorMsg))
            end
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
    SafeRegister("GUILD_RANKS_UPDATE")
    SafeRegister("PLAYER_GUILD_UPDATE")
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
        elseif event == "GUILD_RANKS_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
            EventManager:FireEvent("GUILD_STATUS_CHANGED", ...)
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
    "TAGS_CHANGED",             -- When tag definitions or character tags change
    "PROFESSIONS_CHANGED",      -- When a profession report was stored
    "ARTICLES_CHANGED",         -- When a guild article or a draft changed
    "ARTICLES_READ",            -- When an article was marked as read
    "ALERTS_CHANGED",           -- When an alert was raised or confirmed
    
    -- UI Events
    "UI_WINDOW_OPENED",         -- When main window opens
    "UI_WINDOW_CLOSED",         -- When main window closes
    "UI_WINDOW_MINIMIZED",      -- When window is minimized
    "UI_WINDOW_RESTORED",       -- When window is restored
    
    -- Group Events
    "GROUP_CHANGED",            -- When party/raid composition changes
    "GUILD_ROSTER_CHANGED",     -- When guild roster updates
    "PLAYER_ZONE_CHANGED",      -- When player changes zone
    "GUILD_STATUS_CHANGED",     -- When the own guild or the rank settings change
    
    -- Module Events
    "ROLE_CHANGED",             -- When the own guild role or rights change
    "MODULES_CHANGED",          -- After modules were started or stopped
    "SETTINGS_TABS_CHANGED",    -- When a settings tab was registered or removed
    "CONFIG_CHANGED",           -- (section, key) when a setting was changed
    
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
