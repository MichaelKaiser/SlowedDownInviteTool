-- SlowedDownInviteTool - Slash Commands Handler
-- Processes /sdit and /sdi commands

local addonName, addon = ...

-- Register slash commands
SLASH_SDIT1 = "/sdit"
SLASH_SDIT2 = "/sdi"

local function ProcessCommand(msg, editBox)
	msg = msg:trim():lower()
	
	local cmd, args = msg:match("^(%S*)%s*(.*)$")
	cmd = cmd or ""
	
	if cmd == "" or cmd == "help" then
		-- Show help
		local title = GetAddOnMetadata(addonName, "Title") or "SlowedDownInviteTool"
		local version = GetAddOnMetadata(addonName, "Version") or "0.1.0"
		print("|cFFFFFFFF" .. title .. " v" .. version .. "|r")
		print("|cFF00FF00/sdit|r - Toggle main window")
		print("|cFF00FF00/sdit config|r - Open configuration (Phase 9)")
		print("|cFF00FF00/sdit show|r - Show window")
		print("|cFF00FF00/sdit hide|r - Hide window")
		print("|cFF00FF00/sdit status|r - Show addon status")
		print("|cFF00FF00/sdit help|r - Show this help")
		
	elseif cmd == "config" or cmd == "cfg" or cmd == "settings" then
		-- Configuration (Phase 9)
		if addon.ConfigUI and addon.ConfigUI.OpenConfig then
			addon.ConfigUI:OpenConfig()
		else
			print("|cFFFFD700Configuration UI not yet loaded (Phase 9)|r")
			addon.log.info("Configuration UI not available")
		end
		
	elseif cmd == "show" or cmd == "toggle" or cmd == "open" then
		-- Show/toggle main window
		if addon.MainWindow and addon.MainWindow.frame then
			addon.MainWindow:Show()
			addon.log.info("Main window shown")
		else
			print("|cFFFF0000Main window not initialized|r")
			addon.log.error("Main window not available")
		end
		
	elseif cmd == "hide" or cmd == "close" then
		-- Hide/close main window
		if addon.MainWindow and addon.MainWindow.frame then
			addon.MainWindow:Hide()
			addon.log.info("Main window hidden")
		else
			print("|cFFFF0000Main window not initialized|r")
		end
		
	elseif cmd == "status" then
		-- Show addon status
		addon.core.PrintStatus()
		
	elseif cmd == "version" then
		-- Show version
		local version = GetAddOnMetadata(addonName, "Version") or "0.1.0"
		local author = GetAddOnMetadata(addonName, "Author") or "SlowedDown Dev Team"
		print("|cFFFFFFFF" .. addonName .. "|r v" .. version .. " by |cFF00FF00" .. author .. "|r")
		
	else
		print("|cFFFFD700Unknown command: " .. msg .. "|r")
		print("|cFFFFD700Type |cFF00FF00/sdit help|cFFFFD700 for help|r")
	end
end

SlashCmdList["SDIT"] = ProcessCommand

addon.log.debug("Slash commands module loaded (/sdit, /sdi)")

