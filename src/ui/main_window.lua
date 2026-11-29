-- SlowedDownInviteTool - Main Window Frame
-- Core UI window with header, controls, and layout management

local addonName, addon = ...

-- ============================================================================
-- Main Window Class
-- ============================================================================

local MainWindow = {}
MainWindow.__index = MainWindow

-- Offsets from UIParent's TOPLEFT (y grows downward), matching SetPosition().
local function GetFrameOffsets(frame)
    return frame:GetLeft(), UIParent:GetHeight() - frame:GetTop()
end

function MainWindow:new(name)
    local self = setmetatable({}, MainWindow)
    self.name = name or "SlowedDownInviteTool_MainWindow"
    self.frame = nil
    self.headerFrame = nil
    self.contentFrame = nil
    self.minimizeButton = nil
    self.closeButton = nil
    self.isDragging = false
    self.dragOffsetX = 0
    self.dragOffsetY = 0
    self.isMinimized = false
    
    -- Default dimensions
    self.defaultWidth = 600
    self.defaultHeight = 400
    self.headerHeight = 32
    self.buttonSize = 24
    self.borderWidth = 2
    
    -- Position and size
    self.x = 100
    self.y = 100
    self.width = self.defaultWidth
    self.height = self.defaultHeight
    
    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function MainWindow:CreateFrame()
    -- Create main frame
    self.frame = CreateFrame("Frame", self.name, UIParent, "BackdropTemplate")
    self.frame:SetSize(self.width, self.height)
    self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", self.x, -self.y)
    self.frame:SetFrameStrata("HIGH")
    self.frame:SetFrameLevel(100)
    self.frame:SetMovable(true)
    self.frame:EnableMouse(true)
    
    -- Create backdrop (border and background)
    self.frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 16,
        insets = {left = 4, right = 4, top = 4, bottom = 4}
    })
    
    -- Set backdrop color (EllesmereUI-inspired dark theme)
    self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    self.frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    
    addon.log.debug("Main window frame created: %s", self.name)
    
    return self.frame
end

-- ============================================================================
-- Header Creation
-- ============================================================================

function MainWindow:CreateHeader()
    -- Create header frame
    self.headerFrame = CreateFrame("Frame", self.name .. "_Header", self.frame, "BackdropTemplate")
    self.headerFrame:SetSize(self.width - (self.borderWidth * 2), self.headerHeight)
    self.headerFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", self.borderWidth, -self.borderWidth)
    self.headerFrame:EnableMouse(true)
    
    -- Header background
    self.headerFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    self.headerFrame:SetBackdropColor(0.15, 0.15, 0.18, 1.0)
    
    -- Title text
    local titleText = self.headerFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    titleText:SetPoint("LEFT", self.headerFrame, "LEFT", 8, 0)
    titleText:SetText(addon.L("WINDOW_TITLE"))
    titleText:SetTextColor(0.95, 0.95, 1.0, 1.0)
    self.headerTitle = titleText
    
    -- Make header draggable
    self:SetupDragAndDrop()
    
    addon.log.debug("Header created for window: %s", self.name)
    
    return self.headerFrame
end

-- ============================================================================
-- Control Buttons (Minimize, Close)
-- ============================================================================

function MainWindow:CreateControlButtons()
    local buttonY = -6  -- Y offset from top
    
    -- Close button (X)
    self.closeButton = CreateFrame("Button", self.name .. "_CloseButton", self.headerFrame, "UIPanelCloseButton")
    self.closeButton:SetSize(self.buttonSize, self.buttonSize)
    self.closeButton:SetPoint("TOPRIGHT", self.headerFrame, "TOPRIGHT", -4, buttonY)
    self.closeButton:SetScript("OnClick", function()
        self:Hide()
        addon.log.debug("Window closed: %s", self.name)
    end)
    
    -- Minimize button (_)
    self.minimizeButton = self:CreateMinimizeButton()
    self.minimizeButton:SetSize(self.buttonSize, self.buttonSize)
    self.minimizeButton:SetPoint("TOPRIGHT", self.headerFrame, "TOPRIGHT", -32, buttonY)
    self.minimizeButton:SetScript("OnClick", function()
        self:ToggleMinimize()
    end)
    
    addon.log.debug("Control buttons created for window: %s", self.name)
