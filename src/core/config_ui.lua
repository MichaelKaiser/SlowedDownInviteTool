-- SlowedDownInviteTool - Configuration UI Module
-- Blizzard Interface Integration using AceConfig-3.0

local addonName, addon = ...

local ConfigUI = {}
local AceConfig = LibStub:GetLibrary("AceConfig-3.0", true)
local AceConfigDialog = LibStub:GetLibrary("AceConfigDialog-3.0", true)

-- ============================================================================
-- Configuration Schema Definition
-- ============================================================================

local function CreateConfigOptions()
	return {
		name = GetAddOnMetadata(addonName, "Title") or "SlowedDownInviteTool",
		handler = ConfigUI,
		type = "group",
		args = {
			general = {
				order = 1,
				name = "Allgemein",
				type = "group",
				args = {
					minimapButton = {
						order = 1,
						name = "Minimap-Button anzeigen",
						desc = "Minimap-Button für schnellen Zugriff anzeigen",
						type = "toggle",
						get = "GetMinimapButton",
						set = "SetMinimapButton",
					},
					windowLocked = {
						order = 2,
						name = "Fenster sperren",
						desc = "Fenster-Position mit Maus fixieren",
						type = "toggle",
						get = "GetWindowLocked",
						set = "SetWindowLocked",
					},
					debugMode = {
						order = 3,
						name = "Debug-Modus",
						desc = "Detaillierte Logging-Ausgabe aktivieren",
						type = "toggle",
						get = "GetDebugMode",
						set = "SetDebugMode",
					},
				},
			},
			
			window = {
				order = 2,
				name = "Fenster",
				type = "group",
				args = {
					windowWidth = {
						order = 1,
						name = "Fenster-Breite",
						desc = "Breite des Hauptfensters in Pixeln",
						type = "range",
						min = 300,
						max = 1200,
						step = 10,
						get = "GetWindowWidth",
						set = "SetWindowWidth",
					},
					windowHeight = {
						order = 2,
						name = "Fenster-Höhe",
						desc = "Höhe des Hauptfensters in Pixeln",
						type = "range",
						min = 400,
						max = 1600,
						step = 10,
						get = "GetWindowHeight",
						set = "SetWindowHeight",
					},
					borderWidth = {
						order = 3,
						name = "Rahmen-Breite",
						desc = "Breite des Fenster-Rahmens in Pixeln",
						type = "range",
						min = 1,
						max = 10,
						step = 1,
						get = "GetBorderWidth",
						set = "SetBorderWidth",
					},
					windowOpacity = {
						order = 4,
						name = "Fenster-Transparenz",
						desc = "Transparenz des Hauptfensters",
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
				name = "Aussehen",
				type = "group",
				args = {
					backgroundColor = {
						order = 1,
						name = "Hintergrund-Farbe",
						desc = "Farbe des Fenster-Hintergrunds",
						type = "color",
						hasAlpha = true,
						get = "GetBackgroundColor",
						set = "SetBackgroundColor",
					},
					fontSize = {
						order = 2,
						name = "Schriftgröße",
						desc = "Größe der UI-Schrift",
						type = "range",
						min = 8,
						max = 24,
						step = 1,
						get = "GetFontSize",
						set = "SetFontSize",
					},
					fontName = {
						order = 3,
						name = "Schriftart",
						desc = "Schriftart für UI-Elemente",
						type = "select",
						values = {
							frizqt = "FRIZQT__.TTF (Standard)",
							arialnarrow = "ArialNarrow (Kompakt)",
							skurri = "Skurri (Groß)",
							morpheus = "MorpheusUI (Modern)",
						},
						get = "GetFontName",
						set = "SetFontName",
					},
				},
			},
			
			profile = {
				order = 4,
				name = "Profile",
				type = "group",
				args = {
					profileInfo = {
						order = 1,
						name = "Profil-Informationen",
						type = "description",
						fontSize = "medium",
					},
					profileName = {
						order = 2,
						name = "Aktuelles Profil",
						desc = "Pro Charakter gespeicherte Einstellungen",
						type = "toggle",
						get = "GetProfilePerChar",
						set = "SetProfilePerChar",
					},
				},
			},
		},
	}
end

-- ============================================================================
-- Configuration Getters
-- ============================================================================

function ConfigUI:GetMinimapButton()
	return addon.config.minimap.show or true
end

function ConfigUI:GetWindowLocked()
	return addon.config.window.locked or false
end

function ConfigUI:GetDebugMode()
	return addon.DEBUG or false
end

function ConfigUI:GetWindowWidth()
	return addon.config.window.width or 400
end

function ConfigUI:GetWindowHeight()
	return addon.config.window.height or 600
end

function ConfigUI:GetBorderWidth()
	return addon.config.window.borderWidth or 2
end

function ConfigUI:GetWindowOpacity()
	return addon.config.window.opacity or 0.9
end

function ConfigUI:GetBackgroundColor()
	local bgColor = addon.config.appearance.backgroundColor or {r=0.1, g=0.1, b=0.1, a=0.9}
	return bgColor.r, bgColor.g, bgColor.b, bgColor.a
end

function ConfigUI:GetFontSize()
	return addon.config.appearance.fontSize or 12
end

function ConfigUI:GetFontName()
	return addon.config.appearance.fontName or "frizqt"
end

function ConfigUI:GetProfilePerChar()
	return addon.config.profilePerChar or true
end

-- ============================================================================
-- Configuration Setters
-- ============================================================================

function ConfigUI:SetMinimapButton(info, value)
	addon.config.minimap.show = value
	addon.log.debug("Minimap button visibility: " .. tostring(value))
	
	-- Refresh minimap button visibility
	if addon.MinimapButton and addon.MinimapButton.Init then
		addon.MinimapButton.Init()
	end
end

function ConfigUI:SetWindowLocked(info, value)
	addon.config.window.locked = value
	addon.log.debug("Window locked: " .. tostring(value))
	
	-- Apply lock state to main window
	if addon.MainWindow and addon.MainWindow.frame then
		if value then
			addon.MainWindow.frame:SetMovable(false)
		else
			addon.MainWindow.frame:SetMovable(true)
		end
	end
end

function ConfigUI:SetDebugMode(info, value)
	addon.DEBUG = value
	addon.log.debug("Debug mode: " .. tostring(value))
end

function ConfigUI:SetWindowWidth(info, value)
	addon.config.window.width = value
	addon.log.debug("Window width set to: " .. value)
	
	if addon.MainWindow and addon.MainWindow.frame then
		addon.MainWindow.frame:SetWidth(value)
	end
end

function ConfigUI:SetWindowHeight(info, value)
	addon.config.window.height = value
	addon.log.debug("Window height set to: " .. value)
	
	if addon.MainWindow and addon.MainWindow.frame then
		addon.MainWindow.frame:SetHeight(value)
	end
end

function ConfigUI:SetBorderWidth(info, value)
	addon.config.window.borderWidth = value
	addon.log.debug("Border width set to: " .. value)
	
	-- Apply border width to main window
	if addon.MainWindow and addon.MainWindow.frame then
		local backdrop = addon.MainWindow.frame:GetBackdrop()
		if backdrop then
			backdrop.edgeSize = value
			addon.MainWindow.frame:SetBackdrop(backdrop)
		end
	end
end

function ConfigUI:SetWindowOpacity(info, value)
	addon.config.window.opacity = value
	addon.log.debug("Window opacity set to: " .. value)
	
	if addon.MainWindow and addon.MainWindow.frame then
		addon.MainWindow.frame:SetAlpha(value)
	end
end

function ConfigUI:SetBackgroundColor(info, r, g, b, a)
	addon.config.appearance.backgroundColor = {r=r, g=g, b=b, a=a}
	addon.log.debug("Background color set")
	
	-- Apply color to main window
	if addon.MainWindow and addon.MainWindow.frame then
		local backdrop = addon.MainWindow.frame:GetBackdrop()
		if backdrop then
			backdrop.bgFile = "Interface\\Tooltips\\UI-Tooltip-Background"
			addon.MainWindow.frame:SetBackdropColor(r, g, b, a)
		end
	end
end

function ConfigUI:SetFontSize(info, value)
	addon.config.appearance.fontSize = value
	addon.log.debug("Font size set to: " .. value)
end

function ConfigUI:SetFontName(info, value)
	addon.config.appearance.fontName = value
	addon.log.debug("Font name set to: " .. value)
end

function ConfigUI:SetProfilePerChar(info, value)
	addon.config.profilePerChar = value
	addon.log.debug("Profile per character: " .. tostring(value))
end

-- ============================================================================
-- Configuration Dialog Management
-- ============================================================================

function ConfigUI:OpenConfig()
	if not AceConfig or not AceConfigDialog then
		addon.log.error("AceConfig libraries not available")
		print("|cFFFF0000SlowedDownInviteTool:|r Konfigurationsmodule nicht verfügbar")
		return
	end
	
	local options = CreateConfigOptions()
	AceConfig:RegisterOptionsTable(addonName, options)
	AceConfigDialog:Open(addonName)
	addon.log.info("Configuration dialog opened")
end

function ConfigUI:CloseConfig()
	if AceConfigDialog then
		AceConfigDialog:Close(addonName)
		addon.log.info("Configuration dialog closed")
	end
end

-- ============================================================================
-- Slash Command Integration
-- ============================================================================

local function RegisterConfigCommand()
	if not SlashCmdList["SDIT"] then
		return
	end
	
	-- Hook into existing command processor
	-- This will be called from slash_commands.lua when "config" is invoked
	addon.log.debug("Configuration command registered")
end

-- ============================================================================
-- Initialization
-- ============================================================================

function ConfigUI:Init()
	if not AceConfig or not AceConfigDialog then
		addon.log.warn("AceConfig-3.0 or AceConfigDialog-3.0 not available, config UI disabled")
		return false
	end
	
	RegisterConfigCommand()
	addon.log.info("Configuration UI initialized")
	return true
end

ConfigUI.OpenConfig = ConfigUI.OpenConfig
ConfigUI.CloseConfig = ConfigUI.CloseConfig

addon.ConfigUI = ConfigUI
addon.log.debug("Config UI module loaded")
