-- SlowedDownInviteTool - Configuration UI Module
-- Blizzard Interface Integration using AceConfig-3.0

local addonName, addon = ...

local ConfigUI = {}

local DEFAULT_FONT_NAME = "Friz Quadrata TT"

local DEFAULT_BACKGROUND_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.9 }

-- Libraries are optional; resolve them lazily so a missing LibStub never breaks addon loading.
local function GetLibrary(name)
	local libStub = _G.LibStub
	if not libStub then
		return nil
	end
	return libStub:GetLibrary(name, true)
end

local function Settings()
	return addon.SettingsManager
end

-- Runs fn(window) for the live main window instance, if one has been created.
local function WithMainWindow(fn)
	local getWindow = addon.core and addon.core.GetMainWindow
	local window = getWindow and getWindow(false)
	if window and window.frame then
		fn(window)
	end
end

-- ============================================================================
-- Configuration Schema Definition
-- ============================================================================

local function CreateConfigOptions()
	local L = addon.L
	local title = GetAddOnMetadata and GetAddOnMetadata(addonName, "Title") or addonName
	
	return {
		name = title,
		handler = ConfigUI,
		type = "group",
		args = {
			general = {
				order = 1,
				name = L.CONFIG_GROUP_GENERAL,
				type = "group",
				args = {
					minimapButton = {
						order = 1,
						name = L.CONFIG_MINIMAP_BUTTON,
						desc = L.CONFIG_DESC_MINIMAP_BUTTON,
						type = "toggle",
						get = "GetMinimapButton",
						set = "SetMinimapButton",
					},
					windowLocked = {
						order = 2,
						name = L.CONFIG_WINDOW_LOCKED,
						desc = L.CONFIG_DESC_WINDOW_LOCKED,
						type = "toggle",
						get = "GetWindowLocked",
						set = "SetWindowLocked",
					},
					debugMode = {
						order = 3,
						name = L.CONFIG_DEBUG_MODE,
						desc = L.CONFIG_DESC_DEBUG_MODE,
						type = "toggle",
						get = "GetDebugMode",
						set = "SetDebugMode",
					},
				},
			},
			
			window = {
				order = 2,
				name = L.CONFIG_GROUP_WINDOW,
				type = "group",
				args = {
					windowWidth = {
						order = 1,
						name = L.CONFIG_WINDOW_WIDTH,
						desc = L.CONFIG_DESC_WINDOW_WIDTH,
						type = "range",
						min = 300,
						max = 1200,
						step = 10,
						get = "GetWindowWidth",
						set = "SetWindowWidth",
					},
					windowHeight = {
						order = 2,
						name = L.CONFIG_WINDOW_HEIGHT,
						desc = L.CONFIG_DESC_WINDOW_HEIGHT,
						type = "range",
						min = 400,
						max = 1600,
						step = 10,
						get = "GetWindowHeight",
						set = "SetWindowHeight",
					},
					borderWidth = {
						order = 3,
						name = L.CONFIG_BORDER_WIDTH,
						desc = L.CONFIG_DESC_BORDER_WIDTH,
						type = "range",
						min = 1,
						max = 10,
						step = 1,
						get = "GetBorderWidth",
						set = "SetBorderWidth",
					},
					windowOpacity = {
						order = 4,
						name = L.CONFIG_WINDOW_OPACITY,
						desc = L.CONFIG_DESC_WINDOW_OPACITY,
						type = "range",
						min = 0.1,
						max = 1.0,
						step = 0.1,
						get = "GetWindowOpacity",
						set = "SetWindowOpacity",
					},
				},
			},
			
			appearance = {
				order = 3,
				name = L.CONFIG_GROUP_APPEARANCE,
				type = "group",
				args = {
					backgroundColor = {
						order = 1,
						name = L.CONFIG_BACKGROUND_COLOR,
						desc = L.CONFIG_DESC_BACKGROUND_COLOR,
						type = "color",
						hasAlpha = true,
						get = "GetBackgroundColor",
						set = "SetBackgroundColor",
					},
					fontSize = {
						order = 2,
						name = L.CONFIG_FONT_SIZE,
						desc = L.CONFIG_DESC_FONT_SIZE,
						type = "range",
						min = 8,
						max = 24,
						step = 1,
						get = "GetFontSize",
						set = "SetFontSize",
					},
					fontName = {
						order = 3,
						name = L.CONFIG_FONT,
						desc = L.CONFIG_DESC_FONT,
						type = "select",
						-- Evaluated whenever the dialog refreshes, so fonts registered by other addons show up
						values = function()
							return addon.FontManager:GetFontValues()
						end,
						get = "GetFontName",
						set = "SetFontName",
					},
				},
			},

			broker = {
				order = 4,
				name = L.CONFIG_GROUP_BROKER,
				type = "group",
				args = {
					fontName = {
						order = 1, name = L.CONFIG_FONT, desc = L.CONFIG_DESC_BROKER_FONT,
						type = "select",
						values = function() return addon.FontManager:GetFontValues() end,
						get = "GetBrokerFontName", set = "SetBrokerFontName",
					},
					fontSize = {
						order = 2, name = L.CONFIG_FONT_SIZE, desc = L.CONFIG_DESC_BROKER_SIZE,
						type = "range", min = 8, max = 24, step = 1,
						get = "GetBrokerFontSize", set = "SetBrokerFontSize",
					},
					background = {
						order = 3, name = L.CONFIG_BROKER_BACKGROUND,
						desc = L.CONFIG_DESC_BROKER_BACKGROUND, type = "select",
						values = function()
							local values = { ["Blizzard Tooltip"] = L.CONFIG_BROKER_DEFAULT_BACKGROUND }
							local media = GetLibrary("LibSharedMedia-3.0")
							if media then
								for _, name in ipairs(media:List("background")) do values[name] = name end
							end
							return values
						end,
						get = "GetBrokerBackground", set = "SetBrokerBackground",
					},
					backgroundColor = {
						order = 4, name = L.CONFIG_BACKGROUND_COLOR,
						desc = L.CONFIG_DESC_BROKER_COLOR, type = "color", hasAlpha = true,
						get = "GetBrokerBackgroundColor", set = "SetBrokerBackgroundColor",
					},
				},
			},
			
			profile = {
				order = 5,
				name = L.CONFIG_GROUP_PROFILE,
				type = "group",
				args = {
					profilePerChar = {
						order = 1,
						name = L.CONFIG_PROFILE,
						desc = L.CONFIG_DESC_PROFILE,
						type = "toggle",
						get = "GetProfilePerChar",
						set = "SetProfilePerChar",
					},
				},
			},
		},
	}
