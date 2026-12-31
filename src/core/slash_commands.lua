-- SlowedDownInviteTool - Slash Commands Handler
-- Processes /sdtools; the commands of the former name stay available for a transition period

local addonName, addon = ...

local SLASH_ALIASES = { "/sdtools", "/sdit", "/sdi", "/sloweddowninvitetool" }

local function GetMetadata(field, default)
	local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	return (getMetadata and getMetadata(addonName, field)) or default
end

-- Opens the main window; `action` is "Toggle" (default), "Show" or "Hide".
local function OpenWindow(action)
	return addon.UI:Open("core.settings", action or "Toggle")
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
	print("|cFF00FF00/sdtools|r - " .. L.SLASH_TOGGLE)
	print("|cFF00FF00/sdtools config|r - " .. L.SLASH_CONFIG)
	print("|cFF00FF00/sdtools show|r - " .. L.SLASH_SHOW)
	print("|cFF00FF00/sdtools hide|r - " .. L.SLASH_HIDE)
	print("|cFF00FF00/sdtools daily|r - " .. L.SLASH_DAILY)
	print("|cFF00FF00/sdtools alert|r - " .. L.SLASH_ALERT)
	print("|cFF00FF00/sdtools status|r - " .. L.SLASH_STATUS)
	print("|cFF00FF00/sdtools version|r - " .. L.SLASH_VERSION)
	print("|cFF00FF00/sdtools debug|r - " .. L.SLASH_DEBUG)
	print("|cFF00FF00/sdtools help|r - " .. L.SLASH_HELP_CMD)
end

local function ProcessCommand(msg, editBox)
	local L = addon.L
	msg = (msg or ""):match("^%s*(.-)%s*$"):lower()
	
	local cmd = msg:match("^(%S*)")
	
	if cmd == "" or cmd == "toggle" then
		OpenWindow("Toggle")
		
	elseif cmd == "help" then
		PrintHelp()
		
	elseif cmd == "config" or cmd == "cfg" or cmd == "settings" then
		if addon.UI:IsAvailable("core.options") then
			addon.UI:Open("core.options")
		else
			print("|cFFFFD700" .. L.SLASH_CONFIG_UNAVAILABLE .. "|r")
			addon.log.info("Configuration UI not available")
		end
		
	elseif cmd == "show" or cmd == "open" then
		OpenWindow("Show")
		
	elseif cmd == "hide" or cmd == "close" then
		OpenWindow("Hide")
		
	elseif cmd == "daily" then
		if not addon.UI:Open("news.daily") then
			print("|cFFFFD700" .. L.SLASH_DAILY_UNAVAILABLE .. "|r")
		end
		
	elseif cmd == "alert" then
		if not addon.UI:Open("alerts.test") then
			print("|cFFFFD700" .. L.SLASH_ALERT_UNAVAILABLE .. "|r")
		end
		
	elseif cmd == "status" then
		addon.core.PrintStatus()
		
	elseif cmd == "version" then
		local version = GetMetadata("Version", "0.1.0")
		local author = GetMetadata("Author", "SlowedDown Dev Team")
		print("|cFFFFFFFF" .. L.ADDON_NAME .. "|r v" .. version .. " by |cFF00FF00" .. author .. "|r")
		
	elseif cmd == "debug" then
		addon.DEBUG = not addon.DEBUG
		local state = addon.DEBUG and L.STATE_ENABLED or L.STATE_DISABLED
		print(string.format("[%s] " .. L.SLASH_DEBUG_STATE, L.ADDON_NAME, state))
		
	else
		print("|cFFFFD700" .. string.format(L.SLASH_UNKNOWN, msg) .. "|r")
		print("|cFFFFD700" .. L.SLASH_HELP .. "|r")
	end
end

addon.core.ProcessCommand = ProcessCommand
addon.core.OpenWindow = OpenWindow
addon.core.RegisterSlashCommands = RegisterSlashCommands

RegisterSlashCommands()

addon.log.debug("Slash commands module loaded (/sdtools)")
