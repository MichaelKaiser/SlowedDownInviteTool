-- SlowedDownInviteTool - Command Router
-- Central integration point for minimap button and slash commands

local addonName, addon = ...

local function InitializeCommands()
	if addon.ConfigUI and addon.ConfigUI.Init then
		addon.ConfigUI:Init()
	end
	
	if addon.MinimapButton and addon.MinimapButton.Init then
		addon.MinimapButton.Init()
	else
		addon.log.warn("Minimap button module not available")
	end

	-- Roles first: they decide which modules are available
	addon.Roles:Start()
	addon.Modules:Start()
	addon.ModuleAccess:Start()
	
	addon.log.debug("Command Router initialized")
end

local lifecycleFrame = CreateFrame("Frame")
lifecycleFrame:RegisterEvent("ADDON_LOADED")
lifecycleFrame:SetScript("OnEvent", function(self, event, loadedAddonName)
	if event ~= "ADDON_LOADED" or loadedAddonName ~= addonName then
		return
	end
	
	-- All files are loaded now; make sure our handler is the one bound to the commands
	addon.core.RegisterSlashCommands()
	
	if (IsLoggedIn or IsPlayerLoggedIn)() then
		InitializeCommands()
	else
		local loginFrame = CreateFrame("Frame")
		loginFrame:RegisterEvent("PLAYER_LOGIN")
		loginFrame:SetScript("OnEvent", function(loginSelf, loginEvent)
			if loginEvent == "PLAYER_LOGIN" then
				InitializeCommands()
				loginSelf:UnregisterAllEvents()
			end
		end)
	end
	
	self:UnregisterAllEvents()
end)

addon.core.InitializeCommands = InitializeCommands

addon.log.debug("Command Router module loaded")
