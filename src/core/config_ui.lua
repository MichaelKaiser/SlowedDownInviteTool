-- SlowedDownInviteTool - Configuration UI Module
-- Blizzard Interface Integration using AceConfig-3.0

local addonName, addon = ...

local ConfigUI = { optionGroups = {} }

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

-- Modules apply their own settings; the configuration does not call their UI.
local function NotifyChanged(section, key)
	if addon.events and addon.events.FireEvent then
		addon.events:FireEvent("CONFIG_CHANGED", section, key)
	end
end

local function Change(section, key, value)
	Settings():SetSetting(section, key, value)
	NotifyChanged(section, key)
end

-- ============================================================================
-- Configuration Schema Definition
-- ============================================================================

local function CreateConfigOptions()
	local L = addon.L
	local title = L.ADDON_NAME
	
	local options = {
		name = title,
		handler = ConfigUI,
		type = "group",
		args = {
			modules = addon.Modules and ConfigUI:CreateModuleOptions() or nil,
			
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
	
	for key, build in pairs(ConfigUI.optionGroups) do
		options.args[key] = build()
	end
	return options
end

ConfigUI.CreateOptions = CreateConfigOptions

-- A module's own group of settings; "order" within the group places it in the dialog.
-- get/set name methods of ConfigUI.
function ConfigUI:RegisterOptions(key, build)
	self.optionGroups[key] = build
end

-- ============================================================================
-- Module Overview
-- ============================================================================

local MODULE_STATUS_STYLES = {
	active = { "MODULE_STATUS_ACTIVE", "|cFF00FF00" },
	inactive = { "MODULE_STATUS_INACTIVE", "|cFF808080" },
	disabled = { "MODULE_STATUS_DISABLED", "|cFF808080" },
	planned = { "MODULE_STATUS_PLANNED", "|cFF808080" },
	unavailable = { "MODULE_STATUS_UNAVAILABLE", "|cFFFFD700" },
	error = { "MODULE_STATUS_ERROR", "|cFFFF0000" },
}

function ConfigUI:GetModuleStatusText(id)
	local L = addon.L
	local status, reasonKey = addon.Modules:GetStatus(id)
	-- A module switched off for lack of a right still names the reason
	if status == "disabled" then
		local available, unavailableKey = addon.Modules:GetAvailability(id)
		if not available then
			status, reasonKey = "unavailable", unavailableKey
		end
	end
	local style = MODULE_STATUS_STYLES[status]
	local text = L[style[1]]
	if status == "unavailable" and reasonKey then
		text = text .. ": " .. L[reasonKey]
	end
	return style[2] .. text .. "|r"
end

function ConfigUI:CreateModuleOptions()
	local args = {}
	for index, id in ipairs(addon.Modules:GetIds()) do
		local module = addon.Modules:Get(id)
		args[id] = {
			order = index * 2 - 1,
			name = function() return addon.L[module.nameKey] end,
			desc = function() return addon.L[module.descriptionKey] end,
			type = "toggle",
			width = "full",
			disabled = module.planned == true,
			get = function() return not module.planned and addon.Modules:IsEnabled(id) end,
			set = function(_, value) addon.Modules:SetEnabled(id, value) end,
		}
		args[id .. "Status"] = {
			order = index * 2,
			name = function() return ConfigUI:GetModuleStatusText(id) end,
			type = "description",
		}
	end
	args.openSettings = {
		order = 100,
		name = function() return addon.L.SETTINGS_TITLE end,
		type = "execute",
		func = function() addon.UI:Open("core.settings") end,
	}
	return { order = 1.5, name = addon.L.CONFIG_GROUP_MODULES, type = "group", args = args }
end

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

function ConfigUI:SetBrokerFontName(_, value) Change("broker", "fontName", value) end
function ConfigUI:SetBrokerFontSize(_, value) Change("broker", "fontSize", value) end
function ConfigUI:SetBrokerBackground(_, value) Change("broker", "background", value) end
function ConfigUI:SetBrokerBackgroundColor(_, r, g, b, a)
	Change("broker", "backgroundColor", { r = r, g = g, b = b, a = a })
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
	Change("minimap", "show", value)
	addon.log.debug("Minimap button visibility: %s", tostring(value))
end

function ConfigUI:SetWindowLocked(info, value)
	Change("window", "locked", value)
	addon.log.debug("Window locked: %s", tostring(value))
end

function ConfigUI:SetDebugMode(info, value)
	addon.DEBUG = value
	addon.log.debug("Debug mode: %s", tostring(value))
end

function ConfigUI:SetWindowWidth(info, value)
	Change("window", "width", value)
	addon.log.debug("Window width set to: %s", tostring(value))
end

function ConfigUI:SetWindowHeight(info, value)
	Change("window", "height", value)
	addon.log.debug("Window height set to: %s", tostring(value))
end

function ConfigUI:SetBorderWidth(info, value)
	Change("window", "borderWidth", value)
	addon.log.debug("Border width set to: %s", tostring(value))
end

function ConfigUI:SetWindowOpacity(info, value)
	Change("window", "opacity", value)
	addon.log.debug("Window opacity set to: %s", tostring(value))
end

function ConfigUI:SetBackgroundColor(info, r, g, b, a)
	Change("appearance", "backgroundColor", { r = r, g = g, b = b, a = a })
	addon.log.debug("Background color set")
end

function ConfigUI:SetFontSize(info, value)
	Settings():SetSetting("appearance", "fontSize", value)
	addon.log.debug("Font size set to: %s", tostring(value))
	
	if addon.FontManager then
		addon.FontManager:Apply()
	end
	NotifyChanged("appearance", "fontSize")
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
	NotifyChanged("appearance", "fontName")
end

function ConfigUI:SetProfilePerChar(info, value)
	Settings():GetConfig().profilePerChar = value
	addon.log.debug("Profile per character: %s", tostring(value))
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
		print("|cFFFF0000" .. addon.L.ADDON_NAME .. ":|r " .. addon.L.CONFIG_UNAVAILABLE)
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
	
	-- Keep an open dialog in step with the module states
	if addon.events and addon.events.Register then
		addon.events:Register("core.options", "MODULES_CHANGED", function()
			local registry = GetLibrary("AceConfigRegistry-3.0")
			if registry then
				registry:NotifyChange(addonName)
			end
		end)
	end
	
	addon.log.info("Configuration UI initialized")
	return true
end

addon.ConfigUI = ConfigUI
addon.core.ConfigUI = ConfigUI
addon.log.debug("Config UI module loaded")
