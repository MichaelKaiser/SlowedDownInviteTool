-- SlowedDownInviteTool - Extended Styling System
-- Advanced EllesmereUI design with interactive effects and responsive layouts

local addonName, addon = ...

-- ============================================================================
-- Color Palette - Extended with Interactive States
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
    
    -- Interactive states
    Hover = {r = 0.5, g = 0.5, b = 0.6, a = 0.4},
    Pressed = {r = 0.4, g = 0.4, b = 0.5, a = 0.5},
    Focus = {r = 0.3, g = 0.7, b = 1.0, a = 0.3},
    
    -- Gradient colors
    GradientStart = {r = 0.12, g = 0.12, b = 0.15, a = 0.8},
    GradientEnd = {r = 0.08, g = 0.08, b = 0.1, a = 0.9},
}

-- ============================================================================
-- Shadow & Glow Effects
-- ============================================================================

local ShadowEffects = {
    Small = {blur = 2, offset = 1, opacity = 0.5},
    Medium = {blur = 4, offset = 2, opacity = 0.6},
    Large = {blur = 6, offset = 3, opacity = 0.7},
}

local GlowEffects = {
    Subtle = {blur = 2, opacity = 0.3},
    Medium = {blur = 4, opacity = 0.5},
    Strong = {blur = 6, opacity = 0.7},
}

-- ============================================================================
-- Typography Scale
-- ============================================================================

local Typography = {
    -- Scale: 8px, 10px, 12px, 14px, 16px, 18px, 20px
    xs = 8,
    sm = 10,
    md = 12,
    lg = 14,
    xl = 16,
    xxl = 18,
    xxxl = 20,
    
    -- Weights
    Weights = {
        Light = "outline",
        Normal = "outline",
        Bold = "outline",
    },
    
    -- Font families (WoW standard)
    Families = {
        Default = "Fonts\\FRIZQT__.TTF",
        Header = "Fonts\\FRIZQT__.TTF",
        Mono = "Fonts\\COURIER.TTF",
    },
}

-- ============================================================================
-- Icon & Texture Definitions
-- ============================================================================

local Icons = {
    -- Role icons (using game textures)
    Roles = {
        Tank = "Interface\\Icons\\ClassIcon_Warrior",
        Heal = "Interface\\Icons\\ClassIcon_Priest",
        DPS = "Interface\\Icons\\ClassIcon_Rogue",
    },
    
    -- Button icons
    Buttons = {
        Import = "Interface\\Icons\\Achievement_General_Stats",
        Invite = "Interface\\Icons\\Achievement_General_Wins",
        Settings = "Interface\\Icons\\Ability_Rogue_Tricks",
        Close = "Interface\\Icons\\UI_StopButton",
        Minimize = "Interface\\Icons\\Achievement_Feats_Of_Strength",
        Expand = "Interface\\Icons\\Ability_Rogue_Shadowstrike",
    },
    
    -- Status icons
    Status = {
        Active = "Interface\\Icons\\Misc_Checkbox_Check",
        Bank = "Interface\\Icons\\Inv_Misc_Bag_01",
        Late = "Interface\\Icons\\Ability_Racial_Shadowmeld",
        Online = "Interface\\Icons\\Misc_Checkpoint_Unused",
    },
}

-- ============================================================================
-- Responsive Breakpoints
-- ============================================================================

local ResponsiveBreakpoints = {
    Mobile = 480,
    Tablet = 768,
    Desktop = 1024,
    Large = 1440,
}

local ResponsiveScales = {
    Mobile = {fontSize = 0.9, padding = 0.8, button = 0.9},
    Tablet = {fontSize = 0.95, padding = 0.9, button = 0.95},
    Desktop = {fontSize = 1.0, padding = 1.0, button = 1.0},
    Large = {fontSize = 1.1, padding = 1.1, button = 1.1},
}

-- ============================================================================
-- Color Utility Functions
-- ============================================================================

local function InterpolateColor(color1, color2, factor)
    factor = math.max(0, math.min(1, factor))
    return {
        r = color1.r + (color2.r - color1.r) * factor,
        g = color1.g + (color2.g - color1.g) * factor,
        b = color1.b + (color2.b - color1.b) * factor,
        a = color1.a + (color2.a - color1.a) * factor,
    }
