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
    self.arrowIcon = nil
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
    self.buttonText = self.buttonFrame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.buttonText:SetPoint("LEFT", self.buttonFrame, "LEFT", 8, 0)
    self.buttonText:SetWidth(self.width - 30)
    self.buttonText:SetJustifyH("LEFT")
    if self.maxVisibleItems then self.buttonText:SetWordWrap(false) end
    self.buttonText:SetText("")
    addon.Styles.ApplyTextStyle(self.buttonText, "normal")
    
    -- Arrow icon (the client fonts have no triangle glyph)
    self.arrowIcon = self.buttonFrame:CreateTexture(nil, "ARTWORK")
    self.arrowIcon:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    self.arrowIcon:SetSize(16, 16)
    self.arrowIcon:SetPoint("RIGHT", self.buttonFrame, "RIGHT", -6, 0)
    self.arrowIcon:SetDesaturated(true)
    self.arrowIcon:SetVertexColor(0.85, 0.85, 0.9, 1.0)
    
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
    
    -- The menu is not a child of this frame, so close it whenever the dropdown gets hidden
    self.frame:SetScript("OnHide", function()
        self:Close()
    end)
    
    return self.frame
end

-- ============================================================================
-- Menu Creation
-- ============================================================================

-- Items are at least as tall as the dropdown button so larger fonts still fit
function Dropdown:GetItemHeight()
    return math.max(24, self.height + 2)
end

function Dropdown:CreateMenu()
    local itemHeight = self:GetItemHeight()
    local totalHeight = (#self.options + 1) * itemHeight
    local menuHeight = self.maxVisibleItems and math.min(totalHeight, self.maxVisibleItems * itemHeight)
        or totalHeight
    
    -- The menu frame and its item buttons are created once and reused, because frames are never freed
    if not self.menuFrame then
        -- Lives outside the owning row so that a scroll frame around the row does not clip it
        self.menuFrame = CreateFrame("Frame", nil, UIParent or self.frame, "BackdropTemplate")
        self.menuFrame:SetFrameStrata("DIALOG")
        if self.maxVisibleItems then
            self.menuFrame:SetFrameLevel(self.frame:GetFrameLevel() + 20)
            self.menuFrame:SetClampedToScreen(true)
        end
        self.menuFrame:SetPoint("TOPLEFT", self.frame, "BOTTOMLEFT", 0, -2)
        
        -- Menu background
        self.menuFrame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
        self.menuFrame:SetBackdropColor(0.12, 0.12, 0.15, 0.95)
        self.menuFrame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.9)

        if self.maxVisibleItems then
            local scroll = CreateFrame("ScrollFrame", nil, self.menuFrame)
            scroll:SetPoint("TOPLEFT", self.menuFrame, "TOPLEFT", 0, 0)
            scroll:EnableMouseWheel(true)
            scroll:SetScript("OnMouseWheel", function(scrollFrame, delta)
                local maxScroll = math.max(0, self.menuContent:GetHeight() - scrollFrame:GetHeight())
                scrollFrame:SetVerticalScroll(math.max(0, math.min(maxScroll,
                    scrollFrame:GetVerticalScroll() - delta * self:GetItemHeight())))
            end)
            self.menuContent = CreateFrame("Frame", nil, scroll)
            scroll:SetScrollChild(self.menuContent)
            self.menuScroll = scroll
        end
        
        self.itemPool = {}
    end
    
    self.menuFrame:Hide()
    self.menuFrame:SetSize(self.width, menuHeight)
    if self.menuScroll then
        self.menuScroll:SetSize(self.width, menuHeight)
        self.menuContent:SetSize(self.width, totalHeight)
        self.menuScroll:SetVerticalScroll(0)
    end
    
    for _, item in ipairs(self.menuItems) do
        item.frame:Hide()
    end
    self.menuItems = {}
    
    -- Add empty option
    self:_AddMenuItem(nil, self.emptyText or "(None)", true)
    
    -- Add all options
    for i, option in ipairs(self.options) do
        local displayText = option.displayName or option.name or tostring(option)
        self:_AddMenuItem(i, displayText, false)
    end
end

local function ApplyMenuItemTextStyle(slot)
    if slot.isEmpty then
        slot.fontString:SetTextColor(0.5, 0.5, 0.55, 1.0)
    else
        addon.Styles.ApplyTextStyle(slot.fontString, "normal")
    end
end

function Dropdown:_CreateMenuItemSlot()
    local itemFrame = CreateFrame("Button", nil, self.menuContent or self.menuFrame, "BackdropTemplate")
    itemFrame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    itemFrame:SetBackdropColor(0.12, 0.12, 0.15, 0.6)
    
    local itemText = itemFrame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    itemText:SetPoint("LEFT", itemFrame, "LEFT", 8, 0)
    itemText:SetJustifyH("LEFT")
    if self.maxVisibleItems then itemText:SetWordWrap(false) end
    
    -- value/text/isEmpty change when the slot is reused for another option
    local slot = { frame = itemFrame, fontString = itemText }
    
    itemFrame:SetScript("OnEnter", function()
        itemFrame:SetBackdropColor(0.3, 0.3, 0.35, 0.8)
        itemText:SetTextColor(1.0, 1.0, 1.0, 1.0)
    end)
    
    itemFrame:SetScript("OnLeave", function()
        itemFrame:SetBackdropColor(0.12, 0.12, 0.15, 0.6)
        ApplyMenuItemTextStyle(slot)
    end)
    
    itemFrame:SetScript("OnClick", function()
        self:SetSelected(slot.value, slot.text)
        self:Close()
    end)
    
    return slot
end

function Dropdown:_AddMenuItem(value, text, isEmpty)
    local itemHeight = self:GetItemHeight()
    local itemIndex = #self.menuItems + 1
    
    local slot = self.itemPool[itemIndex]
    if not slot then
        slot = self:_CreateMenuItemSlot()
        self.itemPool[itemIndex] = slot
    end
    
    slot.value = value
    slot.text = text
    slot.isEmpty = isEmpty
    
    slot.frame:SetSize(self.width, itemHeight)
    slot.frame:ClearAllPoints()
    slot.frame:SetPoint("TOPLEFT", self.menuContent or self.menuFrame, "TOPLEFT", 0, -(itemIndex - 1) * itemHeight)
    slot.frame:SetBackdropColor(0.12, 0.12, 0.15, 0.6)
    slot.fontString:SetWidth(self.width - 16)
    slot.fontString:SetText(text)
    ApplyMenuItemTextStyle(slot)
    slot.frame:Show()
    
    table.insert(self.menuItems, {
        frame = slot.frame,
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
    -- Lets the owner refresh the options right before the list is shown
    if self.onBeforeOpen then
        self.onBeforeOpen()
    end
    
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
    
    -- Rebuild the menu with the new options
    if self.menuFrame then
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

function Dropdown:SetHeight(height)
    self.height = height
    
    if self.frame then
        self.frame:SetHeight(height)
        self.buttonFrame:SetHeight(height)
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
