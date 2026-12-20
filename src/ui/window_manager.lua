-- SlowedDownInviteTool - Window State Manager
-- Manages window positions, sizes, and visibility states

local addonName, addon = ...

-- ============================================================================
-- Window State Manager Class
-- ============================================================================

local WindowStateManager = {}
WindowStateManager.__index = WindowStateManager

function WindowStateManager:new()
    local self = setmetatable({}, WindowStateManager)
    self.states = {}
    self.saveKey = "SDIT_WindowStates"
    self.defaultStates = {}
    
    return self
end

-- ============================================================================
-- State Storage
-- ============================================================================

function WindowStateManager:Initialize()
    -- Load saved states from SavedVariables
    if SDIT_WindowState and type(SDIT_WindowState) == "table" then
        self.states = SDIT_WindowState
        addon.log.debug("Window states loaded from SavedVariables")
    else
        self.states = self.states or {}
        addon.log.debug("Window states initialized (empty)")
    end
end

function WindowStateManager:SaveState(windowName, state)
    if not windowName or not state then
        addon.log.warn("Invalid arguments to SaveState: %s", tostring(windowName))
        return false
    end
    
    self.states[windowName] = state
    
    -- Persist to SavedVariables
    if SDIT_WindowState then
        SDIT_WindowState[windowName] = state
    end
    
    addon.log.debug("Window state saved: %s", windowName)
    return true
end

function WindowStateManager:LoadState(windowName)
    if not windowName then
        return nil
    end
    
    local state = self.states[windowName]
    if state then
        addon.log.debug("Window state loaded: %s", windowName)
    else
        addon.log.debug("No saved state for window: %s", windowName)
    end
    
    return state
end

function WindowStateManager:DeleteState(windowName)
    if not windowName then
        return false
    end
    
    self.states[windowName] = nil
    if SDIT_WindowState then
        SDIT_WindowState[windowName] = nil
    end
    
    addon.log.debug("Window state deleted: %s", windowName)
    return true
end

-- ============================================================================
-- Position Management
-- ============================================================================

function WindowStateManager:SavePosition(windowName, x, y)
    local state = self.states[windowName] or {}
    state.x = x
    state.y = y
    self:SaveState(windowName, state)
end

function WindowStateManager:LoadPosition(windowName)
    local state = self:LoadState(windowName)
    if state then
        return state.x, state.y
    end
    return nil, nil
end

-- Frame helpers: positions are offsets from UIParent's TOPLEFT (y grows downward).
function WindowStateManager:SaveFramePosition(windowName, frame)
    local left, top = frame:GetLeft(), frame:GetTop()
    if not left or not top then
        return false
    end
    self:SavePosition(windowName, left, UIParent:GetHeight() - top)
    return true
end

function WindowStateManager:RestoreFramePosition(windowName, frame)
    local x, y = self:LoadPosition(windowName)
    if type(x) ~= "number" or type(y) ~= "number" then
        return false
    end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
    return true
end

function WindowStateManager:SetDefaultPosition(windowName, x, y)
    self.defaultStates[windowName] = self.defaultStates[windowName] or {}
    self.defaultStates[windowName].x = x
    self.defaultStates[windowName].y = y
end

-- ============================================================================
-- Size Management
-- ============================================================================

function WindowStateManager:SaveSize(windowName, width, height)
    local state = self.states[windowName] or {}
    state.width = width
    state.height = height
    self:SaveState(windowName, state)
end

function WindowStateManager:LoadSize(windowName)
    local state = self:LoadState(windowName)
    if state then
        return state.width, state.height
    end
    return nil, nil
end

function WindowStateManager:SetDefaultSize(windowName, width, height)
    self.defaultStates[windowName] = self.defaultStates[windowName] or {}
    self.defaultStates[windowName].width = width
    self.defaultStates[windowName].height = height
end

-- ============================================================================
-- Visibility Management
-- ============================================================================