end

local function CreateGradient(startColor, endColor, steps)
    steps = steps or 10
    local gradient = {}
    for i = 0, steps - 1 do
        local factor = i / (steps - 1)
        gradient[i + 1] = InterpolateColor(startColor, endColor, factor)
    end
    return gradient
end

local function AdjustBrightness(color, factor)
    return {
        r = math.min(1, color.r * factor),
        g = math.min(1, color.g * factor),
        b = math.min(1, color.b * factor),
        a = color.a,
    }
end

local function AdjustAlpha(color, alpha)
    return {
        r = color.r,
        g = color.g,
        b = color.b,
        a = alpha,
    }
end

local function GetContrastColor(bgColor)
    local brightness = (bgColor.r + bgColor.g + bgColor.b) / 3
    if brightness > 0.5 then
        return Colors.TextPrimary
    else
        return Colors.TextSecondary
    end
end

-- ============================================================================
-- Interactive State Helpers
-- ============================================================================

local function GetButtonStateColor(state)
    if state == "hover" then
        return Colors.Hover
    elseif state == "pressed" then
        return Colors.Pressed
    elseif state == "focus" then
        return Colors.Focus
    elseif state == "disabled" then
        return Colors.TextDisabled
    else
        return Colors.Accent
    end
end

local function ApplyButtonStateStyle(button, state)
    if not button then return false end
    
    local color = GetButtonStateColor(state)
    button:SetBackdropColor(color.r, color.g, color.b, color.a)
    
    if state == "disabled" then
        button:Enable(false)
        if button:GetFontString() then
            button:GetFontString():SetTextColor(Colors.TextDisabled.r, Colors.TextDisabled.g, Colors.TextDisabled.b, Colors.TextDisabled.a)
        end
    else
        button:Enable(true)
        if button:GetFontString() then
            button:GetFontString():SetTextColor(Colors.TextPrimary.r, Colors.TextPrimary.g, Colors.TextPrimary.b, Colors.TextPrimary.a)
        end
    end
    
    return true
end

-- ============================================================================
-- Row Styling Functions
-- ============================================================================

local function ApplyAlternatingRowColor(row, isEven)
    if not row then return false end
    
    local bgColor = isEven and Colors.BackgroundLight or Colors.Background
    row:SetBackdropColor(bgColor.r, bgColor.g, bgColor.b, bgColor.a)
    
    return true
end

local function ApplyFocusRowStyle(row, isFocused)
    if not row then return false end
    
    if isFocused then
        row:SetBackdropBorderColor(Colors.Focus.r, Colors.Focus.g, Colors.Focus.b, Colors.Focus.a)
        row:SetBackdropColor(Colors.Hover.r, Colors.Hover.g, Colors.Hover.b, Colors.Hover.a)
    else
        row:SetBackdropBorderColor(Colors.Border.r, Colors.Border.g, Colors.Border.b, Colors.Border.a)
        local bgColor = Colors.Background
        row:SetBackdropColor(bgColor.r, bgColor.g, bgColor.b, bgColor.a)
    end
    
    return true
end

-- ============================================================================
-- Text Styling Advanced
-- ============================================================================

local function ApplyTextWithOutline(textObject, text, fontSize, fontFamily, outlineStyle)
    if not textObject then return false end
    
    outlineStyle = outlineStyle or "OUTLINE"
    fontFamily = fontFamily or Typography.Families.Default
    fontSize = fontSize or Typography.md
    
    textObject:SetFont(fontFamily, fontSize, outlineStyle)
    textObject:SetText(text)
    
    return true
end

local function ApplyRoleColoredText(textObject, text, role)
    if not textObject then return false end
    
    if role == "Tank" then
        textObject:SetTextColor(Colors.Tank.r, Colors.Tank.g, Colors.Tank.b, Colors.Tank.a)
    elseif role == "Heal" then
        textObject:SetTextColor(Colors.Heal.r, Colors.Heal.g, Colors.Heal.b, Colors.Heal.a)
    elseif role == "DPS" then
        textObject:SetTextColor(Colors.DPS.r, Colors.DPS.g, Colors.DPS.b, Colors.DPS.a)
    end
    
    textObject:SetText(text)
    return true