end

function MainWindow:CreateMinimizeButton()
    local button = CreateFrame("Button", self.name .. "_MinimizeButton", self.headerFrame, "BackdropTemplate")
    button:SetSize(self.buttonSize, self.buttonSize)
    button:EnableMouse(true)
    
    -- Button background
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    button:SetBackdropColor(0.2, 0.2, 0.22, 0.8)
    
    -- Normal state
    button:SetNormalFontObject("GameFontHighlightSmall")
    button:GetFontString():SetPoint("CENTER", button, "CENTER")
    button:SetNormalTexture("Interface\\Buttons\\WHITE8X8")
    button:GetNormalTexture():SetVertexColor(0.3, 0.3, 0.35)
    
    -- Hover state
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    button:GetHighlightTexture():SetVertexColor(0.5, 0.5, 0.6, 0.3)
    
    -- Create minus text
    local minusText = button:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    minusText:SetPoint("CENTER", button, "CENTER", 0, 0)
    minusText:SetText("_")
    minusText:SetTextColor(0.9, 0.9, 1.0, 1.0)
    
    return button
end

-- ============================================================================
-- Content Frame
-- ============================================================================

function MainWindow:CreateContentFrame()
    -- Create content frame (placeholder for child elements)
    self.contentFrame = CreateFrame("Frame", self.name .. "_Content", self.frame)
    self.contentFrame:SetSize(
        self.width - (self.borderWidth * 2),
        self.height - self.headerHeight - (self.borderWidth * 2)
    )
    self.contentFrame:SetPoint("TOPLEFT", self.headerFrame, "BOTTOMLEFT", 0, 0)
    self.contentFrame:EnableMouse(false)
    
    addon.log.debug("Content frame created for window: %s", self.name)
    
    return self.contentFrame
end

-- ============================================================================
-- Drag and Drop
-- ============================================================================

function MainWindow:SetupDragAndDrop()
    self.headerFrame:SetScript("OnMouseDown", function(frame, button)
        if button == "LeftButton" then
            self.isDragging = true
            local mx, my = GetCursorPosition()
            local px, py = self.frame:GetLeft(), self.frame:GetTop()
            self.dragOffsetX = px - (mx / self.frame:GetEffectiveScale())
            self.dragOffsetY = py + (my / self.frame:GetEffectiveScale())
            self.frame:StartMoving()
            addon.log.debug("Drag started for window: %s", self.name)
        end
    end)
    
    self.headerFrame:SetScript("OnMouseUp", function(frame, button)
        if button == "LeftButton" and self.isDragging then
            self.isDragging = false
            self.frame:StopMovingOrSizing()
            
            -- Save position
            local x, y = GetFrameOffsets(self.frame)
            self:SavePosition(x, y)
            addon.log.debug("Drag ended, position saved: %.0f, %.0f", x, y)
        end
    end)
    
    self.headerFrame:SetScript("OnLeave", function(frame)
        if self.isDragging then
            self.isDragging = false
            self.frame:StopMovingOrSizing()
        end
    end)
end

-- ============================================================================
-- Minimize/Restore
-- ============================================================================

function MainWindow:ToggleMinimize()
    if self.isMinimized then
        self:Restore()
    else
        self:Minimize()
    end
end

