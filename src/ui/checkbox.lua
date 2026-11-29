-- SlowedDownInviteTool - Checkbox Component
-- Three-state checkbox: unchecked, checked (interactive), checked (non-interactive/in-group)

local addonName, addon = ...

-- ============================================================================
-- Checkbox Component Class
-- ============================================================================

local Checkbox = {}
Checkbox.__index = Checkbox

-- State constants
Checkbox.STATE_UNCHECKED = 0
Checkbox.STATE_CHECKED = 1
Checkbox.STATE_CHECKED_NOCLICK = 2  -- Green checkmark, non-interactive (already in group)

function Checkbox:new(parent, x, y, size)
    local self = setmetatable({}, Checkbox)
    
    if not parent or not parent.CreateFontString then
        addon.log.warn("Checkbox: Invalid parent")
        return self
    end
    
    -- Frame setup
    self.frame = CreateFrame("Button", nil, parent, "BackdropTemplate")
    self.frame:SetSize(size or 20, size or 20)
    self.frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0)
    
    -- State (checked by default: everybody listed is invited unless unchecked)
    self.state = Checkbox.STATE_CHECKED
    self.enabled = true
    
    -- Styling
    self.checkColor = { 0.0, 1.0, 0.0 }  -- Green
    self.borderColor = { 0.4, 0.4, 0.4 }  -- Gray
    self.hoverColor = { 0.6, 0.6, 0.6 }  -- Light gray
    self.alreadyInGroupColor = { 0.2, 1.0, 0.2 }  -- Bright green
    
    -- Background
    self.frame:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    self.frame:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
    self.frame:SetBackdropBorderColor(unpack(self.borderColor))
    
    -- Checkmark texture (the client fonts have no check glyph)
    self.checkTexture = self.frame:CreateTexture(nil, "OVERLAY")
    self.checkTexture:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    self.checkTexture:SetDesaturated(true)
    self.checkTexture:SetSize((size or 20) + 4, (size or 20) + 4)
    self.checkTexture:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
    self.checkTexture:Hide()
    
    -- Callbacks
    self.onStateChanged = nil
    
    -- Click handler
    self.frame:SetScript("OnClick", function(frame, button, down)
        if self.enabled and self.state ~= Checkbox.STATE_CHECKED_NOCLICK then
            self:Toggle()
            if self.onStateChanged then
                self.onStateChanged(self.state)
            end
        end
    end)
    
    -- Hover effects
    self.frame:SetScript("OnEnter", function(frame)
        if self.enabled and self.state ~= Checkbox.STATE_CHECKED_NOCLICK then
            self.frame:SetBackdropBorderColor(unpack(self.hoverColor))
        end
    end)
    
    self.frame:SetScript("OnLeave", function(frame)
        local color = self.state == Checkbox.STATE_CHECKED_NOCLICK and self.alreadyInGroupColor or self.borderColor
        self.frame:SetBackdropBorderColor(unpack(color))
    end)
    
    self:_UpdateDisplay()
    
    addon.log.debug("Checkbox created")
    
    return self
end

-- ============================================================================
-- State Management
-- ============================================================================

function Checkbox:SetState(state)
    if not state or state < Checkbox.STATE_UNCHECKED or state > Checkbox.STATE_CHECKED_NOCLICK then
        addon.log.warn("Checkbox: Invalid state %s", tostring(state))
        return false
    end
    
    if self.state == state then
        return false
    end
    
    self.state = state
    self.enabled = state ~= Checkbox.STATE_CHECKED_NOCLICK
    self:_UpdateDisplay()
    
    addon.log.debug("Checkbox state changed to %d", state)
    
    return true
end

function Checkbox:GetState()
    return self.state
end

function Checkbox:Toggle()
    if self.state == Checkbox.STATE_CHECKED_NOCLICK then
        return
    end
    
    if self.state == Checkbox.STATE_UNCHECKED then
        self:SetState(Checkbox.STATE_CHECKED)
    else
        self:SetState(Checkbox.STATE_UNCHECKED)
    end
end

function Checkbox:SetChecked(isChecked)
    self:SetState(isChecked and Checkbox.STATE_CHECKED or Checkbox.STATE_UNCHECKED)
end

function Checkbox:IsChecked()
    return self.state == Checkbox.STATE_CHECKED
end

function Checkbox:SetAlreadyInGroup()
    self:SetState(Checkbox.STATE_CHECKED_NOCLICK)
end

-- ============================================================================
-- Display Update
-- ============================================================================

function Checkbox:_UpdateDisplay()
    if self.state ~= Checkbox.STATE_CHECKED_NOCLICK then
        self.frame:SetBackdropBorderColor(unpack(self.borderColor))
    end
    
    if self.state == Checkbox.STATE_UNCHECKED then
        self.checkTexture:Hide()
        self.frame:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
        self.frame:EnableMouse(true)
        
    elseif self.state == Checkbox.STATE_CHECKED then
        self.checkTexture:Show()
        self.checkTexture:SetVertexColor(unpack(self.checkColor))
        self.frame:SetBackdropColor(0.15, 0.15, 0.15, 0.8)
        self.frame:EnableMouse(true)
        
    elseif self.state == Checkbox.STATE_CHECKED_NOCLICK then
        self.checkTexture:Show()
        self.checkTexture:SetVertexColor(unpack(self.alreadyInGroupColor))
        self.frame:SetBackdropColor(0.15, 0.25, 0.15, 0.8)
        self.frame:SetBackdropBorderColor(unpack(self.alreadyInGroupColor))
        self.frame:EnableMouse(false)
    end
end

-- ============================================================================
-- Styling
-- ============================================================================

function Checkbox:SetCheckColor(r, g, b)
    self.checkColor = { r, g, b }
    if self.state == Checkbox.STATE_CHECKED then
        self.checkTexture:SetVertexColor(r, g, b)
    end
end

function Checkbox:SetBorderColor(r, g, b)
    self.borderColor = { r, g, b }
    if self.state ~= Checkbox.STATE_CHECKED_NOCLICK then
        self.frame:SetBackdropBorderColor(r, g, b)
    end
end

function Checkbox:SetBackgroundColor(r, g, b, a)
    self.frame:SetBackdropColor(r, g, b, a or 0.8)
end

-- ============================================================================
-- Visibility
-- ============================================================================

function Checkbox:Show()
    self.frame:Show()
end

function Checkbox:Hide()
    self.frame:Hide()
end

function Checkbox:IsVisible()
    return self.frame:IsVisible()
end

-- ============================================================================
-- Position & Size
-- ============================================================================

function Checkbox:SetSize(size)
    self.frame:SetSize(size, size)
    self.checkTexture:SetSize(size + 4, size + 4)
end

function Checkbox:SetPoint(point, relTo, relPoint, x, y)
    self.frame:SetPoint(point, relTo, relPoint, x, y)
end

function Checkbox:GetFrame()
    return self.frame
end

-- ============================================================================
-- Cleanup
-- ============================================================================

function Checkbox:Destroy()
    if self.frame then
        self.frame:Hide()
        self.frame = nil
    end
    
    addon.log.debug("Checkbox destroyed")
end

-- ============================================================================
-- Export
-- ============================================================================

addon.Checkbox = Checkbox
addon.ui.Checkbox = Checkbox

addon.log.debug("Checkbox component loaded")

return Checkbox
