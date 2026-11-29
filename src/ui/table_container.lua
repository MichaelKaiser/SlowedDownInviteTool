-- SlowedDownInviteTool - Table Container
-- Main table component with categories and scrolling

local addonName, addon = ...

-- ============================================================================
-- Table Container Class
-- ============================================================================

local TableContainer = {}
TableContainer.__index = TableContainer

function TableContainer:new(parent)
    local self = setmetatable({}, TableContainer)
    
    self.parent = parent
    self.frame = nil
    self.scrollFrame = nil
    self.contentFrame = nil
    self.scrollBar = nil
    
    -- Category structure: Angemeldet, Bank, Später
    -- Each with sub-categories: Tank, Heiler, DD
    self.categories = {}  -- {[categoryName] = {[roleType] = CategoryRow}}
    self.allRows = {}  -- Flat list of all rows for sizing
    
    -- Configuration
    self.width = 600
    self.height = 400
    self.showScrollBar = true
    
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
    
    -- Scroll frame for content
    self.scrollFrame = CreateFrame("ScrollFrame", nil, self.frame, "FauxScrollFrameTemplate")
    self.scrollFrame:SetSize(self.width - 20, self.height)
    self.scrollFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
    
    -- Content frame (inside scroll frame)
    self.contentFrame = CreateFrame("Frame", nil, self.scrollFrame)
    self.contentFrame:SetSize(self.width - 20, 1)  -- Height will be calculated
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
    
    -- Scroll bar
    if self.showScrollBar then
        self.scrollBar = CreateFrame("ScrollFrame", nil, self.frame, "FauxScrollFrameTemplate")
        self.scrollBar:SetPoint("TOPLEFT", self.scrollFrame, "TOPRIGHT", 0, 0)
    end
    
    addon.log.debug("Table container frame created")
    
    return self.frame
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
    self.allRows = {}
    
    -- Iterate through categories in order
    local categoryOrder = {"Angemeldet", "Bank", "Später"}
    
    for _, categoryName in ipairs(categoryOrder) do
        local category = self.categories[categoryName]
        if category then
            -- Render each role sub-category
            local roleOrder = {"Tank", "Heiler", "DD"}
            
            for _, roleType in ipairs(roleOrder) do
                local categoryRow = category[roleType]
                if categoryRow then
                    -- Create frame if not exists
                    if not categoryRow.frame then
                        categoryRow:CreateFrame(yOffset)
                        categoryRow:CreateHeader()
                    else
                        -- Update position
                        categoryRow.frame:SetPoint("TOPLEFT", self.contentFrame, "TOPLEFT", 0, yOffset)
                    end
                    
                    table.insert(self.allRows, categoryRow)
                    yOffset = yOffset - categoryRow.height
                    
                    -- Render children (character rows)
                    if categoryRow.isExpanded then
                        for _, childRow in ipairs(categoryRow.children) do
                            if not childRow.frame then
                                childRow:CreateFrame(yOffset)
                                childRow:CreateContent()
                            else
                                childRow.frame:SetPoint("TOPLEFT", self.contentFrame, "TOPLEFT", 0, yOffset)
                            end
                            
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
    categoryRow:AddChild(charRow)
    
    addon.log.debug("Member added: %s to %s/%s", 
        self:GetDisplayName(memberData), categoryName, roleType)
    
    return true
end

function TableContainer:ClearMembers()
    for categoryName, category in pairs(self.categories) do
        for roleType, categoryRow in pairs(category) do
            categoryRow:ClearChildren()
        end
    end
    
    addon.log.debug("All members cleared from table")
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
        self.scrollFrame:SetSize(width - 20, height)
        self.contentFrame:SetWidth(width - 20)
        self:RefreshLayout()
    end
end

function TableContainer:SetWidth(width)
    self.width = width
    if self.frame then
        self.frame:SetWidth(width)
        self.scrollFrame:SetWidth(width - 20)
        self.contentFrame:SetWidth(width - 20)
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
