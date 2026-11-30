-- SlowedDownInviteTool - Table Container
-- Main table component with categories and scrolling

local addonName, addon = ...

-- ============================================================================
-- Table Container Class
-- ============================================================================

local TableContainer = {}
TableContainer.__index = TableContainer

-- Space on the right reserved for the scroll bar of the scroll frame
local SCROLLBAR_INSET = 24

local CATEGORY_ORDER = {"Angemeldet", "Bank", "Später"}
local ROLE_ORDER = {"Tank", "Heiler", "DD"}
local CATEGORY_LABEL_KEYS = {
    Angemeldet = "CATEGORY_ACTIVE",
    Bank = "CATEGORY_BANK",
    ["Später"] = "CATEGORY_LATE",
}

function TableContainer:new(parent)
    local self = setmetatable({}, TableContainer)
    
    self.parent = parent
    self.frame = nil
    self.scrollFrame = nil
    self.contentFrame = nil
    
    -- Shared selection manager; character rows without a character use it to fill their dropdowns
    self.memberSelection = nil
    
    -- Category structure: Angemeldet, Bank, Später
    -- Each with sub-categories: Tank, Heiler, DD
    self.categories = {}  -- {[categoryName] = {[roleType] = CategoryRow}}
    self.sectionHeaders = {}  -- {[categoryName] = {frame, label, count}}
    self.allRows = {}  -- Flat list of all rows for sizing
    
    -- Configuration
    self.width = 600
    self.height = 400
    
    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function TableContainer:CreateFrame()
    -- Main table frame
    self.frame = CreateFrame("Frame", nil, self.parent)
    self.frame:SetSize(self.width, self.height)
    self.frame:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, 0)
    
    -- Scroll frame for content (its template provides the scroll bar and mouse wheel handling)
    self.scrollFrame = CreateFrame("ScrollFrame", nil, self.frame, "UIPanelScrollFrameTemplate")
    self.scrollFrame:SetSize(self.width - SCROLLBAR_INSET, self.height)
    self.scrollFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
    
    -- Content frame (inside scroll frame)
    self.contentFrame = CreateFrame("Frame", nil, self.scrollFrame)
    self.contentFrame:SetSize(self.width - SCROLLBAR_INSET, 1)  -- Height will be calculated
    self.scrollFrame:SetScrollChild(self.contentFrame)
    
    -- Rows created before the frames existed still need their parent
    for _, category in pairs(self.categories) do
        for _, categoryRow in pairs(category) do
            categoryRow.parent = self.contentFrame
            for _, charRow in ipairs(categoryRow.children) do
                charRow.parent = self.contentFrame
            end
        end
    end
    
    addon.log.debug("Table container frame created")
    
    return self.frame
end

-- ============================================================================
-- Section Headers (Angemeldet / Bank / Später)
-- ============================================================================

function TableContainer:GetSectionHeader(categoryName)
    local header = self.sectionHeaders[categoryName]
    if header then
        return header
    end
    
    local Colors = addon.Styles.Colors
    local frame = CreateFrame("Frame", nil, self.contentFrame, "BackdropTemplate")
    frame:SetSize(self.contentFrame:GetWidth(), addon.Styles.GetMetrics().section)
    frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    frame:SetBackdropColor(Colors.SectionHeader.r, Colors.SectionHeader.g, Colors.SectionHeader.b, Colors.SectionHeader.a)
    
    local label = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    label:SetPoint("LEFT", frame, "LEFT", 8, 0)
    label:SetText(addon.L[CATEGORY_LABEL_KEYS[categoryName]] or categoryName)
    label:SetTextColor(Colors.TextPrimary.r, Colors.TextPrimary.g, Colors.TextPrimary.b, Colors.TextPrimary.a)
    
    local count = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    count:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    count:SetTextColor(Colors.TextSecondary.r, Colors.TextSecondary.g, Colors.TextSecondary.b, Colors.TextSecondary.a)
    
    header = { frame = frame, label = label, count = count }
    self.sectionHeaders[categoryName] = header
    
    return header
end

function TableContainer:GetCategoryMemberCount(categoryName)
    local total = 0
    for _, categoryRow in pairs(self.categories[categoryName] or {}) do
        total = total + categoryRow:GetChildCount()
    end
    return total
end

-- ============================================================================
-- Category Management
-- ============================================================================

function TableContainer:CreateCategory(categoryName)
    if not categoryName then
        return nil
    end
    
    if self.categories[categoryName] then
        return self.categories[categoryName]
    end
    
    -- Create sub-categories for each role type
    local category = {
        Tank = addon.CategoryRow:new(self.contentFrame, categoryName, "Tank"),
        Heiler = addon.CategoryRow:new(self.contentFrame, categoryName, "Heiler"),
        DD = addon.CategoryRow:new(self.contentFrame, categoryName, "DD"),
    }
    
    local function onToggled()
        self:OnCategoryToggled()
    end
    
    for _, categoryRow in pairs(category) do
        categoryRow.onToggled = onToggled
    end
    
    self.categories[categoryName] = category
    
    addon.log.debug("Category created: %s", categoryName)
    
    return category
