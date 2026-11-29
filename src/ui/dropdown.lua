-- SlowedDownInviteTool - Dropdown Component
-- Reusable dropdown for character selection

local addonName, addon = ...

-- ============================================================================
-- Dropdown Class
-- ============================================================================

local Dropdown = {}
Dropdown.__index = Dropdown

function Dropdown:new(parent, options)
    local self = setmetatable({}, Dropdown)
    
    self.parent = parent
    self.options = options or {}
    self.selectedIndex = nil
    self.selectedValue = nil
    
    -- UI Elements
    self.frame = nil
    self.buttonFrame = nil
    self.buttonText = nil
    self.arrowText = nil
    self.menuFrame = nil
    self.menuItems = {}
    
    -- Configuration
    self.width = 200
    self.height = 24
    self.isOpen = false
    self.onSelectionChanged = nil
    
    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function Dropdown:CreateFrame()
    -- Main dropdown frame
    self.frame = CreateFrame("Frame", nil, self.parent)
    self.frame:SetSize(self.width, self.height)
    self.frame:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, 0)
    
    -- Button frame (always visible)
    self.buttonFrame = CreateFrame("Button", nil, self.frame, "BackdropTemplate")
    self.buttonFrame:SetSize(self.width, self.height)
    self.buttonFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
    
    -- Button background
    self.buttonFrame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    self.buttonFrame:SetBackdropColor(0.2, 0.2, 0.22, 0.8)
    self.buttonFrame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.9)
    
    -- Button text (selected value)
    self.buttonText = self.buttonFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.buttonText:SetPoint("TOPLEFT", self.buttonFrame, "TOPLEFT", 8, -4)
    self.buttonText:SetWidth(self.width - 30)
    self.buttonText:SetJustifyH("LEFT")
    self.buttonText:SetText("")
    addon.Styles.ApplyTextStyle(self.buttonText, "normal")
    
    -- Arrow text
    self.arrowText = self.buttonFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.arrowText:SetPoint("TOPRIGHT", self.buttonFrame, "TOPRIGHT", -8, -4)
    self.arrowText:SetText("▼")
    self.arrowText:SetTextColor(0.7, 0.7, 0.75, 1.0)
    
    -- Button click handler
    self.buttonFrame:SetScript("OnClick", function()
        self:Toggle()
    end)
    
    -- Hover effect
    self.buttonFrame:SetScript("OnEnter", function()
        self.buttonFrame:SetBackdropColor(0.3, 0.3, 0.35, 0.95)
    end)
    
    self.buttonFrame:SetScript("OnLeave", function()
        if not self.isOpen then
            self.buttonFrame:SetBackdropColor(0.2, 0.2, 0.22, 0.8)
        end
    end)
    
    return self.frame
end

-- ============================================================================
-- Menu Creation
-- ============================================================================

function Dropdown:CreateMenu()
    if self.menuFrame then
        self.menuFrame:Hide()
        self.menuFrame = nil
    end
    
    -- Calculate menu height
    local menuHeight = math.min(#self.options + 1, 8) * 24  -- Max 8 visible items
    
    -- Menu frame (dropdown list)
    self.menuFrame = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    self.menuFrame:SetSize(self.width, menuHeight)
    self.menuFrame:SetPoint("TOPLEFT", self.frame, "BOTTOMLEFT", 0, -2)
    
    -- Menu background
    self.menuFrame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    self.menuFrame:SetBackdropColor(0.12, 0.12, 0.15, 0.95)
    self.menuFrame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.9)
    
    self.menuItems = {}
    
    -- Add empty option
    self:_AddMenuItem(nil, "(None)", true)
    
    -- Add all options
    for i, option in ipairs(self.options) do
        local displayText = option.displayName or option.name or tostring(option)
        self:_AddMenuItem(i, displayText, false)
    end
    
    self.menuFrame:Hide()
end

