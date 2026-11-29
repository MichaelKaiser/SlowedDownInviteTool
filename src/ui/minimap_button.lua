-- SlowedDownInviteTool - Minimap Button Component
-- Manages minimap button integration using LibDBIcon-1.0

local addonName, addon = ...

-- Check if LibDBIcon is available
local LibDBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)
local LibDataBroker = LibStub:GetLibrary("LibDataBroker-1.1", true)

if not LibDBIcon or not LibDataBroker then
	addon.log.warn("LibDBIcon or LibDataBroker not available, minimap button will be limited")
end

-- Database structure for LibDBIcon
local minimapDB = {
	name = "SlowedDownInviteTool",
	type = "data source",
	icon = 134400, -- Default minimap icon
	OnClick = function(self, button)
		if button == "LeftButton" then
			-- Left click: toggle main window
			if addon.MainWindow and addon.MainWindow.frame then
				if addon.MainWindow.frame:IsVisible() then
					addon.MainWindow:Toggle()
				else
					addon.MainWindow:Show()
				end
			end
		elseif button == "RightButton" then
			-- Right click: open config (placeholder for Phase 9)
			addon.log.info("Configuration will be available in Phase 9")
		end
	end,
	OnTooltip = function(self)
		if GameTooltip then
			local title = GetAddOnMetadata(addonName, "Title") or "SlowedDownInviteTool"
			local version = GetAddOnMetadata(addonName, "Version") or "0.1.0"
			GameTooltip:AddLine(title .. " v" .. version)
			GameTooltip:AddLine("|cFFBFFFFF/sdit|r - Toggle window")
			GameTooltip:AddLine("|cFFBFFFFF/sdit config|r - Configuration")
			GameTooltip:Show()
		end
	end,
}

local function InitMinimapButton()
	if LibDataBroker and LibDBIcon then
		local dataObject = LibDataBroker:NewDataObject("SlowedDownInviteTool", minimapDB)
		LibDBIcon:Register("SlowedDownInviteTool", dataObject, addon.config.minimap or {})
		addon.log.debug("Minimap button registered with LibDBIcon")
	else
		addon.log.warn("Minimap button initialization failed - libraries unavailable")
	end
end

addon.MinimapButton = {
	Init = InitMinimapButton,
}

