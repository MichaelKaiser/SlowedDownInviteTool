-- SlowedDownInviteTool - Character Row Component
-- Individual member row with character info, zone, and checkbox

local addonName, addon = ...

-- ============================================================================
-- Character Row Class
-- ============================================================================

local CharacterRow = {}
CharacterRow.__index = CharacterRow

-- Column layout (x offsets are derived from these widths)
local NAME_WIDTH = 130
local CLASS_WIDTH = 80
local DROPDOWN_WIDTH = 200
local ZONE_WIDTH = 90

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
    self.dropdown = nil
    self.memberSelection = nil  -- Set by the owning table; needed for the character dropdown
    
    -- State
    self.isChecked = memberData.isOnline ~= false  -- Default checked unless the source marks this character offline
    self.isInGroup = false  -- Green checkmark if already in group
    self.height = addon.Styles.GetMetrics().row
    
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

-- Re-reads the font dependent sizes; called by the owning table before every layout pass.
function CharacterRow:UpdateMetrics()
    local metrics = addon.Styles.GetMetrics()
    self.height = metrics.row
    
    if self.frame then
        self.frame:SetHeight(self.height)
    end
    if self.dropdown then
        self.dropdown:SetHeight(metrics.control)
    end
    if self.checkBox then
        self.checkBox:SetSize(metrics.checkbox)
    end
end

function CharacterRow:CreateContent()
    local startX = 24  -- Left padding
    
    -- Character/Discord Name
    self.nameText = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.nameText:SetPoint("LEFT", self.frame, "LEFT", startX, 0)
    self.nameText:SetWidth(NAME_WIDTH)
    self.nameText:SetJustifyH("LEFT")
    self.nameText:SetWordWrap(false)
    
    local displayName = self:GetDisplayName()
    self.nameText:SetText(displayName)
    
    -- Apply text color
    addon.Styles.ApplyTextStyle(self.nameText, "normal")
    
    -- Class info (optional)
    if self.memberData.class then
        self.classText = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
        self.classText:SetPoint("LEFT", self.frame, "LEFT", startX + NAME_WIDTH + 8, 0)
        self.classText:SetWidth(CLASS_WIDTH)
        self.classText:SetJustifyH("LEFT")
        self.classText:SetWordWrap(false)
        self.classText:SetText(self.memberData.class)
    end
    self:ApplyClassColors()
    
    -- Checkbox (right side)
    self:CreateCheckBox()
    
    -- Zone: left aligned in the column that holds the dropdowns. Rows with a dropdown show the zone
    -- of the picked character to the right of it, because the column itself is taken.
    local hasDropdown = not self:HasCharacterName() and self.memberSelection and addon.Dropdown
    local zoneX = startX + NAME_WIDTH + 8 + CLASS_WIDTH + 8
    if hasDropdown then
        zoneX = zoneX + DROPDOWN_WIDTH + 8
    end
    self.zoneText = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.zoneText:SetPoint("LEFT", self.frame, "LEFT", zoneX, 0)
    self.zoneText:SetWidth(hasDropdown and ZONE_WIDTH or DROPDOWN_WIDTH)
    self.zoneText:SetJustifyH("LEFT")
    self.zoneText:SetWordWrap(false)
    self.zoneText:SetText(self:GetZoneInfo())
    addon.Styles.ApplyTextStyle(self.zoneText, "secondary")
    
    -- Members without a character name pick one from the online guild members
    if hasDropdown then
        self:CreateDropdown()
    end
end

function CharacterRow:HasCharacterName()
    return self.memberData.char ~= nil and self.memberData.char ~= ""
end

function CharacterRow:CreateDropdown()
    local dropdown = addon.Dropdown:new(self.frame, {})
    dropdown.width = DROPDOWN_WIDTH
    dropdown.height = addon.Styles.GetMetrics().control
    dropdown:CreateFrame()
    dropdown.frame:ClearAllPoints()
    dropdown.frame:SetPoint("LEFT", self.frame, "LEFT", 24 + NAME_WIDTH + 8 + CLASS_WIDTH + 8, 0)
    
    self.memberSelection:RegisterDropdown(self.memberData, dropdown)
    
    -- Guild roster data changes while the window is open, so refresh whenever the list is opened
    dropdown.onBeforeOpen = function()
        self.memberSelection:UpdateDropdownOptions(self.memberData)
    end
    
    self.dropdown = dropdown
    
    return dropdown
end

-- A character name and its class are shown in the class color; members known only by their
-- Discord name or with an unknown class keep the neutral text colors. Without a class from the
-- import the guild roster tells it.
function CharacterRow:ApplyClassColors()
    local classColor = addon.Styles.GetClassColor(self.memberData.class, self.memberData.classFile)
    if not classColor and self:HasCharacterName() and addon.GuildMemberAPI then
        classColor = addon.Styles.GetClassColor(nil, addon.GuildMemberAPI.GetClassToken(self.memberData.char))
    end
    
    if self.nameText then
        if classColor and self:HasCharacterName() then
            self.nameText:SetTextColor(classColor.r, classColor.g, classColor.b, 1.0)
        else
            addon.Styles.ApplyTextStyle(self.nameText, "normal")
        end
    end
    
    if self.classText then
        if classColor then
            self.classText:SetTextColor(classColor.r, classColor.g, classColor.b, 1.0)
        else
            self.classText:SetTextColor(0.7, 0.7, 0.75, 1.0)
        end
    end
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

-- Empty while the zone is unknown; no zone is better than a made-up status
function CharacterRow:GetZoneInfo()
    local zone = self.memberSelection and self.memberSelection.ResolveCharacterZone
        and self.memberSelection:ResolveCharacterZone(self.memberData)
    return zone or ""
end

-- ============================================================================
-- Checkbox Creation
-- ============================================================================

function CharacterRow:CreateCheckBox()
    -- Create checkbox using new Checkbox component, anchored to the right edge of the row
    self.checkBox = addon.Checkbox:new(self.frame, 0, 0, addon.Styles.GetMetrics().checkbox)
    self.checkBox.frame:ClearAllPoints()
    self.checkBox.frame:SetPoint("RIGHT", self.frame, "RIGHT", -12, 0)
    
    -- Set initial state (yellow so a selection is easy to spot)
    self.checkBox:SetCheckColor(
        addon.Styles.Colors.Selected.r,
        addon.Styles.Colors.Selected.g,
        addon.Styles.Colors.Selected.b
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
        self:NotifyCheckedChanged()
    end
    
    self:UpdateCheckBoxAppearance()
end

-- The owning table registers onCheckedChanged to follow the selection (e.g. to light up the invite button).
function CharacterRow:NotifyCheckedChanged()
    if self.onCheckedChanged then
        self.onCheckedChanged(self)
    end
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
    self:NotifyCheckedChanged()
    
    addon.log.debug("Character row checked: %s = %s", self:GetDisplayName(), tostring(self.isChecked))
end

function CharacterRow:SetChecked(checked)
    if self.isInGroup then
        return
    end
    
    self.isChecked = checked or false
    self:UpdateCheckBoxAppearance()
    self:NotifyCheckedChanged()
end

function CharacterRow:IsChecked()
    return self.isChecked and not self.isInGroup
end

function CharacterRow:SetInGroup(inGroup)
    self.isInGroup = inGroup or false
    self:UpdateCheckBoxAppearance()
    self:NotifyCheckedChanged()
    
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
        self.zoneText:SetText(zoneName or "")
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
    
    self:ApplyClassColors()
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