function Dropdown:_AddMenuItem(value, text, isEmpty)
    local itemFrame = CreateFrame("Button", nil, self.menuFrame, "BackdropTemplate")
    local itemHeight = 24
    local itemIndex = #self.menuItems + 1
    local yOffset = -(itemIndex - 1) * itemHeight
    
    itemFrame:SetSize(self.width, itemHeight)
    itemFrame:SetPoint("TOPLEFT", self.menuFrame, "TOPLEFT", 0, yOffset)
    
    -- Item background
    itemFrame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    itemFrame:SetBackdropColor(0.12, 0.12, 0.15, 0.6)
    
    -- Item text
    local itemText = itemFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    itemText:SetPoint("TOPLEFT", itemFrame, "TOPLEFT", 8, -4)
    itemText:SetWidth(self.width - 16)
    itemText:SetJustifyH("LEFT")
    itemText:SetText(text)
    
    if isEmpty then
        itemText:SetTextColor(0.5, 0.5, 0.55, 1.0)
    else
        addon.Styles.ApplyTextStyle(itemText, "normal")
    end
    
    -- Hover effect
    itemFrame:SetScript("OnEnter", function()
        itemFrame:SetBackdropColor(0.3, 0.3, 0.35, 0.8)
        itemText:SetTextColor(1.0, 1.0, 1.0, 1.0)
    end)
    
    itemFrame:SetScript("OnLeave", function()
        itemFrame:SetBackdropColor(0.12, 0.12, 0.15, 0.6)
        if isEmpty then
            itemText:SetTextColor(0.5, 0.5, 0.55, 1.0)
        else
            addon.Styles.ApplyTextStyle(itemText, "normal")
        end
    end)
    
    -- Click handler
    itemFrame:SetScript("OnClick", function()
        self:SetSelected(value, text)
        self:Close()
    end)
    
    table.insert(self.menuItems, {
        frame = itemFrame,
        text = text,
        value = value,
        isEnabled = not isEmpty,
    })
end

-- ============================================================================
-- Menu Display
-- ============================================================================

function Dropdown:Toggle()
    if self.isOpen then
        self:Close()
    else
        self:Open()
    end
end

function Dropdown:Open()
    if not self.menuFrame then
        self:CreateMenu()
    end
    
    self.menuFrame:Show()
    self.isOpen = true
    self.buttonFrame:SetBackdropColor(0.3, 0.3, 0.35, 0.95)
    
    addon.log.debug("Dropdown opened with %d options", #self.options)
end

function Dropdown:Close()
    if self.menuFrame then
        self.menuFrame:Hide()
    end
    
    self.isOpen = false
    
    if not self.buttonFrame:IsMouseOver() then
        self.buttonFrame:SetBackdropColor(0.2, 0.2, 0.22, 0.8)
    end
    
    addon.log.debug("Dropdown closed")
end

-- ============================================================================
-- Selection Management
-- ============================================================================

function Dropdown:SetSelected(value, displayText)
    self.selectedIndex = value
    self.selectedValue = value and self.options[value] or nil
    
    if displayText then
        self.buttonText:SetText(displayText)
    else
        self.buttonText:SetText("")
    end
    
    if self.onSelectionChanged then
        self.onSelectionChanged(value, self.selectedValue)
    end
    
    addon.log.debug("Dropdown selection changed: index=%s", tostring(value))
end

function Dropdown:GetSelected()
    return self.selectedIndex, self.selectedValue
end

function Dropdown:SetSelectedByName(characterName)
    for i, option in ipairs(self.options) do
        if option.name == characterName then
            self:SetSelected(i, option.displayName or option.name)
            return true
        end
    end
    
    return false
end

-- ============================================================================
-- Options Management
-- ============================================================================

function Dropdown:SetOptions(options)
    self.options = options or {}
    self.selectedIndex = nil
    self.selectedValue = nil
    self.buttonText:SetText("")
    
    -- Recreate menu with new options
    if self.menuFrame then
        self.menuFrame:Hide()
        self.menuFrame = nil
        self:CreateMenu()
    end
    
    addon.log.debug("Dropdown options updated: %d options", #self.options)
end

function Dropdown:GetOptions()
    return self.options
end

-- ============================================================================
-- Styling
-- ============================================================================

function Dropdown:SetWidth(width)
    self.width = width
    
    if self.frame then
        self.frame:SetWidth(width)
        self.buttonFrame:SetWidth(width)
        self.buttonText:SetWidth(width - 30)
        
        if self.menuFrame then
            self.menuFrame:SetWidth(width)
        end
    end
end

function Dropdown:SetPoint(...)
    if self.frame then
        self.frame:SetPoint(...)
    end
end

-- ============================================================================
-- Visibility
-- ============================================================================

function Dropdown:Show()
    if self.frame then
        self.frame:Show()
    end
end

function Dropdown:Hide()
    self:Close()
    if self.frame then
        self.frame:Hide()
    end
end

function Dropdown:IsShown()
    return self.frame and self.frame:IsShown() or false
end

-- ============================================================================
-- Export
-- ============================================================================

addon.Dropdown = Dropdown
addon.ui.Dropdown = Dropdown

addon.log.debug("Dropdown component loaded")

return Dropdown
