-- SlowedDownInviteTool - Icon & Texture Handler
-- Manages game icons, textures, and visual assets

local addonName, addon = ...

-- ============================================================================
-- Icon Cache & Registry
-- ============================================================================

local IconCache = {}
local TextureCache = {}

-- ============================================================================
-- WoW Game Icons
-- ============================================================================

local WoWIcons = {
    -- Role icons
    Warrior = "Interface\\Icons\\ClassIcon_Warrior",
    Paladin = "Interface\\Icons\\ClassIcon_Paladin",
    Hunter = "Interface\\Icons\\ClassIcon_Hunter",
    Rogue = "Interface\\Icons\\ClassIcon_Rogue",
    Priest = "Interface\\Icons\\ClassIcon_Priest",
    DeathKnight = "Interface\\Icons\\ClassIcon_DeathKnight",
    Shaman = "Interface\\Icons\\ClassIcon_Shaman",
    Mage = "Interface\\Icons\\ClassIcon_Mage",
    Warlock = "Interface\\Icons\\ClassIcon_Warlock",
    Druid = "Interface\\Icons\\ClassIcon_Druid",
    
    -- Role-specific
    TankIcon = "Interface\\Icons\\Ability_Warrior_DefensiveStance",
    HealIcon = "Interface\\Icons\\Spell_Nature_Rejuvenation",
    DPSIcon = "Interface\\Icons\\Ability_Rogue_Shadowstrike",
    
    -- UI Icons
    CheckmarkIcon = "Interface\\Icons\\Misc_Checkbox_Check",
    CrossIcon = "Interface\\Icons\\UI_StopButton",
    ExpandIcon = "Interface\\Icons\\Ability_Rogue_Shadowstrike",
    CollapseIcon = "Interface\\Icons\\Ability_Rogue_FeignDeath",
    SettingsIcon = "Interface\\Icons\\Ability_Rogue_Tricks",
    
    -- Status icons
    OnlineIcon = "Interface\\Icons\\Misc_Checkpoint_Unused",
    OfflineIcon = "Interface\\Icons\\Misc_Checkpoint_Fail",
    BankIcon = "Interface\\Icons\\Inv_Misc_Bag_01",
    LateIcon = "Interface\\Icons\\Ability_Racial_Shadowmeld",
    
    -- Action icons
    ImportIcon = "Interface\\Icons\\Achievement_General_Stats",
    InviteIcon = "Interface\\Icons\\Achievement_General_Wins",
    SaveIcon = "Interface\\Icons\\Ability_Rogue_FeignDeath",
    CancelIcon = "Interface\\Icons\\UI_StopButton",
}

-- ============================================================================
-- Texture Definitions
-- ============================================================================

local Textures = {
    -- UI elements
    Button = "Interface\\Buttons\\WHITE8X8",
    Border = "Interface\\Buttons\\WHITE8X8",
    Background = "Interface\\DialogFrame\\UI-DialogBox-Background",
    
    -- Specialization textures (using default WoW textures)
    Highlight = "Interface\\Buttons\\WHITE8X8",
    Hover = "Interface\\Buttons\\UI-Listbox-Highlight",
    
    -- Status backgrounds
    Success = "Interface\\Buttons\\WHITE8X8",
    Warning = "Interface\\Buttons\\WHITE8X8",
    Error = "Interface\\Buttons\\WHITE8X8",
}

-- ============================================================================
-- Apply Icon Functions
-- ============================================================================

local function ApplyIconToButton(button, iconPath)
    if not button then
        return false
    end
    
    if not iconPath or iconPath == "" then
        return false
    end
    
    if button.Icon then
        button.Icon:SetTexture(iconPath)
        return true
    end
    
    button:SetNormalTexture(iconPath)
    button:SetHighlightTexture(iconPath)
    button:SetPushedTexture(iconPath)
    
    return true
end

local function CreateIconFrame(parent, iconPath, size)
    if not parent then
        return nil
    end
    
    size = size or 32
    
    local frame = CreateFrame("Button", nil, parent)
    frame:SetSize(size, size)
    
    if not frame.Icon then
        frame.Icon = frame:CreateTexture(nil, "ARTWORK")
        frame.Icon:SetAllPoints(frame)
    end
    
    if iconPath then
        frame.Icon:SetTexture(iconPath)
    end
    
    frame:EnableMouse(true)
    frame:RegisterForClicks("LeftButtonUp")
    
    return frame
end

local function GetRoleIcon(role)
    if role == "Tank" then
        return WoWIcons.TankIcon
    elseif role == "Heal" then
        return WoWIcons.HealIcon
    elseif role == "DPS" then
        return WoWIcons.DPSIcon
    end
    return nil