end

ConfigUI.CreateOptions = CreateConfigOptions

-- ============================================================================
-- Configuration Getters
-- ============================================================================

function ConfigUI:GetMinimapButton()
	return Settings():GetSetting("minimap", "show", true)
end

function ConfigUI:GetWindowLocked()
	return Settings():GetSetting("window", "locked", false)
end

function ConfigUI:GetDebugMode()
	return addon.DEBUG or false
end

function ConfigUI:GetWindowWidth()
	return Settings():GetSetting("window", "width", 680)
end

function ConfigUI:GetWindowHeight()
	return Settings():GetSetting("window", "height", 560)
end

function ConfigUI:GetBorderWidth()
	return Settings():GetSetting("window", "borderWidth", 2)
end

function ConfigUI:GetWindowOpacity()
	return Settings():GetSetting("window", "opacity", 0.9)
end

function ConfigUI:GetBackgroundColor()
	local color = Settings():GetSetting("appearance", "backgroundColor", DEFAULT_BACKGROUND_COLOR)
	return color.r, color.g, color.b, color.a
end

function ConfigUI:GetFontSize()
	return Settings():GetSetting("appearance", "fontSize", 12)
end

function ConfigUI:GetFontName()
	return Settings():GetSetting("appearance", "fontName", DEFAULT_FONT_NAME)
end

function ConfigUI:GetBrokerFontName()
	return Settings():GetSetting("broker", "fontName", DEFAULT_FONT_NAME)
end

function ConfigUI:GetBrokerFontSize()
	return Settings():GetSetting("broker", "fontSize", 12)
end

