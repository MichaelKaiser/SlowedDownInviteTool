-- SlowedDownInviteTool - Text Input Field Component
-- Multi-line text input with paste support

local addonName, addon = ...

-- ============================================================================
-- Text Input Field Class
-- ============================================================================

local TextInputField = {}
TextInputField.__index = TextInputField

local PADDING = 4
-- UIPanelScrollFrameTemplate draws its scroll bar to the right of the scroll frame.
local SCROLLBAR_INSET = 24

local function GetInnerWidth(width)
    return width - PADDING * 2 - SCROLLBAR_INSET
end

local function GetInnerHeight(height)
    return height - PADDING * 2
end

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
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    self.frame:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
    self.frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame:EnableMouse(true)
    
    -- Scroll frame fills the frame; the right inset leaves room for the scroll bar.
    self.scrollBar = CreateFrame("ScrollFrame", nil, self.frame, "UIPanelScrollFrameTemplate")
    self.scrollBar:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PADDING, -PADDING)
    self.scrollBar:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -(PADDING + SCROLLBAR_INSET), PADDING)
    self.scrollBar:EnableMouse(true)
    
    -- Plain multi-line EditBox: InputBoxTemplate is a single-line control and draws its own border textures.
    self.editBox = CreateFrame("EditBox", nil, self.scrollBar)
    self.editBox:SetSize(GetInnerWidth(self.width), GetInnerHeight(self.height))
    self.editBox:SetFontObject("ChatFontNormal")
    self.editBox:SetTextInsets(4, 4, 4, 4)
    self.editBox:SetAutoFocus(false)
    self.editBox:SetMultiLine(true)
    self.editBox:SetMaxLetters(0)  -- No limit
    self.editBox:EnableMouse(true)
    self.editBox:SetTextColor(0.9, 0.9, 0.95, 1.0)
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
    
    -- Keep the cursor visible while typing or pasting.
    self.editBox:SetScript("OnCursorChanged", function(_, _, y, _, lineHeight)
        local scroll = self.scrollBar
        local top = -y
        local offset = scroll:GetVerticalScroll() or 0
        if top < offset then
            scroll:SetVerticalScroll(top)
        else
            local bottom = top + lineHeight
            local visible = scroll:GetHeight() or 0
            if bottom > offset + visible then
                scroll:SetVerticalScroll(bottom - visible)
            end
        end
    end)
    
    -- The edit box only grows with its text, so clicks on the empty area must still focus it.
    local function FocusEditBox()
        if self.editBox then
            self.editBox:SetFocus()
        end
    end
    self.frame:SetScript("OnMouseDown", FocusEditBox)
    self.scrollBar:SetScript("OnMouseDown", FocusEditBox)
    
    -- The scroll frame is sized by its anchors, the edit box has to follow its width.
    self.scrollBar:SetScript("OnSizeChanged", function(_, scrollWidth, scrollHeight)
        if self.editBox and scrollWidth and scrollWidth > 0 then
            self.editBox:SetWidth(scrollWidth)
            self.editBox:SetHeight(math.max(self.editBox:GetHeight() or 0, scrollHeight or 0))
        end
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
        self.editBox:SetSize(GetInnerWidth(width), GetInnerHeight(height))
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