end

local function GetStatusIcon(status)
    if status == "active" then
        return WoWIcons.OnlineIcon
    elseif status == "bank" then
        return WoWIcons.BankIcon
    elseif status == "late" then
        return WoWIcons.LateIcon
    end
    return nil
end

local function GetClassIcon(className)
    return WoWIcons[className] or nil
end

-- ============================================================================
-- Icon Decoration Functions
-- ============================================================================

local function AddIconWithLabel(parent, iconPath, label, size)
    if not parent then
        return false
    end
    
    size = size or 24
    
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(size + 50, size)
    
    local icon = CreateFrame("Button", nil, container)
    icon:SetSize(size, size)
    icon:SetPoint("LEFT", container, "LEFT", 0, 0)
    
    if icon.Icon then
        icon.Icon:SetTexture(iconPath)
    else
        icon:SetNormalTexture(iconPath)
    end
    
    local labelText = container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    labelText:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    labelText:SetText(label)
    
    return container
end

local function CreateRoleIndicator(parent, role, size)
    if not parent then
        return nil
    end
    
    size = size or 16
    
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(frame)
    icon:SetTexture(GetRoleIcon(role))
    
    return frame
end

local function CreateStatusIndicator(parent, status, size)
    if not parent then
        return nil
    end
    
    size = size or 12
    
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(frame)
    icon:SetTexture(GetStatusIcon(status))
    
    return frame
end

-- ============================================================================
-- Texture Tint Helpers
-- ============================================================================

local function TintTexture(texture, colorTable)
    if not texture or not colorTable then
        return false
    end
    
    texture:SetVertexColor(colorTable.r, colorTable.g, colorTable.b, colorTable.a or 1.0)
    return true
end

local function CreateColoredTexture(parent, texturePath, color, size)
    if not parent then
        return nil
    end
    
    size = size or 32
    
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    
    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(frame)
    texture:SetTexture(texturePath)
    
    if color then
        TintTexture(texture, color)
    end
    
    return frame
end

-- ============================================================================
-- Cache Management
-- ============================================================================

local function CacheIcon(key, iconPath)
    if key and iconPath then
        IconCache[key] = iconPath
        return true
    end
    return false
end

local function GetCachedIcon(key)
    return IconCache[key]
end

local function ClearIconCache()
    IconCache = {}
    return true
end

local function CacheTexture(key, texturePath)
    if key and texturePath then
        TextureCache[key] = texturePath
        return true
    end
    return false
end

local function GetCachedTexture(key)
    return TextureCache[key]
end

local function ClearTextureCache()
    TextureCache = {}
    return true
end

-- ============================================================================
-- Batch Icon Application
-- ============================================================================

local function ApplyIconsToButtons(buttonTable, iconMap)
    if not buttonTable or not iconMap then
        return 0
    end
    
    local count = 0
    for name, button in pairs(buttonTable) do
        if iconMap[name] then
            if ApplyIconToButton(button, iconMap[name]) then
                count = count + 1
            end
        end
    end
    
    return count
end

local function GetIconDimensions(size)
    size = size or "normal"
    
    local dimensions = {
        small = 16,
        normal = 24,
        large = 32,
        xlarge = 48,
    }
    
    return dimensions[size] or dimensions.normal
end

-- ============================================================================
-- Export Icon Handler System
-- ============================================================================

addon.IconHandler = {
    -- WoW icons registry
    WoWIcons = WoWIcons,
    
    -- Texture definitions
    Textures = Textures,
    
    -- Apply icon functions
    ApplyIconToButton = ApplyIconToButton,
    CreateIconFrame = CreateIconFrame,
    GetRoleIcon = GetRoleIcon,
    GetStatusIcon = GetStatusIcon,
    GetClassIcon = GetClassIcon,
    
    -- Icon decoration
    AddIconWithLabel = AddIconWithLabel,
    CreateRoleIndicator = CreateRoleIndicator,
    CreateStatusIndicator = CreateStatusIndicator,
    
    -- Texture tinting
    TintTexture = TintTexture,
    CreateColoredTexture = CreateColoredTexture,
    
    -- Cache management
    CacheIcon = CacheIcon,
    GetCachedIcon = GetCachedIcon,
    ClearIconCache = ClearIconCache,
    CacheTexture = CacheTexture,
    GetCachedTexture = GetCachedTexture,
    ClearTextureCache = ClearTextureCache,
    
    -- Batch operations
    ApplyIconsToButtons = ApplyIconsToButtons,
    GetIconDimensions = GetIconDimensions,
}

addon.core.IconHandler = addon.IconHandler

addon.log.debug("Icon handler system loaded")

return addon.IconHandler
