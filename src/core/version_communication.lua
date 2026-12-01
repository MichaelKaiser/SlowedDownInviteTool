-- SlowedDownInviteTool - Guild Addon Channel Version Discovery

local addonName, addon = ...

local PREFIX = "SDIT"
local REQUEST_MESSAGE = "VERSION_REQUEST"
local RESPONSE_PREFIX = "VERSION:"

local VersionCommunication = {
    versions = {},
    onVersionsChanged = nil,
}

local function GetShortName(name)
    return name and (name:match("^([^%-]+)") or name)
end

local function RegisterPrefix()
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix
        or RegisterAddonMessagePrefix
    if not register then
        return true
    end

    local ok, result = pcall(register, PREFIX)
    if not ok or result == false then
        addon.log.error("Could not register addon message prefix %s: %s", PREFIX, tostring(result))
        return false
    end
    return true
end

local function SendAddonMessage(message, channel, target)
    local send = C_ChatInfo and C_ChatInfo.SendAddonMessage or _G.SendAddonMessage
    if not send then
        return false
    end

    local ok, result = pcall(send, PREFIX, message, channel, target)
    if not ok or result == false then
        addon.log.error("Could not send addon channel message: %s", tostring(result))
        return false
    end
    return true
end

function VersionCommunication:GetVersions()
    local versions = {}
    for characterName, version in pairs(self.versions) do
        versions[#versions + 1] = { name = characterName, version = version }
    end
    table.sort(versions, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    return versions
end

function VersionCommunication:SetOnVersionsChanged(callback)
    self.onVersionsChanged = callback
end

function VersionCommunication:_NotifyVersionsChanged()
    if self.onVersionsChanged then
        self.onVersionsChanged(self:GetVersions())
    end
end

function VersionCommunication:HandleMessage(prefix, message, channel, sender)
    if prefix ~= PREFIX or not sender then
        return false
    end

    if channel ~= "GUILD" then
        return false
    end

    -- Answers go to the guild channel as well: the requester (including the sender of the request)
    -- receives them with the sender's full character name, e.g. "Vorname Nachname" on Forever.
    if message == REQUEST_MESSAGE then
        return SendAddonMessage(RESPONSE_PREFIX .. tostring(addon.VERSION), "GUILD")
    end

    local version = type(message) == "string" and message:match("^VERSION:([%w%.%-]+)$")
    if not version then
        return false
    end

    local characterName = GetShortName(sender)
    self.versions[characterName] = version
    self:_NotifyVersionsChanged()
    return true
end

function VersionCommunication:RequestVersions()
    if not IsInGuild or not IsInGuild() then
        return false, "not_in_guild"
    end
    if not RegisterPrefix() then
        return false, "unavailable"
    end

    self.versions = {}
    self:_NotifyVersionsChanged()

    if not SendAddonMessage(REQUEST_MESSAGE, "GUILD") then
        return false, "unavailable"
    end
    return true
end

if CreateFrame then
    local messageFrame = CreateFrame("Frame")
    messageFrame:RegisterEvent("CHAT_MSG_ADDON")
    messageFrame:SetScript("OnEvent", function(_, _, prefix, message, channel, sender)
        VersionCommunication:HandleMessage(prefix, message, channel, sender)
    end)
    VersionCommunication.messageFrame = messageFrame
    RegisterPrefix()
end

VersionCommunication.PREFIX = PREFIX
addon.VersionCommunication = VersionCommunication
addon.core.VersionCommunication = VersionCommunication

return VersionCommunication