function MainWindow:Minimize()
    if self.isMinimized then
        return
    end
    
    -- Save current height
    self.savedHeight = self.height
    
    -- Resize to header only
    self.frame:SetHeight(self.headerHeight + (self.borderWidth * 2))
    self.contentFrame:Hide()
    self.isMinimized = true
    
    -- Update button appearance
    if self.minimizeButton then
        self.minimizeButton:GetFontString():SetText("⊞")
    end
    
    -- Save state
    self:SaveState()
    addon.log.debug("Window minimized: %s", self.name)
end

function MainWindow:Restore()
    if not self.isMinimized then
        return
    end
    
    -- Restore height
    local height = self.savedHeight or self.defaultHeight
    self.frame:SetHeight(height)
    self.contentFrame:Show()
    self.isMinimized = false
    
    -- Update button appearance
    if self.minimizeButton then
        self.minimizeButton:GetFontString():SetText("_")
    end
    
    -- Save state
    self:SaveState()
    addon.log.debug("Window restored: %s", self.name)
end

-- ============================================================================
-- Sizing
-- ============================================================================

function MainWindow:SetSize(width, height)
    self.width = width
    self.height = height
    if not self.frame then
        return
    end

    self.frame:SetSize(width, height)
    if self.headerFrame then
        self.headerFrame:SetWidth(width - (self.borderWidth * 2))
    end
    if self.contentFrame then
        self.contentFrame:SetSize(
            width - (self.borderWidth * 2),
            height - self.headerHeight - (self.borderWidth * 2)
        )
    end
end

function MainWindow:SetPosition(x, y)
    self.x = x
    self.y = y
    if not self.frame then
        return
    end

    self.frame:ClearAllPoints()
    self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
end

-- ============================================================================
-- Visibility
-- ============================================================================

function MainWindow:Show()
    if not self.frame then
        return
    end
    self.frame:Show()
    addon.log.debug("Window shown: %s", self.name)
end

function MainWindow:Hide()
    if not self.frame then
        return
    end
    self.frame:Hide()
    addon.log.debug("Window hidden: %s", self.name)
end

function MainWindow:IsShown()
    return self.frame and self.frame:IsShown() or false
end

function MainWindow:Toggle()
    if self:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

-- ============================================================================
-- State Persistence
-- ============================================================================

function MainWindow:SavePosition(x, y)
    if (not x or not y) and self.frame then
        local frameX, frameY = GetFrameOffsets(self.frame)
        x, y = x or frameX, y or frameY
    end
    self.x = x or self.x
    self.y = y or self.y
    
    -- Save to config
    if addon.windowStateManager then
        addon.windowStateManager:SavePosition(self.name, self.x, self.y)
    end
end

function MainWindow:SaveState()
    if addon.windowStateManager then
        addon.windowStateManager:SaveState(self.name, {
            x = self.x,
            y = self.y,
            width = self.width,
            height = self.height,
            minimized = self.isMinimized,
        })
    end
end

function MainWindow:LoadState()
    if addon.windowStateManager then
        local state = addon.windowStateManager:LoadState(self.name)
        if state then
            self.x = state.x or self.x
            self.y = state.y or self.y
            self.width = state.width or self.width
            self.height = state.height or self.height
            self.isMinimized = false
            
            self:SetPosition(self.x, self.y)
            self:SetSize(self.width, self.height)
            
            if state.minimized then
                self:Minimize()
            end
            
            addon.log.debug("Window state loaded: %s", self.name)
            return true
        end
    end
    return false
end

-- ============================================================================
-- Initialization
-- ============================================================================

function MainWindow:Initialize()
    self:CreateFrame()
    self:CreateHeader()
    self:CreateContentFrame()
    self:CreateControlButtons()
    if addon.windowStateManager then
        addon.windowStateManager:Initialize()
    end
    self:LoadState()
    
    addon.log.debug("Main window initialized: %s", self.name)
end

-- ============================================================================
-- Export
-- ============================================================================

addon.MainWindow = MainWindow
addon.core.MainWindow = MainWindow

addon.log.debug("Main window module loaded")

return MainWindow
