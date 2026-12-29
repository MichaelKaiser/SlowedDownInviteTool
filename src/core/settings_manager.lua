-- SlowedDownInviteTool - Settings Manager
-- Handles configuration persistence and defaults

local addonName, addon = ...

local SettingsManager = {}

-- ============================================================================
-- Default Configuration Values
-- ============================================================================

local DEFAULT_CONFIG = {
	minimap = {
		show = true,
		position = {
			minimized = false,
			x = 100,
			y = 100,
		},
	},
	
	window = {
		width = 680,
		height = 560,
		borderWidth = 2,
		opacity = 0.9,
		locked = false,
		expandedCategories = {},
		expandedRoles = {},
	},
	
	appearance = {
		backgroundColor = {r=0.1, g=0.1, b=0.1, a=0.9},
		fontSize = 12,
		fontName = "Friz Quadrata TT",
		fontPath = "Fonts\\FRIZQT__.TTF",
	},

	broker = {
		fontName = "Friz Quadrata TT",
		fontSize = 12,
		background = "Blizzard Tooltip",
		backgroundColor = {r=0.1, g=0.1, b=0.1, a=0.95},
	},
	
	profilePerChar = true,
}

local LEGACY_DEFAULT_WINDOW_SIZES = {
	{ width = 400, height = 600 },
	{ width = 680, height = 640 },
}

-- Font keys of earlier versions; fonts are now stored by their LibSharedMedia name.
local LEGACY_FONT_NAMES = {
	frizqt = "Friz Quadrata TT",
	arialnarrow = "Arial Narrow",
	skurri = "Skurri",
	morpheus = "Morpheus",
}

-- ============================================================================
-- Schema Migration
-- ============================================================================

-- SDIT_Config.schema counts the steps already applied; every step runs once per character.
local MIGRATIONS = {
	-- 1: conversions of releases before "Slowed Down Tools"
	function(config)
		-- Former default sizes did not fit the table; adopt the current default unless the user changed the size.
		local window = config.window
		for _, legacy in ipairs(LEGACY_DEFAULT_WINDOW_SIZES) do
			if window.width == legacy.width and window.height == legacy.height then
				window.width = DEFAULT_CONFIG.window.width
				window.height = DEFAULT_CONFIG.window.height
				break
			end
		end
		
		local appearance = config.appearance
		appearance.fontName = LEGACY_FONT_NAMES[appearance.fontName] or appearance.fontName
	end,
}

-- A failed step is retried at the next start; a newer schema (after a rollback) is left alone.
function SettingsManager:Migrate(config)
	for step = (tonumber(config.schema) or 0) + 1, #MIGRATIONS do
		local ok, err = pcall(MIGRATIONS[step], config)
		if not ok then
			addon.log.error("Migration step %d of the settings failed: %s", step, tostring(err))
			return false
		end
		config.schema = step
	end
	return true
end

-- ============================================================================
-- Configuration Initialization
-- ============================================================================

function SettingsManager:InitializeConfig()
	-- SDIT_Data and SDIT_WindowState are owned by addon.data / addon.windowState
	if not SDIT_Config then
		SDIT_Config = {}
	end
	
	-- Apply defaults for missing values
	self:ApplyDefaults(SDIT_Config, DEFAULT_CONFIG)
	self:Migrate(SDIT_Config)
	
	addon.log.debug("Configuration initialized")
	return SDIT_Config
end

-- ============================================================================
-- Default Application
-- ============================================================================

function SettingsManager:ApplyDefaults(config, defaults)
	for key, value in pairs(defaults) do
		if config[key] == nil then
			if type(value) == "table" then
				config[key] = {}
				self:ApplyDefaults(config[key], value)
			else
				config[key] = value
			end
		elseif type(value) == "table" and type(config[key]) == "table" then
			self:ApplyDefaults(config[key], value)
		end
	end
end

-- ============================================================================
-- Configuration Getters
-- ============================================================================

function SettingsManager:GetConfig()
	local config = SDIT_Config
	if not config or not config.minimap or not config.window or not config.appearance then
		return self:InitializeConfig()
	end
	return config
end

function SettingsManager:GetMinimapConfig()
	local config = self:GetConfig()
	return config.minimap or {}
end

function SettingsManager:GetWindowConfig()
	local config = self:GetConfig()
	return config.window or {}
end

function SettingsManager:GetAppearanceConfig()
	local config = self:GetConfig()
	return config.appearance or {}
end