end

local function ApplyStatusColoredText(textObject, text, status)
    if not textObject then return false end
    
    if status == "active" then
        textObject:SetTextColor(Colors.Active.r, Colors.Active.g, Colors.Active.b, Colors.Active.a)
    elseif status == "bank" then
        textObject:SetTextColor(Colors.Bank.r, Colors.Bank.g, Colors.Bank.b, Colors.Bank.a)
    elseif status == "late" then
        textObject:SetTextColor(Colors.Late.r, Colors.Late.g, Colors.Late.b, Colors.Late.a)
    end
    
    textObject:SetText(text)
    return true
end

-- ============================================================================
-- Responsive Layout Helpers
-- ============================================================================

local function GetResponsiveScale(containerWidth)
    if containerWidth < ResponsiveBreakpoints.Tablet then
        return ResponsiveScales.Mobile
    elseif containerWidth < ResponsiveBreakpoints.Desktop then
        return ResponsiveScales.Tablet
    elseif containerWidth < ResponsiveBreakpoints.Large then
        return ResponsiveScales.Desktop
    else
        return ResponsiveScales.Large
    end
end

local function ScaleValue(baseValue, scale)
    return math.floor(baseValue * scale)
end

local function ApplyResponsiveFontSize(textObject, baseFontSize, containerWidth)
    if not textObject then return false end
    
    local scale = GetResponsiveScale(containerWidth)
    local scaledSize = ScaleValue(baseFontSize, scale.fontSize)
    
    local font, _, flags = textObject:GetFont()
    textObject:SetFont(font or Typography.Families.Default, scaledSize, flags or "OUTLINE")
    
    return true
end

-- ============================================================================
-- Shadow & Glow Application
-- ============================================================================

local function ApplyShadow(frame, shadowType)
    if not frame then return false end
    
    shadowType = shadowType or "Medium"
    local shadow = ShadowEffects[shadowType]
    
    if not shadow then return false end
    
    frame:SetShadowOffset(shadow.offset, -shadow.offset)
    
    return true
end

local function ApplyGlow(frame, glowType, color)
    if not frame then return false end
    
    glowType = glowType or "Medium"
    color = color or Colors.Focus
    
    local glow = GlowEffects[glowType]
    if not glow then return false end
    
    if frame.SetGlowColor then
        frame:SetGlowColor(color.r, color.g, color.b, glow.opacity)
    end
    
    return true
end

-- ============================================================================
-- Export Extended Styling System
-- ============================================================================

addon.StylesExtended = {
    -- Colors with interactive states
    Colors = Colors,
    ShadowEffects = ShadowEffects,
    GlowEffects = GlowEffects,
    
    -- Typography
    Typography = Typography,
    
    -- Icons
    Icons = Icons,
    
    -- Responsive
    ResponsiveBreakpoints = ResponsiveBreakpoints,
    ResponsiveScales = ResponsiveScales,
    
    -- Color utility functions
    InterpolateColor = InterpolateColor,
    CreateGradient = CreateGradient,
    AdjustBrightness = AdjustBrightness,
    AdjustAlpha = AdjustAlpha,
    GetContrastColor = GetContrastColor,
    
    -- Interactive state helpers
    GetButtonStateColor = GetButtonStateColor,
    ApplyButtonStateStyle = ApplyButtonStateStyle,
    
    -- Row styling
    ApplyAlternatingRowColor = ApplyAlternatingRowColor,
    ApplyFocusRowStyle = ApplyFocusRowStyle,
    
    -- Text styling advanced
    ApplyTextWithOutline = ApplyTextWithOutline,
    ApplyRoleColoredText = ApplyRoleColoredText,
    ApplyStatusColoredText = ApplyStatusColoredText,
    
    -- Responsive helpers
    GetResponsiveScale = GetResponsiveScale,
    ScaleValue = ScaleValue,
    ApplyResponsiveFontSize = ApplyResponsiveFontSize,
    
    -- Shadow & glow
    ApplyShadow = ApplyShadow,
    ApplyGlow = ApplyGlow,
}

addon.core.StylesExtended = addon.StylesExtended

addon.log.debug("Extended styling system loaded")

return addon.StylesExtended