end

function TableContainer:InitializeDefaultCategories()
    -- Create the three main categories
    self:CreateCategory("Angemeldet")
    self:CreateCategory("Bank")
    self:CreateCategory("Später")
    
    addon.log.debug("Default categories initialized")
end

-- ============================================================================
-- Layout and Rendering
-- ============================================================================

function TableContainer:RefreshLayout()
    local yOffset = 0
    local rowWidth = self.contentFrame:GetWidth()
    local sectionHeight = addon.Styles.GetMetrics().section
    self.allRows = {}
    
    for _, categoryName in ipairs(CATEGORY_ORDER) do
        local category = self.categories[categoryName]
        if category then
            -- Main category header
            local header = self:GetSectionHeader(categoryName)
            header.frame:SetPoint("TOPLEFT", self.contentFrame, "TOPLEFT", 0, yOffset)
            header.frame:SetWidth(rowWidth)
            header.frame:SetHeight(sectionHeight)
            header.count:SetText(string.format("(%d)", self:GetCategoryMemberCount(categoryName)))
            yOffset = yOffset - sectionHeight
            
            -- Render each role sub-category
            for _, roleType in ipairs(ROLE_ORDER) do
                local categoryRow = category[roleType]
                if categoryRow then
                    categoryRow:UpdateMetrics()
                    
                    -- Create frame if not exists
                    if not categoryRow.frame then
                        categoryRow:CreateFrame(yOffset)
                        categoryRow:CreateHeader()
                    else
                        -- Update position
                        categoryRow.frame:SetPoint("TOPLEFT", self.contentFrame, "TOPLEFT", 0, yOffset)
                    end
                    categoryRow.frame:SetWidth(rowWidth)
                    
                    table.insert(self.allRows, categoryRow)
                    yOffset = yOffset - categoryRow.height
                    
                    -- Render children (character rows)
                    if categoryRow.isExpanded then
                        for _, childRow in ipairs(categoryRow.children) do
                            childRow:UpdateMetrics()
                            if not childRow.frame then
                                childRow:CreateFrame(yOffset)
                                childRow:CreateContent()
                            else
                                childRow.frame:SetPoint("TOPLEFT", self.contentFrame, "TOPLEFT", 0, yOffset)
                            end
                            childRow.frame:SetWidth(rowWidth)
                            
                            table.insert(self.allRows, childRow)
                            yOffset = yOffset - childRow.height
                        end
                    end
                end
            end
        end
    end
    
    -- Update content frame height
    local totalHeight = -yOffset
    self.contentFrame:SetHeight(math.max(totalHeight, self.height))
    
    addon.log.debug("Table layout refreshed: %d rows, height: %.0f", #self.allRows, totalHeight)
end

-- ============================================================================
-- Data Population
-- ============================================================================

function TableContainer:AddMember(memberData)
    if not memberData then
        return false
    end
    
    -- Determine which category and role
    local categoryName = self:GetCategoryForStatus(memberData.status)
    local roleType = self:GetRoleDisplayName(memberData.role)
    
    if not categoryName or not roleType then
        addon.log.warn("Cannot add member: invalid status/role")
        return false
    end
    
    -- Get or create category
    local category = self.categories[categoryName]
    if not category then
        category = self:CreateCategory(categoryName)
    end
    
    -- Get the category row for this role
    local categoryRow = category[roleType]
    if not categoryRow then
        addon.log.warn("Cannot find role category: %s", roleType)
        return false
    end
    
    -- Create character row
    local charRow = addon.CharacterRow:new(self.contentFrame, memberData)
    charRow.memberSelection = self.memberSelection
    charRow.onCheckedChanged = function()
        if self.onSelectionChanged then
            self.onSelectionChanged()
        end
    end
    categoryRow:AddChild(charRow)
    
    addon.log.debug("Member added: %s to %s/%s", 
        self:GetDisplayName(memberData), categoryName, roleType)
    
    return true
end

function TableContainer:ClearMembers()
    for categoryName, category in pairs(self.categories) do
        for roleType, categoryRow in pairs(category) do
            for _, charRow in ipairs(categoryRow.children) do
                if charRow.dropdown and self.memberSelection then
                    self.memberSelection:UnregisterDropdown(charRow.memberData)
                end
            end
            categoryRow:ClearChildren()
        end
    end
    
    addon.log.debug("All members cleared from table")
end

-- Shows the characters already stored in the selection manager in the dropdown buttons.
function TableContainer:ShowRestoredSelections()
    if not self.memberSelection then
        return
    end
    
    for _, category in pairs(self.categories) do
        for _, categoryRow in pairs(category) do
            for _, charRow in ipairs(categoryRow.children) do
                local selected = charRow.dropdown and self.memberSelection:GetMemberSelection(charRow.memberData)
                if selected then
                    charRow.dropdown.buttonText:SetText(selected)
                end
            end
        end
    end
end

function TableContainer:RefreshMemberStatuses()
    local memberSelection = self.memberSelection
    if not memberSelection then
        return
    end

    local groupAPI = memberSelection.groupAPI
    if groupAPI then
        groupAPI:RefreshGroupStatus()
    end

    for _, category in pairs(self.categories) do
        for _, categoryRow in pairs(category) do
            for _, charRow in ipairs(categoryRow.children) do
                local memberData = charRow:GetMemberData()
                local characterName = memberSelection:ResolveFinalCharacterName(memberData)
                local isInGroup = groupAPI and characterName
                    and groupAPI:IsCharacterInGroup(characterName) or false

                if charRow:IsInGroup() ~= isInGroup then
                    charRow:SetInGroup(isInGroup)
                end
                charRow:UpdateZone(charRow:GetZoneInfo())
            end
        end
    end
end

function TableContainer:Clear()
    -- Alias for ClearMembers()
    return self:ClearMembers()
end

-- ============================================================================
-- Helper Functions
-- ============================================================================

function TableContainer:GetCategoryForStatus(status)
    -- Map member status to category name
    if status == "active" then
        return "Angemeldet"
    elseif status == "bank" then
        return "Bank"
    elseif status == "late" then
        return "Später"
    end
    return nil
end

function TableContainer:GetRoleDisplayName(role)
    -- Map role to display name
    if role == "Tank" then
        return "Tank"
    elseif role == "Heal" then
        return "Heiler"
    elseif role == "DD" or role == "DPS" then
        return "DD"
    end
    return nil
end

function TableContainer:GetDisplayName(memberData)
    if memberData.char and memberData.char ~= "" then
        return memberData.char
    elseif memberData.discord and memberData.discord.name then
        return memberData.discord.name
    end
    return "Unknown"
end

-- ============================================================================
-- Query Functions
-- ============================================================================

function TableContainer:GetMemberCount()
    local count = 0
    
    for categoryName, category in pairs(self.categories) do
        for roleType, categoryRow in pairs(category) do
            count = count + categoryRow:GetChildCount()
        end
    end
    
    return count
end

function TableContainer:HasCheckedMembers()
    for _, category in pairs(self.categories) do
        for _, categoryRow in pairs(category) do
            for _, charRow in ipairs(categoryRow.children) do
                if charRow:IsChecked() then
                    return true
                end
            end
        end
    end
    
    return false
end

function TableContainer:GetCheckedMembers()
    local checked = {}
    
    for categoryName, category in pairs(self.categories) do
        for roleType, categoryRow in pairs(category) do
            for _, charRow in ipairs(categoryRow.children) do
                if charRow:IsChecked() then
                    table.insert(checked, charRow:GetMemberData())
                end
            end
        end
    end
    
    return checked
end

function TableContainer:SetCategoryExpanded(categoryName, roleType, isExpanded)
    if not self.categories[categoryName] then
        return false
    end
    
    local category = self.categories[categoryName]
    local categoryRow = category[roleType]
    
    if categoryRow then
        categoryRow:SetExpanded(isExpanded)
        return true
    end
    
    return false
end

-- ============================================================================
-- Callbacks
-- ============================================================================

function TableContainer:OnCategoryToggled()
    -- Called when a category is expanded/collapsed
    if self.contentFrame then
        self:RefreshLayout()
    end
end

-- ============================================================================
-- Visibility
-- ============================================================================

function TableContainer:Show()
    if self.frame then
        self.frame:Show()
    end
end

function TableContainer:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function TableContainer:IsShown()
    return self.frame and self.frame:IsShown() or false
end

-- ============================================================================
-- Sizing
-- ============================================================================

function TableContainer:SetSize(width, height)
    self.width = width
    self.height = height
    
    if self.frame then
        self.frame:SetSize(width, height)
        self.scrollFrame:SetSize(width - SCROLLBAR_INSET, height)
        self.contentFrame:SetWidth(width - SCROLLBAR_INSET)
        self:RefreshLayout()
    end
end

function TableContainer:SetWidth(width)
    self.width = width
    if self.frame then
        self.frame:SetWidth(width)
        self.scrollFrame:SetWidth(width - SCROLLBAR_INSET)
        self.contentFrame:SetWidth(width - SCROLLBAR_INSET)
        self:RefreshLayout()
    end
end

function TableContainer:SetHeight(height)
    self.height = height
    if self.frame then
        self.frame:SetHeight(height)
        self.scrollFrame:SetHeight(height)
        self:RefreshLayout()
    end
end

-- ============================================================================
-- Export
-- ============================================================================

addon.TableContainer = TableContainer
addon.core.TableContainer = TableContainer

addon.log.debug("Table container component loaded")

return TableContainer
