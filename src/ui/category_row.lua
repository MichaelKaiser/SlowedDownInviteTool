-- SlowedDownInviteTool - Category Row Component
-- Rows for categories (Angemeldet/Bank/Später) with role sub-categories

local addonName, addon = ...

-- ============================================================================
-- Category Row Class
-- ============================================================================

local CategoryRow = {}
CategoryRow.__index = CategoryRow

local ROLE_ICON_KEYS = { Tank = "Tank", Heiler = "Heal", DD = "DD" }

function CategoryRow:new(parent, categoryName, roleType)
    local self = setmetatable({}, CategoryRow)
    
    self.parent = parent
    self.categoryName = categoryName  -- "Angemeldet", "Bank", "Später"
    self.roleType = roleType          -- "Tank", "Heiler", "DD"
    self.frame = nil
    self.headerFrame = nil
    self.expandButton = nil
    self.labelText = nil
    self.countText = nil
    
    -- State
    self.isExpanded = true  -- Default expanded
    self.memberCount = 0
    self.height = addon.Styles.GetMetrics().heading
    
    -- Children
    self.children = {}  -- Character rows
    
    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function CategoryRow:CreateFrame(yOffset)
    -- Create main frame for category row
    self.frame = CreateFrame("Frame", nil, self.parent, "BackdropTemplate")
    self.frame:SetSize(self.parent:GetWidth(), self.height)
    self.frame:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, yOffset)
    self.frame:EnableMouse(true)
    
    -- Background
    self.frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    self.frame:SetBackdropColor(
        addon.Styles.Colors.BackgroundLight.r,
        addon.Styles.Colors.BackgroundLight.g,
        addon.Styles.Colors.BackgroundLight.b,
        addon.Styles.Colors.BackgroundLight.a
    )
    
    -- Hover effect
    self.frame:SetScript("OnEnter", function()
        self.frame:SetBackdropColor(
            addon.Styles.Colors.Accent.r,
            addon.Styles.Colors.Accent.g,
            addon.Styles.Colors.Accent.b,
            addon.Styles.Colors.Accent.a
        )
    end)
    
    self.frame:SetScript("OnLeave", function()
        self.frame:SetBackdropColor(
            addon.Styles.Colors.BackgroundLight.r,
            addon.Styles.Colors.BackgroundLight.g,
            addon.Styles.Colors.BackgroundLight.b,
            addon.Styles.Colors.BackgroundLight.a
        )
    end)
    
    return self.frame
end

-- ============================================================================
-- Header Content Creation
-- ============================================================================

-- Re-reads the font dependent sizes; called by the owning table before every layout pass.
function CategoryRow:UpdateMetrics()
    local metrics = addon.Styles.GetMetrics()
    self.height = metrics.heading
    
    if self.frame then
        self.frame:SetHeight(self.height)
    end
    if self.roleIcon then
        self.roleIcon:SetSize(metrics.icon, metrics.icon)
    end
end

function CategoryRow:CreateHeader()
    local Colors = addon.Styles.Colors
    
    -- Expand/Collapse Button ("+")
    self.expandButton = self:CreateExpandButton()
    self.expandButton:SetPoint("LEFT", self.frame, "LEFT", 12, 0)
    
    -- Role icon
    local iconPath = self:GetRoleIconPath()
    local labelAnchor = self.expandButton
    if iconPath then
        self.roleIcon = self.frame:CreateTexture(nil, "ARTWORK")
        self.roleIcon:SetSize(addon.Styles.GetMetrics().icon, addon.Styles.GetMetrics().icon)
        self.roleIcon:SetPoint("LEFT", self.expandButton, "RIGHT", 6, 0)
        self.roleIcon:SetTexture(iconPath)
        labelAnchor = self.roleIcon
    end
    
    -- Category Label (e.g., "Tank" or "Heiler"); the role is identified by the icon, so the text stays neutral
    self.labelText = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontHighlight")
    self.labelText:SetPoint("LEFT", labelAnchor, "RIGHT", 6, 0)
    self.labelText:SetText(self:GetDisplayLabel())
    self.labelText:SetTextColor(Colors.TextPrimary.r, Colors.TextPrimary.g, Colors.TextPrimary.b, Colors.TextPrimary.a)
    
    -- Member Count
    self.countText = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontHighlight")
    self.countText:SetPoint("RIGHT", self.frame, "RIGHT", -16, 0)
    self.countText:SetText(string.format("(%d)", self.memberCount))
    self.countText:SetTextColor(Colors.TextSecondary.r, Colors.TextSecondary.g, Colors.TextSecondary.b, Colors.TextSecondary.a)
    
    -- Separator line at bottom
    local separator = self.frame:CreateLine()
    separator:SetStartPoint("TOPLEFT", self.frame, "BOTTOMLEFT", 0, 0)
    separator:SetEndPoint("TOPRIGHT", self.frame, "BOTTOMRIGHT", 0, 0)
    separator:SetThickness(1)
    separator:SetColorTexture(Colors.Border.r, Colors.Border.g, Colors.Border.b, Colors.Border.a)
    
    addon.log.debug("Header created for category: %s - %s", self.categoryName, self.roleType)
end