function WindowStateManager:SaveVisibility(windowName, isShown)
    local state = self.states[windowName] or {}
    state.shown = isShown
    self:SaveState(windowName, state)
end

function WindowStateManager:LoadVisibility(windowName)
    local state = self:LoadState(windowName)
    if state then
        return state.shown
    end
    return nil
end

-- ============================================================================
-- Minimize State Management
-- ============================================================================

function WindowStateManager:SaveMinimizeState(windowName, isMinimized)
    local state = self.states[windowName] or {}
    state.minimized = isMinimized
    self:SaveState(windowName, state)
end

function WindowStateManager:LoadMinimizeState(windowName)
    local state = self:LoadState(windowName)
    if state then
        return state.minimized
    end
    return false
end

-- ============================================================================
-- Batch Operations
-- ============================================================================

function WindowStateManager:SaveAllStates(states)
    if not states or type(states) ~= "table" then
        addon.log.warn("Invalid states table passed to SaveAllStates")
        return false
    end
    
    for windowName, state in pairs(states) do
        self:SaveState(windowName, state)
    end
    
    addon.log.debug("All window states saved (%d windows)", self:CountStates())
    return true
end

function WindowStateManager:ResetWindowState(windowName)
    -- Reset to default state
    self:DeleteState(windowName)
    
    if self.defaultStates[windowName] then
        self:SaveState(windowName, self.defaultStates[windowName])
        addon.log.debug("Window state reset to defaults: %s", windowName)
    else
        addon.log.debug("Window state cleared: %s", windowName)
    end
end

function WindowStateManager:ResetAllStates()
    local windowNames = {}
    for windowName in pairs(self.states) do
        windowNames[#windowNames + 1] = windowName
    end
    
    for _, windowName in ipairs(windowNames) do
        self:ResetWindowState(windowName)
    end
    addon.log.debug("All window states reset")
end

-- ============================================================================
-- Query Functions
-- ============================================================================

function WindowStateManager:HasState(windowName)
    return self.states[windowName] ~= nil
end

function WindowStateManager:CountStates()
    local count = 0
    for _ in pairs(self.states) do
        count = count + 1
    end
    return count
end

function WindowStateManager:GetAllStates()
    return addon.TableUtils:DeepClone(self.states)
end

-- ============================================================================
-- Validation
-- ============================================================================

function WindowStateManager:ValidateState(state)
    if not state or type(state) ~= "table" then
        return false, "State must be a table"
    end
    
    -- Check for required numeric fields
    if state.x and type(state.x) ~= "number" then
        return false, "State.x must be a number"
    end
    
    if state.y and type(state.y) ~= "number" then
        return false, "State.y must be a number"
    end
    
    if state.width and type(state.width) ~= "number" then
        return false, "State.width must be a number"
    end
    
    if state.height and type(state.height) ~= "number" then
        return false, "State.height must be a number"
    end
    
    if state.minimized and type(state.minimized) ~= "boolean" then
        return false, "State.minimized must be a boolean"
    end
    
    if state.shown and type(state.shown) ~= "boolean" then
        return false, "State.shown must be a boolean"
    end
    
    return true, nil
end

-- ============================================================================
-- Debug
-- ============================================================================

function WindowStateManager:PrintStates()
    addon.log.info("=== Window States ===")
    for windowName, state in pairs(self.states) do
        addon.log.info("Window: %s", windowName)
        addon.log.info("  Position: (%.0f, %.0f)", state.x or 0, state.y or 0)
        addon.log.info("  Size: %dx%d", state.width or 0, state.height or 0)
        addon.log.info("  Minimized: %s, Shown: %s", 
            tostring(state.minimized or false), 
            tostring(state.shown or false))
    end
    addon.log.info("====================")
end

-- ============================================================================
-- Export
-- ============================================================================

addon.WindowStateManager = WindowStateManager
addon.core.WindowStateManager = WindowStateManager

-- Create global instance
addon.windowStateManager = WindowStateManager:new()

addon.log.debug("Window state manager module loaded")

return WindowStateManager
