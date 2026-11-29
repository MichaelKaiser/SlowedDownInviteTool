-- SlowedDownInviteTool - Slash Commands Handler
-- Processes /sdit and /sdi commands

local addonName, addon = ...

local SLASH_ALIASES = { "/sdit", "/sdi", "/sloweddowninvitetool" }

local function GetMetadata(field, default)
	local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	return (getMetadata and getMetadata(addonName, field)) or default
end

-- Returns the main window instance, creating it on first use when `create` is true.
local function GetMainWindow(create)
	if addon.mainWindow then
		return addon.mainWindow
	end
	
	if not create or not addon.MainWindow or not addon.MainWindow.new then
		return nil
	end
	
	local window = addon.MainWindow:new()
	window:Initialize()
	addon.mainWindow = window
	
	if addon.ConfigUI and addon.ConfigUI.ApplyToWindow then
		addon.ConfigUI:ApplyToWindow(window)
	end
	
	-- Bring back the group imported before the last reload; a broken save must not block the window
	if window.RestoreImportedData then
		local restored, restoreError = pcall(window.RestoreImportedData, window)
		if not restored then
			addon.log.error("Could not restore the saved import: %s", tostring(restoreError))
		end
	end
	
	-- Frames are shown on creation, so hide the window again; the caller decides about showing it.
	-- Otherwise the first Toggle would close the window that was just created.
	window:Hide()
	
	return window
end

local function RegisterSlashCommands()
	for index, alias in ipairs(SLASH_ALIASES) do
		_G["SLASH_SDIT" .. index] = alias
	end
	
	SlashCmdList["SDIT"] = addon.core.ProcessCommand
end

local function PrintHelp()
	local L = addon.L
	local title = GetMetadata("Title", addonName)
	local version = GetMetadata("Version", "0.1.0")
	
	print("|cFFFFFFFF" .. title .. " v" .. version .. "|r")
	print("|cFF00FF00/sdit|r - " .. L.SLASH_TOGGLE)
	print("|cFF00FF00/sdit config|r - " .. L.SLASH_CONFIG)
	print("|cFF00FF00/sdit show|r - " .. L.SLASH_SHOW)
	print("|cFF00FF00/sdit hide|r - " .. L.SLASH_HIDE)
	print("|cFF00FF00/sdit status|r - " .. L.SLASH_STATUS)
	print("|cFF00FF00/sdit version|r - " .. L.SLASH_VERSION)
	print("|cFF00FF00/sdit debug|r - " .. L.SLASH_DEBUG)
	print("|cFF00FF00/sdit help|r - " .. L.SLASH_HELP_CMD)
end

local function WithMainWindow(action)
	local window = GetMainWindow(true)
	
	if not window or not window.frame then
		print("|cFFFF0000" .. addon.L.SLASH_WINDOW_UNAVAILABLE .. "|r")
		addon.log.error("Main window not available")
		return false
	end
	
	window[action](window)
	return true
end

local function ProcessCommand(msg, editBox)
	local L = addon.L
	msg = (msg or ""):match("^%s*(.-)%s*$"):lower()
	
	local cmd = msg:match("^(%S*)")
	
	if cmd == "" or cmd == "toggle" then
		WithMainWindow("Toggle")
		
	elseif cmd == "help" then
		PrintHelp()
		
	elseif cmd == "config" or cmd == "cfg" or cmd == "settings" then
		if addon.ConfigUI and addon.ConfigUI.OpenConfig then
			addon.ConfigUI:OpenConfig()
		else
			print("|cFFFFD700" .. L.SLASH_CONFIG_UNAVAILABLE .. "|r")
			addon.log.info("Configuration UI not available")
		end
		
	elseif cmd == "show" or cmd == "open" then
		WithMainWindow("Show")
		
	elseif cmd == "hide" or cmd == "close" then
		local window = GetMainWindow(false)
		if window and window.frame then
			window:Hide()
		end
		
	elseif cmd == "status" then
		addon.core.PrintStatus()
		
	elseif cmd == "version" then
		local version = GetMetadata("Version", "0.1.0")
		local author = GetMetadata("Author", "SlowedDown Dev Team")
		print("|cFFFFFFFF" .. addonName .. "|r v" .. version .. " by |cFF00FF00" .. author .. "|r")
		
	elseif cmd == "debug" then
		addon.DEBUG = not addon.DEBUG
		local state = addon.DEBUG and L.STATE_ENABLED or L.STATE_DISABLED
		print(string.format("[%s] " .. L.SLASH_DEBUG_STATE, addonName, state))
		
	else
		print("|cFFFFD700" .. string.format(L.SLASH_UNKNOWN, msg) .. "|r")
		print("|cFFFFD700" .. L.SLASH_HELP .. "|r")
	end
end

addon.core.ProcessCommand = ProcessCommand
addon.core.GetMainWindow = GetMainWindow
addon.core.RegisterSlashCommands = RegisterSlashCommands

-- main.lua (loaded after this file) registers its own /sdit handler, so the
-- command router calls RegisterSlashCommands again once all files are loaded.
RegisterSlashCommands()

addon.log.debug("Slash commands module loaded (/sdit, /sdi)")