function ConfigUI:GetBrokerBackground()
	return Settings():GetSetting("broker", "background", "Blizzard Tooltip")
end

function ConfigUI:GetBrokerBackgroundColor()
	local color = Settings():GetSetting("broker", "backgroundColor", DEFAULT_BACKGROUND_COLOR)
	return color.r, color.g, color.b, color.a
end

local function SetBrokerSetting(key, value)
	Settings():SetSetting("broker", key, value)
	if addon.GuildBroker then addon.GuildBroker:RefreshTooltip() end
end

function ConfigUI:SetBrokerFontName(_, value) SetBrokerSetting("fontName", value) end
function ConfigUI:SetBrokerFontSize(_, value) SetBrokerSetting("fontSize", value) end
function ConfigUI:SetBrokerBackground(_, value) SetBrokerSetting("background", value) end
function ConfigUI:SetBrokerBackgroundColor(_, r, g, b, a)
	SetBrokerSetting("backgroundColor", { r = r, g = g, b = b, a = a })
end

function ConfigUI:GetProfilePerChar()
	local value = Settings():GetConfig().profilePerChar
	if value == nil then
		return true
	end
	return value
end

-- ============================================================================
-- Configuration Setters
-- ============================================================================

function ConfigUI:SetMinimapButton(info, value)
	Settings():SetSetting("minimap", "show", value)
	addon.log.debug("Minimap button visibility: %s", tostring(value))
	
	if addon.MinimapButton and addon.MinimapButton.Refresh then
		addon.MinimapButton.Refresh()
	end
end

function ConfigUI:SetWindowLocked(info, value)
	Settings():SetSetting("window", "locked", value)
	addon.log.debug("Window locked: %s", tostring(value))
	
	WithMainWindow(function(window)
		window.frame:SetMovable(not value)
	end)
end

function ConfigUI:SetDebugMode(info, value)
	addon.DEBUG = value
	addon.log.debug("Debug mode: %s", tostring(value))
end

function ConfigUI:SetWindowWidth(info, value)
	Settings():SetSetting("window", "width", value)
	addon.log.debug("Window width set to: %s", tostring(value))
	
	WithMainWindow(function(window)
		window:SetSize(value, self:GetWindowHeight())
	end)
end

function ConfigUI:SetWindowHeight(info, value)
	Settings():SetSetting("window", "height", value)
	addon.log.debug("Window height set to: %s", tostring(value))
	
	WithMainWindow(function(window)
		window:SetSize(self:GetWindowWidth(), value)
	end)
end

function ConfigUI:SetBorderWidth(info, value)
	Settings():SetSetting("window", "borderWidth", value)
	addon.log.debug("Border width set to: %s", tostring(value))
	
	WithMainWindow(function(window)
		local backdrop = window.frame.GetBackdrop and window.frame:GetBackdrop()
		if backdrop then
			backdrop.edgeSize = value
			window.frame:SetBackdrop(backdrop)
			window.frame:SetBackdropColor(self:GetBackgroundColor())
		end
	end)
end

function ConfigUI:SetWindowOpacity(info, value)
	Settings():SetSetting("window", "opacity", value)
	addon.log.debug("Window opacity set to: %s", tostring(value))
	
	WithMainWindow(function(window)
		window.frame:SetAlpha(value)
	end)
end

function ConfigUI:SetBackgroundColor(info, r, g, b, a)
	Settings():SetSetting("appearance", "backgroundColor", { r = r, g = g, b = b, a = a })
	addon.log.debug("Background color set")
	
	WithMainWindow(function(window)
		window.frame:SetBackdropColor(r, g, b, a)
	end)
end

function ConfigUI:SetFontSize(info, value)
	Settings():SetSetting("appearance", "fontSize", value)
	addon.log.debug("Font size set to: %s", tostring(value))
	
	if addon.FontManager then
		addon.FontManager:Apply()
	end
	
	WithMainWindow(function(window)
		if window.OnFontChanged then
			window:OnFontChanged()
		end
	end)
end

