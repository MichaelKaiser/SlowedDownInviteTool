-- SlowedDownInviteTool - Command Router
-- Central integration point for minimap button and slash commands

local addonName, addon = ...

local function InitializeCommands()
	-- Initialize minimap button if library is available
	if addon.MinimapButton and addon.MinimapButton.Init then
		addon.MinimapButton.Init()
		addon.log.debug("Minimap button initialized")
	else
		addon.log.warn("Minimap button module not available")
	end
	
	-- Slash commands are auto-initialized via module load
	addon.log.debug("Command Router initialized")
end

-- Hook into addon initialization
local lifecycleFrame = CreateFrame("Frame")
lifecycleFrame:RegisterEvent("ADDON_LOADED")
lifecycleFrame:SetScript("OnEvent", function(self, event, addon_name)
	if event == "ADDON_LOADED" and addon_name == addonName then
		-- Initialize commands after all modules are loaded
		if IsPlayerLoggedIn() then
			InitializeCommands()
		else
			local checkFrame = CreateFrame("Frame")
			checkFrame:RegisterEvent("PLAYER_LOGIN")
			checkFrame:SetScript("OnEvent", function(self2, event2)
				if event2 == "PLAYER_LOGIN" then
					InitializeCommands()
					self2:UnregisterAllEvents()
				end
			end)
		end
		self:UnregisterAllEvents()
	end
end)

addon.log.debug("Command Router module loaded")

