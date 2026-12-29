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
    SectionHeader = {r = 0.2, g = 0.2, b = 0.26, a = 1.0},
    Selected = {r = 1.0, g = 0.82, b = 0.0, a = 1.0},
    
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
    
    -- Row height (for the default font size, see GetMetrics)
    RowHeight = 28,
    RowHeadingHeight = 22,
    SectionHeaderHeight = 26,
    RowControlHeight = 22,
    RowCheckboxSize = 20,
    RowIconSize = 16,
    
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
-- Font Dependent Metrics
-- ============================================================================

-- Row heights and the controls inside them grow and shrink one pixel per font size point,
-- relative to the size the dimensions above were designed for.
local function GetMetrics()
    local fontSize = addon.FontManager and addon.FontManager:GetSize() or Dimensions.FontSizeNormal
    local delta = fontSize - Dimensions.FontSizeNormal
    
    return {
        row = Dimensions.RowHeight + delta,
        heading = Dimensions.RowHeadingHeight + delta,
        section = Dimensions.SectionHeaderHeight + delta,
        control = Dimensions.RowControlHeight + delta,
        checkbox = Dimensions.RowCheckboxSize + delta,
        icon = Dimensions.RowIconSize + delta,
    }
end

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

-- Flat EllesmereUI-style button: dark fill, 1px border, lighter fill on hover.
-- style "danger" tints the hover state red (used for close buttons). template adds e.g.
-- "SecureActionButtonTemplate"; such a button must not get its own OnClick script.
local function CreateFlatButton(parent, name, width, height, text, style, fontObject, template)
    local button = CreateFrame("Button", name, parent,
        template and (template .. ",BackdropTemplate") or "BackdropTemplate")
    button:SetSize(width, height)
    button:EnableMouse(true)
    
    local normal = {bg = Colors.AccentDark, border = Colors.Border, text = Colors.TextPrimary}
    local hover = style == "danger"
        and {bg = {r = 0.55, g = 0.15, b = 0.15, a = 1.0}, border = Colors.Error}
        or {bg = {r = 0.25, g = 0.25, b = 0.3, a = 1.0}, border = Colors.BorderLight}
    local active = {bg = {r = 0.75, g = 0.6, b = 0.0, a = 1.0}, border = Colors.Selected, text = {r = 0.08, g = 0.08, b = 0.1, a = 1.0}}
    local activeHover = {bg = {r = 0.9, g = 0.72, b = 0.05, a = 1.0}, border = Colors.Selected}
    local isHighlighted = false
    
    local function Paint(colors)
        button:SetBackdropColor(colors.bg.r, colors.bg.g, colors.bg.b, colors.bg.a)
        button:SetBackdropBorderColor(colors.border.r, colors.border.g, colors.border.b, colors.border.a)
    end
    
    local function PaintText()
        local color = button:IsEnabled() and (isHighlighted and active.text or normal.text) or Colors.TextDisabled
        button.label:SetTextColor(color.r, color.g, color.b, color.a)
    end
    
    button:SetBackdrop(Backdrops.Button)
    Paint(normal)
    
    local label = button:CreateFontString(nil, "OVERLAY", fontObject or "SDIT_FontSmall")
    label:SetPoint("CENTER", button, "CENTER", 0, 0)
    label:SetText(text or "")
    button:SetFontString(label)
    button.label = label
    PaintText()
    
    -- Yellow call-to-action state (e.g. invite button while members are selected); grey otherwise
    function button:SetHighlighted(highlighted)
        isHighlighted = highlighted and true or false
        Paint(isHighlighted and active or normal)
        PaintText()
    end
    
    function button:IsHighlighted()
        return isHighlighted
    end
    
    button:SetScript("OnEnter", function(self)
        if self:IsEnabled() then
            Paint(isHighlighted and activeHover or hover)
        end
    end)
    button:SetScript("OnLeave", function()
        Paint(isHighlighted and active or normal)
    end)
    button:SetScript("OnMouseDown", function(self)
        label:SetPoint("CENTER", self, "CENTER", 0, -1)
    end)
    button:SetScript("OnMouseUp", function(self)
        label:SetPoint("CENTER", self, "CENTER", 0, 0)
    end)
    button:SetScript("OnDisable", PaintText)
    button:SetScript("OnEnable", PaintText)
    
    return button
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
-- Class Colors
-- ============================================================================

-- Class names as they appear in imports (English) or in the guild roster of a German client,
-- mapped to the class tokens used by RAID_CLASS_COLORS.
local CLASS_NAMES = {
    WARRIOR = { "Warrior", "Krieger", "Kriegerin" },
    PALADIN = { "Paladin" },
    HUNTER = { "Hunter", "Jäger", "Jägerin" },
    ROGUE = { "Rogue", "Schurke", "Schurkin" },
    PRIEST = { "Priest", "Priester", "Priesterin" },
    SHAMAN = { "Shaman", "Schamane", "Schamanin" },
    MAGE = { "Mage", "Magier", "Magierin" },
    WARLOCK = { "Warlock", "Hexenmeister", "Hexenmeisterin" },
    DRUID = { "Druid", "Druide", "Druidin" },
    DEATHKNIGHT = { "Death Knight", "Todesritter", "Todesritterin" },
}

local function NormalizeClassName(name)
    return (tostring(name):gsub("[%s_%-]+", ""):upper())
end

local classTokensByName = {}
for token, names in pairs(CLASS_NAMES) do
    classTokensByName[token] = token
    for _, name in ipairs(names) do
        classTokensByName[NormalizeClassName(name)] = token
    end
end

-- Accepts a class token ("WARRIOR") or a class name in English or German; the names of the
-- running client (LOCALIZED_CLASS_NAMES_*) are honored as well.
local function ResolveClassToken(className)
    if not className or className == "" then
        return nil
    end
    
    local normalized = NormalizeClassName(className)
    if classTokensByName[normalized] then
        return classTokensByName[normalized]
    end
    
    for _, localized in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
        for token, name in pairs(localized or {}) do
            if NormalizeClassName(name) == normalized then
                return token
            end
        end
    end
    
    return nil
end

-- classToken is optional and wins over the name; returns nil when the class is unknown.
local function GetClassColor(className, classToken)
    local colors = RAID_CLASS_COLORS
    if not colors then
        return nil
    end
    
    local token = classToken and colors[classToken] and classToken or ResolveClassToken(className)
    local color = token and colors[token]
    if color and color.r and color.g and color.b then
        return color
    end
    return nil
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
    GetMetrics = GetMetrics,
    ApplyWindowStyle = ApplyWindowStyle,
    ApplyHeaderStyle = ApplyHeaderStyle,
    ApplyButtonStyle = ApplyButtonStyle,
    CreateFlatButton = CreateFlatButton,
    ApplyTextStyle = ApplyTextStyle,
    ApplyRoleColor = ApplyRoleColor,
    ApplyStatusColor = ApplyStatusColor,
    ResolveClassToken = ResolveClassToken,
    GetClassColor = GetClassColor,
}

addon.core.Styles = addon.Styles

addon.log.debug("UI styling system loaded")

return addon.Styles