function CategoryRow:CreateExpandButton()
    local button = CreateFrame("Button", nil, self.frame, "BackdropTemplate")
    button:SetSize(16, 16)
    button:EnableMouse(true)
    
    -- Background
    button:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    button:SetBackdropColor(0, 0, 0, 0)  -- Transparent
    
    -- Text "+"
    local text = button:CreateFontString(nil, "ARTWORK", "SDIT_FontHighlight")
    text:SetPoint("CENTER", button, "CENTER")
    text:SetText(self.isExpanded and "-" or "+")
    text:SetTextColor(
        addon.Styles.Colors.TextPrimary.r,
        addon.Styles.Colors.TextPrimary.g,
        addon.Styles.Colors.TextPrimary.b,
        addon.Styles.Colors.TextPrimary.a
    )
    
    self.expandButtonText = text
    
    -- Click handler
    button:SetScript("OnClick", function()
        self:ToggleExpand()
    end)
    
    -- Hover effect
    button:SetScript("OnEnter", function()
        text:SetTextColor(
            addon.Styles.Colors.Accent.r,
            addon.Styles.Colors.Accent.g,
            addon.Styles.Colors.Accent.b,
            addon.Styles.Colors.Accent.a
        )
    end)
    
    button:SetScript("OnLeave", function()
        text:SetTextColor(
            addon.Styles.Colors.TextPrimary.r,
            addon.Styles.Colors.TextPrimary.g,
            addon.Styles.Colors.TextPrimary.b,
            addon.Styles.Colors.TextPrimary.a
        )
    end)
    
    return button
end

-- ============================================================================
-- Display Helpers
-- ============================================================================

function CategoryRow:GetDisplayLabel()
    -- German labels for roles
    local roleLabels = {
        Tank = "Tank",
        Heiler = "Heiler",
        DD = "DD",
    }
    return roleLabels[self.roleType] or self.roleType
end

function CategoryRow:GetRoleIconPath()
    local iconHandler = addon.IconHandler
    if not iconHandler or not iconHandler.GetRoleIcon then
        return nil
    end
    return iconHandler.GetRoleIcon(ROLE_ICON_KEYS[self.roleType])
end

-- ============================================================================
-- Expand/Collapse
-- ============================================================================

-- The parent of a row is a plain frame, so the owning container registers onToggled.
function CategoryRow:NotifyToggled()
    if self.onToggled then
        self.onToggled(self)
    end
end

function CategoryRow:ToggleExpand()
    if self.isExpanded then
        self:Collapse()
    else
        self:Expand()
    end
end

function CategoryRow:Expand()
    if self.isExpanded then
        return
    end
    
    self.isExpanded = true
    
    -- Update expand button text
    if self.expandButtonText then
        self.expandButtonText:SetText("-")
    end
    
    -- Show all children
    for _, child in ipairs(self.children) do
        if child.frame then
            child.frame:Show()
        end
    end
    
    -- Notify owner to recalculate layout
    self:NotifyToggled()
    
    addon.log.debug("Category expanded: %s - %s", self.categoryName, self.roleType)
end

function CategoryRow:Collapse()
    if not self.isExpanded then
        return
    end
    
    self.isExpanded = false
    
    -- Update expand button text
    if self.expandButtonText then
        self.expandButtonText:SetText("+")
    end
    
    -- Hide all children
    for _, child in ipairs(self.children) do
        if child.frame then
            child.frame:Hide()
        end
    end
    
    -- Notify owner to recalculate layout
    self:NotifyToggled()
    
    addon.log.debug("Category collapsed: %s - %s", self.categoryName, self.roleType)
end

-- ============================================================================
-- Child Management
-- ============================================================================

function CategoryRow:AddChild(characterRow)
    if not characterRow then
        return false
    end
    
    table.insert(self.children, characterRow)
    self.memberCount = #self.children
    self:UpdateMemberCount()
    
    return true
end

function CategoryRow:RemoveChild(characterRow)
    for idx, child in ipairs(self.children) do
        if child == characterRow then
            table.remove(self.children, idx)
            child:Hide()
            self.memberCount = #self.children
            self:UpdateMemberCount()
            return true
        end
    end
    return false
end

function CategoryRow:ClearChildren()
    for _, child in ipairs(self.children) do
        child:Hide()
    end
    self.children = {}
    self.memberCount = 0
    self:UpdateMemberCount()
end

function CategoryRow:GetChildCount()
    return self.memberCount
end

function CategoryRow:GetHeight()
    -- Height of category row itself
    local height = self.height
    
    -- Add height of expanded children
    if self.isExpanded then
        for _, child in ipairs(self.children) do
            if child.frame and child.frame:IsShown() then
                height = height + child.height
            end
        end
    end
    
    return height
end

-- ============================================================================
-- Display Updates
-- ============================================================================

function CategoryRow:UpdateMemberCount()
    if self.countText then
        self.countText:SetText(string.format("(%d)", self.memberCount))
    end
end

function CategoryRow:SetExpanded(isExpanded)
    if isExpanded then
        self:Expand()
    else
        self:Collapse()
    end
end

function CategoryRow:IsExpanded()
    return self.isExpanded
end

-- ============================================================================
-- Visibility
-- ============================================================================

function CategoryRow:Show()
    if self.frame then
        self.frame:Show()
    end
end

function CategoryRow:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function CategoryRow:IsShown()
    return self.frame and self.frame:IsShown() or false
end

-- ============================================================================
-- Export
-- ============================================================================

addon.CategoryRow = CategoryRow
addon.core.CategoryRow = CategoryRow

addon.log.debug("Category row component loaded")

return CategoryRow
