-- SlowedDownInviteTool - Text Input Field Component
-- Multi-line text input with paste support

local addonName, addon = ...

-- ============================================================================
-- Text Input Field Class
-- ============================================================================

local TextInputField = {}
TextInputField.__index = TextInputField

function TextInputField:new(parent, width, height)
    local self = setmetatable({}, TextInputField)
    
    if not parent then
        addon.log.warn("TextInputField: No parent provided")
        return self
    end
    
    self.parent = parent
    self.width = width or 400
    self.height = height or 200
    
    -- Frame
    self.frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    self.frame:SetSize(self.width, self.height)
    self.frame:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 1,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.9)
    self.frame:SetBackdropBorderColor(0.4, 0.4, 0.4, 0.8)
    
    -- EditBox for text input
    self.editBox = CreateFrame("EditBox", nil, self.frame, "InputBoxTemplate")
    self.editBox:SetSize(self.width - 10, self.height - 10)
    self.editBox:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 5, -5)
    self.editBox:SetFontObject("GameFontHighlightSmall")
    self.editBox:SetAutoFocus(false)
    self.editBox:SetMultiLine(true)
    self.editBox:SetMaxLetters(0)  -- No limit
    self.editBox:EnableMouse(true)
    
    -- Text color
    self.editBox:SetTextColor(0.9, 0.9, 0.95, 1.0)
    
    -- Scroll
    self.scrollBar = CreateFrame("ScrollFrame", nil, self.frame, "UIPanelScrollFrameTemplate")
    self.scrollBar:SetSize(self.width - 10, self.height - 10)
    self.scrollBar:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 5, -5)
    self.scrollBar:SetScrollChild(self.editBox)
    
    -- Callbacks
    self.onTextChanged = nil
    self.onPaste = nil
    self.onEnter = nil
    
    -- Scripts
    self.editBox:SetScript("OnTextChanged", function()
        if self.onTextChanged then
            self.onTextChanged(self:GetText())
        end
    end)
    
    self.editBox:SetScript("OnEscapePressed", function()
        self.editBox:SetText("")
    end)
    
    addon.log.debug("TextInputField created")
    
    return self
end

-- ============================================================================
-- Text Management
-- ============================================================================

function TextInputField:SetText(text)
    if not self.editBox then return false end
    self.editBox:SetText(text or "")
    return true
end

function TextInputField:GetText()
    if not self.editBox then return "" end
    return self.editBox:GetText()
end

function TextInputField:Clear()
    return self:SetText("")
end

function TextInputField:AppendText(text)
    if not self.editBox or not text then return false end
    local currentText = self:GetText()
    self:SetText(currentText .. text)
    return true
end

function TextInputField:IsEmpty()
    return self:GetText() == ""
end

function TextInputField:GetLength()
    return string.len(self:GetText())
end

-- ============================================================================
-- Selection & Cursor
-- ============================================================================

function TextInputField:SelectAll()
    if not self.editBox then return false end
    self.editBox:SetFocus()
    self.editBox:HighlightText(0, -1)
    return true
end

function TextInputField:SetFocus()
    if not self.editBox then return false end
    self.editBox:SetFocus()
    return true
end

function TextInputField:SetCursorPosition(position)
    if not self.editBox then return false end
    self.editBox:SetCursorPosition(position or 0)
    return true
end

-- ============================================================================
-- Styling
-- ============================================================================

function TextInputField:SetFontSize(size)
    if not self.editBox then return false end
    self.editBox:SetFontObject(nil)
    self.editBox:SetFont("Fonts/FRIZQT__.TTF", size or 11, "OUTLINE")
    return true
end

function TextInputField:SetTextColor(r, g, b, a)
    if not self.editBox then return false end
    self.editBox:SetTextColor(r, g, b, a or 1.0)
    return true
end

function TextInputField:SetBackgroundColor(r, g, b, a)
    if not self.frame then return false end
    self.frame:SetBackdropColor(r, g, b, a or 0.9)
    return true
end

-- ============================================================================
-- Visibility
-- ============================================================================

function TextInputField:Show()
    if self.frame then self.frame:Show() end
    if self.editBox then self.editBox:Show() end
end

function TextInputField:Hide()
    if self.frame then self.frame:Hide() end
    if self.editBox then self.editBox:Hide() end
end

function TextInputField:IsVisible()
    return self.frame and self.frame:IsVisible() or false
end

-- ============================================================================
-- Sizing
-- ============================================================================

function TextInputField:SetSize(width, height)
    self.width = width
    self.height = height
    if self.frame then
        self.frame:SetSize(width, height)
        self.editBox:SetSize(width - 10, height - 10)
        self.scrollBar:SetSize(width - 10, height - 10)
    end
end

function TextInputField:GetFrame()
    return self.frame
end

-- ============================================================================
-- Cleanup
-- ============================================================================

function TextInputField:Destroy()
    if self.editBox then
        self.editBox:Hide()
        self.editBox = nil
    end
    if self.scrollBar then
        self.scrollBar:Hide()
        self.scrollBar = nil
    end
    if self.frame then
        self.frame:Hide()
        self.frame = nil
    end
    
    addon.log.debug("TextInputField destroyed")
end

-- ============================================================================
-- Export
-- ============================================================================

addon.TextInputField = TextInputField
addon.ui.TextInputField = TextInputField

addon.log.debug("Text input field component loaded")

return TextInputField
