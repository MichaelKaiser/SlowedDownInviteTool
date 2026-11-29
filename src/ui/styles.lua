-- SlowedDownInviteTool - UI Styling System
-- EllesmereUI-inspired design theme and color palette

local addonName, addon = ...

-- ============================================================================
-- Color Palette (EllesmereUI-inspired)
-- ============================================================================

local Colors = {
    -- Primary backgrounds
    Background = {r = 0.08, g = 0.08, b = 0.1, a = 0.95},
    BackgroundLight = {r = 0.12, g = 0.12, b = 0.15, a = 0.9},
    BackgroundDark = {r = 0.05, g = 0.05, b = 0.07, a = 1.0},
    
    -- Accents
    Accent = {r = 0.3, g = 0.3, b = 0.35, a = 0.8},
    AccentLight = {r = 0.5, g = 0.5, b = 0.6, a = 0.3},
    AccentDark = {r = 0.15, g = 0.15, b = 0.18, a = 1.0},
    
    -- Text colors
    TextPrimary = {r = 0.95, g = 0.95, b = 1.0, a = 1.0},
    TextSecondary = {r = 0.7, g = 0.7, b = 0.75, a = 1.0},
    TextDisabled = {r = 0.5, g = 0.5, b = 0.55, a = 0.6},
    
    -- Status colors
    Success = {r = 0.3, g = 0.8, b = 0.3, a = 1.0},
    Warning = {r = 1.0, g = 0.8, b = 0.2, a = 1.0},
    Error = {r = 0.9, g = 0.3, b = 0.3, a = 1.0},
    Info = {r = 0.3, g = 0.7, b = 1.0, a = 1.0},
    
    -- Border colors
    Border = {r = 0.3, g = 0.3, b = 0.35, a = 0.8},
    BorderLight = {r = 0.5, g = 0.5, b = 0.55, a = 0.5},
    BorderDark = {r = 0.1, g = 0.1, b = 0.12, a = 1.0},
    
    -- Role colors
    Tank = {r = 0.3, g = 0.5, b = 0.9, a = 1.0},
    Heal = {r = 0.3, g = 0.8, b = 0.3, a = 1.0},
    DPS = {r = 1.0, g = 0.5, b = 0.3, a = 1.0},
    
    -- Status colors
    Active = {r = 0.3, g = 0.8, b = 0.3, a = 1.0},
    Bank = {r = 0.7, g = 0.7, b = 0.3, a = 1.0},
    Late = {r = 1.0, g = 0.6, b = 0.2, a = 1.0},
}

-- ============================================================================
-- Dimension Constants
-- ============================================================================

local Dimensions = {
    -- Window
    WindowMinWidth = 400,
    WindowMinHeight = 300,
    WindowDefaultWidth = 600,
    WindowDefaultHeight = 400,
    WindowMaxWidth = 1000,
    WindowMaxHeight = 800,
    
    -- Header
    HeaderHeight = 32,
    HeaderPaddingX = 8,
    HeaderPaddingY = 6,
    
    -- Buttons
    ButtonHeight = 24,
    ButtonWidth = 24,
    ButtonSmallHeight = 20,
    ButtonSmallWidth = 20,
    ButtonPaddingX = 4,
    ButtonPaddingY = 2,
    
    -- Border
    BorderWidth = 2,
    BorderSmall = 1,
    CornerRadius = 4,
    
    -- Spacing
    PaddingLarge = 16,
    PaddingMedium = 8,
    PaddingSmall = 4,
    
    -- Row height
    RowHeight = 28,
    RowHeadingHeight = 32,
    
    -- Font sizes
    FontSizeSmall = 10,
    FontSizeNormal = 12,
    FontSizeLarge = 14,
    
    -- Scroll
    ScrollbarWidth = 16,
    ScrollThumbMinHeight = 20,
}

-- ============================================================================
-- Font Definitions
-- ============================================================================

local Fonts = {
    -- Standard fonts
    Normal = {
        face = "Fonts\\FRIZQT__.TTF",
        size = 11,
        flags = "OUTLINE",
    },
    
    Header = {
        face = "Fonts\\FRIZQT__.TTF",
        size = 14,
        flags = "OUTLINE",
    },
    
    Small = {
        face = "Fonts\\FRIZQT__.TTF",
        size = 9,
        flags = "OUTLINE",
    },
    
    Large = {
        face = "Fonts\\FRIZQT__.TTF",
        size = 13,
        flags = "OUTLINE",
    },
    
    Monospace = {
        face = "Fonts\\COURIER.TTF",
        size = 10,
        flags = "OUTLINE",
    },
}

-- ============================================================================
-- Backdrop Definitions
-- ============================================================================

local Backdrops = {
    -- Standard window backdrop
    Window = {
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 16,
        insets = {left = 4, right = 4, top = 4, bottom = 4}
    },
    
    -- Minimal backdrop (just border)
    Minimal = {
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 1,
        edgeSize = 1,
        insets = {left = 1, right = 1, top = 1, bottom = 1}
    },
    
    -- Button backdrop
    Button = {
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 1,
        edgeSize = 1,
    },
}