function SettingsManager:GetSetting(category, key, default)
	local config = self:GetConfig()
	if config[category] and config[category][key] ~= nil then
		return config[category][key]
	end
	return default
end

-- ============================================================================
-- Configuration Setters
-- ============================================================================

function SettingsManager:SaveMinimapPosition(x, y, minimized)
	local config = self:GetConfig()
	if not config.minimap then
		config.minimap = {}
	end
	if not config.minimap.position then
		config.minimap.position = {}
	end
	
	config.minimap.position.x = x
	config.minimap.position.y = y
	config.minimap.position.minimized = minimized
	
	addon.log.debug("Minimap position saved")
end

function SettingsManager:SaveWindowSize(width, height)
	local config = self:GetConfig()
	if not config.window then
		config.window = {}
	end
	
	config.window.width = width
	config.window.height = height
	
	addon.log.debug("Window size saved: " .. width .. "x" .. height)
end

function SettingsManager:SaveWindowState(state)
	local config = self:GetConfig()
	if not config.window then
		config.window = {}
	end
	
	for key, value in pairs(state) do
		config.window[key] = value
	end
	
	addon.log.debug("Window state saved")
end

function SettingsManager:SaveAppearance(appearance)
	local config = self:GetConfig()
	if not config.appearance then
		config.appearance = {}
	end
	
	for key, value in pairs(appearance) do
		config.appearance[key] = value
	end
	
	addon.log.debug("Appearance settings saved")
end

function SettingsManager:SetSetting(category, key, value)
	local config = self:GetConfig()
	if not config[category] then
		config[category] = {}
	end
	
	config[category][key] = value
	addon.log.debug("Setting saved: " .. category .. "." .. key)
end

-- ============================================================================
-- Configuration Export/Import
-- ============================================================================

function SettingsManager:ExportConfig()
	local config = self:GetConfig()
	return config
end

function SettingsManager:ImportConfig(newConfig)
	if not newConfig or type(newConfig) ~= "table" then
		addon.log.error("Invalid configuration data for import")
		return false
	end
	
	-- Apply imported config
	self:ApplyDefaults(newConfig, DEFAULT_CONFIG)
	SDIT_Config = newConfig
	
	addon.log.info("Configuration imported successfully")
	return true
end

-- ============================================================================
-- Configuration Reset
-- ============================================================================

function SettingsManager:ResetToDefaults()
	local newConfig = {}
	self:ApplyDefaults(newConfig, DEFAULT_CONFIG)
	SDIT_Config = newConfig
	
	addon.log.info("Configuration reset to defaults")
	return newConfig
end

function SettingsManager:ResetCategory(category)
	local config = self:GetConfig()
	if DEFAULT_CONFIG[category] then
		config[category] = {}
		self:ApplyDefaults(config[category], DEFAULT_CONFIG[category])
		addon.log.info("Category reset: " .. category)
		return true
	end
	return false
end

-- ============================================================================
-- Configuration Validation
-- ============================================================================

function SettingsManager:ValidateConfig()
	local config = self:GetConfig()
	local issues = {}
	
	local function outOfRange(value, min, max)
		return type(value) ~= "number" or value < min or value > max
	end
	
	-- Validate window sizes
	if outOfRange(config.window.width, 300, 1200) then
		table.insert(issues, "Window width out of valid range (300-1200)")
		config.window.width = DEFAULT_CONFIG.window.width
	end
	
	if outOfRange(config.window.height, 400, 1600) then
		table.insert(issues, "Window height out of valid range (400-1600)")
		config.window.height = DEFAULT_CONFIG.window.height
	end
	
	-- Validate border width
	if outOfRange(config.window.borderWidth, 1, 10) then
		table.insert(issues, "Border width out of valid range (1-10)")
		config.window.borderWidth = 2
	end
	
	-- Validate opacity
	if outOfRange(config.window.opacity, 0.1, 1.0) then
		table.insert(issues, "Opacity out of valid range (0.1-1.0)")
		config.window.opacity = 0.9
	end
	
	-- Validate font size
	if outOfRange(config.appearance.fontSize, 8, 24) then
		table.insert(issues, "Font size out of valid range (8-24)")
		config.appearance.fontSize = 12
	end
	
	if #issues > 0 then
		addon.log.warn("Configuration validation found " .. #issues .. " issues, corrected")
	else
		addon.log.debug("Configuration validation passed")
	end
	
	return #issues == 0, issues
end

-- ============================================================================
-- Public API
-- ============================================================================

addon.SettingsManager = SettingsManager

addon.log.debug("Settings Manager module loaded")
