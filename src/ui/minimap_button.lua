-- SlowedDownInviteTool - Minimap Button Component
-- Manages minimap button integration using LibDBIcon-1.0

local addonName, addon = ...

local BUTTON_NAME = "SlowedDownInviteTool"

local registered = false

-- Libraries are optional; resolve them lazily so a missing LibStub never breaks addon loading.
local function GetLibrary(name)
	local libStub = _G.LibStub
	if not libStub then
		return nil
	end
	return libStub:GetLibrary(name, true)
end

local function GetMinimapSettings()
	return addon.SettingsManager:GetMinimapConfig()
end

local function OnClick(self, button)
	if button == "LeftButton" then
		addon.core.OpenInviteWindow("Toggle")
	elseif button == "RightButton" then
		addon.UI:Open("core.options")
	end
end

local function OnTooltip(tooltip)
	local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	local title = (getMetadata and getMetadata(addonName, "Title")) or addonName
	local version = (getMetadata and getMetadata(addonName, "Version")) or "0.1.0"
	
	tooltip:AddLine(title .. " v" .. version)
	tooltip:AddLine("|cFFBFFFFF" .. addon.L.MINIMAP_BUTTON_HINT .. "|r")
end

local function InitMinimapButton()
	local LibDBIcon = GetLibrary("LibDBIcon-1.0")
	local LibDataBroker = GetLibrary("LibDataBroker-1.1")
	
	if not LibDBIcon or not LibDataBroker then
		addon.log.warn("Minimap button initialization failed - libraries unavailable")
		return false
	end
	
	if registered then
		return true
	end
	
	local dataObject = LibDataBroker:NewDataObject(BUTTON_NAME, {
		type = "launcher",
		icon = addon.ASSET_PATH .. "minimap_icon.tga",
		OnClick = OnClick,
		OnTooltipShow = OnTooltip,
	})
	
	local settings = GetMinimapSettings()
	settings.hide = settings.show == false
	LibDBIcon:Register(BUTTON_NAME, dataObject, settings)
	registered = true
	
	addon.log.debug("Minimap button registered with LibDBIcon")
	return true
end

-- Applies the "show minimap button" setting to the registered button.
local function RefreshMinimapButton()
	if not registered then
		return InitMinimapButton()
	end
	
	local LibDBIcon = GetLibrary("LibDBIcon-1.0")
	local settings = GetMinimapSettings()
	settings.hide = settings.show == false
	
	if settings.hide then
		LibDBIcon:Hide(BUTTON_NAME)
	else
		LibDBIcon:Show(BUTTON_NAME)
	end
	return true
end

addon.MinimapButton = {
	Init = InitMinimapButton,
	Refresh = RefreshMinimapButton,
	OnClick = OnClick,
}

if addon.events then
	addon.events:Register("core.minimap", "CONFIG_CHANGED", function(_, section)
		if section == "minimap" then
			addon.MinimapButton.Refresh()
		end
	end)
end

addon.log.debug("Minimap button module loaded")