function ConfigUI:SetFontName(info, value)
	Settings():SetSetting("appearance", "fontName", value)
	
	local path = addon.FontManager and addon.FontManager:ResolvePath(value)
	if path then
		Settings():SetSetting("appearance", "fontPath", path)
	end
	addon.log.debug("Font name set to: %s", tostring(value))
	
	-- The shared font objects update every visible text at once
	if addon.FontManager then
		addon.FontManager:Apply()
	end
end

function ConfigUI:SetProfilePerChar(info, value)
	Settings():GetConfig().profilePerChar = value
	addon.log.debug("Profile per character: %s", tostring(value))
end

-- Applies the saved settings to a freshly created main window.
function ConfigUI:ApplyToWindow(window)
	if not window or not window.frame then
		return false
	end
	
	window:SetSize(self:GetWindowWidth(), self:GetWindowHeight())
	window.frame:SetAlpha(self:GetWindowOpacity())
	window.frame:SetMovable(not self:GetWindowLocked())
	window.frame:SetBackdropColor(self:GetBackgroundColor())
	return true
end

-- ============================================================================
-- Configuration Dialog Management
-- ============================================================================

-- Entry in the Blizzard options tree (Esc > Options > AddOns), created once per AceConfigDialog instance.
local blizzardPanel

local function RegisterBlizzardPanel(AceConfig, AceConfigDialog)
	if not AceConfigDialog.AddToBlizOptions then
		return false
	end
	if blizzardPanel and blizzardPanel.dialog == AceConfigDialog then
		return true
	end
	
	local options = CreateConfigOptions()
	AceConfig:RegisterOptionsTable(addonName, options)
	local frame, category = AceConfigDialog:AddToBlizOptions(addonName, options.name)
	blizzardPanel = { dialog = AceConfigDialog, frame = frame, category = category }
	return true
end

local function OpenBlizzardPanel()
	if not blizzardPanel then
		return false
	end
	
	-- The global Settings table is shadowed by the local helper above, so address it through _G.
	local blizzardSettings = _G.Settings
	if blizzardSettings and blizzardSettings.OpenToCategory then
		blizzardSettings.OpenToCategory(blizzardPanel.category or addonName)
		return true
	end
	
	if _G.InterfaceOptionsFrame_OpenToCategory and blizzardPanel.frame then
		-- Older clients only select the category on the second call.
		_G.InterfaceOptionsFrame_OpenToCategory(blizzardPanel.frame)
		_G.InterfaceOptionsFrame_OpenToCategory(blizzardPanel.frame)
		return true
	end
	
	return false
end

function ConfigUI:OpenConfig()
	local AceConfig = GetLibrary("AceConfig-3.0")
	local AceConfigDialog = GetLibrary("AceConfigDialog-3.0")
	
	if not AceConfig or not AceConfigDialog then
		addon.log.error("AceConfig libraries not available")
		print("|cFFFF0000" .. addonName .. ":|r " .. addon.L.CONFIG_UNAVAILABLE)
		return false
	end
	
	-- Re-register so the options reflect the current language.
	AceConfig:RegisterOptionsTable(addonName, CreateConfigOptions())
	RegisterBlizzardPanel(AceConfig, AceConfigDialog)
	
	if not OpenBlizzardPanel() then
		AceConfigDialog:Open(addonName)
	end
	addon.log.info("Configuration dialog opened")
	return true
end

function ConfigUI:CloseConfig()
	local AceConfigDialog = GetLibrary("AceConfigDialog-3.0")
	if not AceConfigDialog then
		return false
	end
	
	AceConfigDialog:Close(addonName)
	addon.log.info("Configuration dialog closed")
	return true
end

-- ============================================================================
-- Initialization
-- ============================================================================

function ConfigUI:Init()
	local AceConfig = GetLibrary("AceConfig-3.0")
	local AceConfigDialog = GetLibrary("AceConfigDialog-3.0")
	
	if not AceConfig or not AceConfigDialog then
		addon.log.warn("AceConfig-3.0 or AceConfigDialog-3.0 not available, config UI disabled")
		return false
	end
	
	RegisterBlizzardPanel(AceConfig, AceConfigDialog)
	
	addon.log.info("Configuration UI initialized")
	return true
end

addon.ConfigUI = ConfigUI
addon.core.ConfigUI = ConfigUI
addon.log.debug("Config UI module loaded")
