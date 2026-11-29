-- SlowedDownInviteTool - Character Row Component
-- Individual member row with character info, zone, and checkbox

local addonName, addon = ...

-- ============================================================================
-- Character Row Class
-- ============================================================================

local CharacterRow = {}
CharacterRow.__index = CharacterRow

function CharacterRow:new(parent, memberData)
    local self = setmetatable({}, CharacterRow)
    
    self.parent = parent
    self.memberData = memberData  -- {char, discord, class, role, status, note}
    self.frame = nil
    
    -- UI Elements
    self.nameText = nil
    self.zoneText = nil
    self.classText = nil
    self.checkBox = nil
    self.checkBoxIcon = nil
    
    -- State
    self.isChecked = true  -- Default checked
    self.isInGroup = false  -- Green checkmark if already in group
    self.height = addon.Styles.Dimensions.RowHeight
    
    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function CharacterRow:CreateFrame(yOffset)
    -- Create main frame for character row
    self.frame = CreateFrame("Frame", nil, self.parent, "BackdropTemplate")
    self.frame:SetSize(self.parent:GetWidth(), self.height)
    self.frame:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, yOffset)
    self.frame:EnableMouse(true)
    
    -- Background (subtle)
    self.frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.5)
    
    -- Hover effect
    self.frame:SetScript("OnEnter", function()
        self.frame:SetBackdropColor(0.15, 0.15, 0.18, 0.8)
    end)
    
    self.frame:SetScript("OnLeave", function()
        self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.5)
    end)
    
    return self.frame
end

-- ============================================================================
-- Content Creation
-- ============================================================================

function CharacterRow:CreateContent()
    local startX = 24  -- Left padding
    
    -- Character/Discord Name
    self.nameText = self.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.nameText:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX, -6)
    self.nameText:SetWidth(150)
    self.nameText:SetJustifyH("LEFT")
    
    local displayName = self:GetDisplayName()
    self.nameText:SetText(displayName)
    
    -- Apply text color
    addon.Styles.ApplyTextStyle(self.nameText, "normal")
    
    -- Class info (optional)
    if self.memberData.class then
        self.classText = self.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        self.classText:SetPoint("TOPLEFT", self.nameText, "TOPRIGHT", 16, 0)
        self.classText:SetText(self.memberData.class)
        self.classText:SetTextColor(0.7, 0.7, 0.75, 1.0)
    end
    
    -- Zone/Info (middle column)
    self.zoneText = self.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.zoneText:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 350, -6)
    self.zoneText:SetWidth(150)
    self.zoneText:SetJustifyH("LEFT")
    
    -- Default to online status
    local zoneInfo = self:GetZoneInfo()
    self.zoneText:SetText(zoneInfo)
    addon.Styles.ApplyTextStyle(self.zoneText, "secondary")
    
    -- Checkbox (right side)
    self:CreateCheckBox()
end

function CharacterRow:GetDisplayName()
    -- Prioritize char name over Discord name
    if self.memberData.char and self.memberData.char ~= "" then
        return self.memberData.char
    elseif self.memberData.discord and self.memberData.discord.name then
        return self.memberData.discord.name
    else
        return "Unknown"
    end
end

function CharacterRow:GetZoneInfo()
    -- Will be updated with actual zone info later
    -- For now, placeholder
    return "Online"
end

-- ============================================================================
-- Checkbox Creation
-- ============================================================================

function CharacterRow:CreateCheckBox()
    local checkboxX = -32  -- Right padding
    
    -- Create checkbox using new Checkbox component
    self.checkBox = addon.Checkbox:new(self.frame, self.frame:GetWidth() + checkboxX - 10, -5, 20)
    
    -- Set initial state
    self.checkBox:SetCheckColor(
        addon.Styles.Colors.TextPrimary.r,
        addon.Styles.Colors.TextPrimary.g,
        addon.Styles.Colors.TextPrimary.b
    )
    
    self.checkBox:SetBorderColor(
        addon.Styles.Colors.Border.r,
        addon.Styles.Colors.Border.g,
        addon.Styles.Colors.Border.b
    )
    
    -- Callback
    self.checkBox.onStateChanged = function(state)
        if state == addon.Checkbox.STATE_CHECKED then
            self.isChecked = true
        else
            self.isChecked = false
        end
        
        addon.log.debug("Character row checkbox toggled: %s = %s", 
            self:GetDisplayName(), tostring(self.isChecked))
    end
    
    self:UpdateCheckBoxAppearance()
end

function CharacterRow:UpdateCheckBoxAppearance()
    if not self.checkBox then
        return
    end
    
    if self.isInGroup then
        -- Green checkmark for already in group (not clickable)
        self.checkBox:SetAlreadyInGroup()
    elseif self.isChecked then
        -- Normal checkmark (re-enable after having been marked as in group)
        self.checkBox.enabled = true
        self.checkBox:SetState(addon.Checkbox.STATE_CHECKED)
    else
        -- Empty checkbox
        self.checkBox.enabled = true
        self.checkBox:SetState(addon.Checkbox.STATE_UNCHECKED)
    end
end

-- ============================================================================
-- Checkbox State
-- ============================================================================

function CharacterRow:ToggleChecked()
    if self.isInGroup then
        return  -- Can't toggle if already in group
    end
    
    self.isChecked = not self.isChecked
    self:UpdateCheckBoxAppearance()
    
    addon.log.debug("Character row checked: %s = %s", self:GetDisplayName(), tostring(self.isChecked))
end

function CharacterRow:SetChecked(checked)
    if self.isInGroup then
        return
    end
    
    self.isChecked = checked or false
    self:UpdateCheckBoxAppearance()
end

function CharacterRow:IsChecked()
    return self.isChecked and not self.isInGroup
end

function CharacterRow:SetInGroup(inGroup)
    self.isInGroup = inGroup or false
    self:UpdateCheckBoxAppearance()
    
    if inGroup then
        addon.log.debug("Character marked as in group: %s", self:GetDisplayName())
    end
end

function CharacterRow:IsInGroup()
    return self.isInGroup
end

-- ============================================================================
-- Data Updates
-- ============================================================================

function CharacterRow:UpdateZone(zoneName)
    if self.zoneText then
        self.zoneText:SetText(zoneName or "Unknown")
    end
end

function CharacterRow:UpdateData(memberData)
    self.memberData = memberData
    
    if self.nameText then
        self.nameText:SetText(self:GetDisplayName())
    end
    
    if self.classText and memberData.class then
        self.classText:SetText(memberData.class)
    end
end

function CharacterRow:GetMemberData()
    return self.memberData
end

-- ============================================================================
-- Visibility
-- ============================================================================

function CharacterRow:Show()
    if self.frame then
        self.frame:Show()
    end
end

function CharacterRow:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function CharacterRow:IsShown()
    return self.frame and self.frame:IsShown() or false
end

-- ============================================================================
-- Sizing
-- ============================================================================

function CharacterRow:GetHeight()
    return self.height
end

-- ============================================================================
-- Export
-- ============================================================================

addon.CharacterRow = CharacterRow
addon.core.CharacterRow = CharacterRow

addon.log.debug("Character row component loaded")

return CharacterRow
