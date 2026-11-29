-- SlowedDownInviteTool - Font Manager
-- Shared font objects for the whole UI; the font face comes from LibSharedMedia-3.0 so every
-- font registered by other addons can be selected.

local addonName, addon = ...

local FontManager = {}

-- Names of the font objects; UI code passes them as the inherited font of CreateFontString.
FontManager.NORMAL = "SDIT_FontNormal"
FontManager.HIGHLIGHT = "SDIT_FontHighlight"
FontManager.SMALL = "SDIT_FontSmall"
FontManager.LARGE = "SDIT_FontLarge"
FontManager.CLOSE = "SDIT_FontClose"

FontManager.DEFAULT_NAME = "Friz Quadrata TT"
FontManager.DEFAULT_PATH = "Fonts\\FRIZQT__.TTF"

local DEFAULT_SIZE = 12
local MIN_SIZE, MAX_SIZE = 8, 24

-- The Blizzard font object each addon font object starts from (keeps color and shadow) and its size relative to the base size.
-- The close button's X has a fixed size (three times the default small text) so it always fits its 24px button.
local FONT_OBJECTS = {
    { name = FontManager.NORMAL, template = "GameFontNormal", sizeOffset = 0 },
    { name = FontManager.HIGHLIGHT, template = "GameFontHighlight", sizeOffset = 0 },
    { name = FontManager.SMALL, template = "GameFontHighlightSmall", sizeOffset = -2 },
    { name = FontManager.LARGE, template = "GameFontNormalLarge", sizeOffset = 4 },
    { name = FontManager.CLOSE, template = "GameFontHighlightSmall", fixedSize = 30 },
}

local function GetFontSize(definition, baseSize)
    return definition.fixedSize or math.max(baseSize + definition.sizeOffset, MIN_SIZE)
end

-- Used when LibSharedMedia is not available
local BUILTIN_FONTS = {
    ["Friz Quadrata TT"] = "Fonts\\FRIZQT__.TTF",
    ["Arial Narrow"] = "Fonts\\ARIALN.TTF",
    ["Skurri"] = "Fonts\\skurri.ttf",
    ["Morpheus"] = "Fonts\\MORPHEUS.ttf",
}

-- ============================================================================
-- Library and Settings Access
-- ============================================================================

function FontManager:GetMedia()
    local libStub = _G.LibStub
    return libStub and libStub:GetLibrary("LibSharedMedia-3.0", true) or nil
end

local function GetAppearanceSetting(key, default)
    local settings = addon.SettingsManager
    if not settings then
        return default
    end
    return settings:GetSetting("appearance", key, default)
end

function FontManager:GetSelectedName()
    return GetAppearanceSetting("fontName", FontManager.DEFAULT_NAME)
end

function FontManager:GetSize()
    local size = tonumber(GetAppearanceSetting("fontSize", DEFAULT_SIZE)) or DEFAULT_SIZE
    return math.min(math.max(size, MIN_SIZE), MAX_SIZE)
end

-- ============================================================================
-- Font Lookup
-- ============================================================================

-- Returns {[name] = name} of all selectable fonts, ready to be used as AceConfig select values.
function FontManager:GetFontValues()
    local values = {}
    local media = self:GetMedia()
    
    if media then
        for _, name in ipairs(media:List("font")) do
            values[name] = name
        end
    else
        for name in pairs(BUILTIN_FONTS) do
            values[name] = name
        end
    end
    
    return values
end

-- Returns the file path of a font name, or nil when no such font is registered.
function FontManager:ResolvePath(name)
    if not name then
        return nil
    end
    
    local media = self:GetMedia()
    if media then
        return media:Fetch("font", name, true)
    end
    
    return BUILTIN_FONTS[name]
end

function FontManager:GetSelectedPath()
    return self:ResolvePath(self:GetSelectedName())
        or GetAppearanceSetting("fontPath", nil)
        or FontManager.DEFAULT_PATH
end

-- ============================================================================
-- Font Objects
-- ============================================================================

local function EnsureFontObject(definition)
    local font = _G[definition.name]
    if not font and _G.CreateFont then
        font = _G.CreateFont(definition.name)
        pcall(font.CopyFontObject, font, definition.template)
    end
    return font
end

-- Creates the font objects (once) and applies the saved font and size to them.
function FontManager:Apply()
    local path = self:GetSelectedPath()
    local baseSize = self:GetSize()
    
    for _, definition in ipairs(FONT_OBJECTS) do
        local font = EnsureFontObject(definition)
        if font then
            local size = GetFontSize(definition, baseSize)
            -- SetFont reports false for files the client cannot load
            if font:SetFont(path, size, "") == false then
                font:SetFont(FontManager.DEFAULT_PATH, size, "")
            end
        end
    end
    
    return path
end

-- A font registered after this addon was loaded may be the one that was saved.
function FontManager:OnMediaRegistered(_, mediaType, key)
    if mediaType == "font" and key == self:GetSelectedName() then
        self:Apply()
    end
end

-- ============================================================================
-- Initialization
-- ============================================================================

-- Saved variables are not loaded yet while the files execute, so the objects start with the defaults;
-- Apply() runs again with the saved settings before the first window is built.
for _, definition in ipairs(FONT_OBJECTS) do
    local font = EnsureFontObject(definition)
    if font then
        font:SetFont(FontManager.DEFAULT_PATH, GetFontSize(definition, DEFAULT_SIZE), "")
    end
end

local media = FontManager:GetMedia()
if media then
    media.RegisterCallback(FontManager, "LibSharedMedia_Registered", "OnMediaRegistered")
end

addon.FontManager = FontManager
addon.ui.FontManager = FontManager

addon.log.debug("Font manager loaded")

return FontManager