-- ============================================================================
-- Apply Style Functions
-- ============================================================================

local function ApplyWindowStyle(frame)
    if not frame then
        return false
    end
    
    frame:SetBackdrop(Backdrops.Window)
    frame:SetBackdropColor(Colors.Background.r, Colors.Background.g, Colors.Background.b, Colors.Background.a)
    frame:SetBackdropBorderColor(Colors.Border.r, Colors.Border.g, Colors.Border.b, Colors.Border.a)
    
    return true
end

local function ApplyHeaderStyle(frame)
    if not frame then
        return false
    end
    
    frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    frame:SetBackdropColor(Colors.AccentDark.r, Colors.AccentDark.g, Colors.AccentDark.b, Colors.AccentDark.a)
    
    return true
end

local function ApplyButtonStyle(button, style)
    style = style or "default"
    
    if not button then
        return false
    end
    
    button:SetBackdrop(Backdrops.Button)
    button:SetBackdropColor(Colors.Accent.r, Colors.Accent.g, Colors.Accent.b, Colors.Accent.a)
    button:SetBackdropBorderColor(Colors.Border.r, Colors.Border.g, Colors.Border.b, Colors.Border.a)
    
    -- Hover effect
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    button:GetHighlightTexture():SetVertexColor(Colors.AccentLight.r, Colors.AccentLight.g, Colors.AccentLight.b, Colors.AccentLight.a)
    
    -- Normal text color
    if button:GetFontString() then
        button:GetFontString():SetTextColor(Colors.TextPrimary.r, Colors.TextPrimary.g, Colors.TextPrimary.b, Colors.TextPrimary.a)
    end
    
    return true
end

local function ApplyTextStyle(textObject, style)
    style = style or "normal"
    
    if not textObject then
        return false
    end
    
    if style == "normal" then
        textObject:SetTextColor(Colors.TextPrimary.r, Colors.TextPrimary.g, Colors.TextPrimary.b, Colors.TextPrimary.a)
    elseif style == "secondary" then
        textObject:SetTextColor(Colors.TextSecondary.r, Colors.TextSecondary.g, Colors.TextSecondary.b, Colors.TextSecondary.a)
    elseif style == "disabled" then
        textObject:SetTextColor(Colors.TextDisabled.r, Colors.TextDisabled.g, Colors.TextDisabled.b, Colors.TextDisabled.a)
    elseif style == "success" then
        textObject:SetTextColor(Colors.Success.r, Colors.Success.g, Colors.Success.b, Colors.Success.a)
    elseif style == "warning" then
        textObject:SetTextColor(Colors.Warning.r, Colors.Warning.g, Colors.Warning.b, Colors.Warning.a)
    elseif style == "error" then
        textObject:SetTextColor(Colors.Error.r, Colors.Error.g, Colors.Error.b, Colors.Error.a)
    end
    
    return true
end

local function ApplyRoleColor(textObject, role)
    if not textObject then
        return false
    end
    
    if role == "Tank" then
        textObject:SetTextColor(Colors.Tank.r, Colors.Tank.g, Colors.Tank.b, Colors.Tank.a)
    elseif role == "Heal" then
        textObject:SetTextColor(Colors.Heal.r, Colors.Heal.g, Colors.Heal.b, Colors.Heal.a)
    elseif role == "DPS" then
        textObject:SetTextColor(Colors.DPS.r, Colors.DPS.g, Colors.DPS.b, Colors.DPS.a)
    end
    
    return true
end

local function ApplyStatusColor(textObject, status)
    if not textObject then
        return false
    end
    
    if status == "active" then
        textObject:SetTextColor(Colors.Active.r, Colors.Active.g, Colors.Active.b, Colors.Active.a)
    elseif status == "bank" then
        textObject:SetTextColor(Colors.Bank.r, Colors.Bank.g, Colors.Bank.b, Colors.Bank.a)
    elseif status == "late" then
        textObject:SetTextColor(Colors.Late.r, Colors.Late.g, Colors.Late.b, Colors.Late.a)
    end
    
    return true
end

-- ============================================================================
-- Export Styling System
-- ============================================================================

addon.Styles = {
    -- Color palette
    Colors = Colors,
    
    -- Dimensions
    Dimensions = Dimensions,
    
    -- Fonts
    Fonts = Fonts,
    
    -- Backdrops
    Backdrops = Backdrops,
    
    -- Apply functions
    ApplyWindowStyle = ApplyWindowStyle,
    ApplyHeaderStyle = ApplyHeaderStyle,
    ApplyButtonStyle = ApplyButtonStyle,
    ApplyTextStyle = ApplyTextStyle,
    ApplyRoleColor = ApplyRoleColor,
    ApplyStatusColor = ApplyStatusColor,
}

addon.core.Styles = addon.Styles

addon.log.debug("UI styling system loaded")

return addon.Styles
