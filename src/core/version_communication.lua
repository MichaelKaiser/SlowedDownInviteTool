-- SlowedDownInviteTool - Guild Addon Channel Version Discovery
--   VERSION_REQUEST          who runs which version?
--   VERSION:<version>        answer of every client
--   MODULES:1:<id>,<id>,...  active modules, sent after VERSION and when they change; "1" is the
--                            format of the list, and no entry means no module is active
-- Module states are a message of their own: released clients only accept "VERSION:<version>" and
-- ignore unknown types. Without a readable MODULES message the modules of a player are unknown.

local addonName, addon = ...

local PREFIX = addon.Comm.PREFIX
local REQUEST_MESSAGE = "VERSION_REQUEST"
local RESPONSE_PREFIX = "VERSION:"
local MODULES_PREFIX = "MODULES:1:"
-- Limit of the client for one addon message
local MAX_MESSAGE_LENGTH = 255
-- Every request makes each online member answer with two messages
local REQUEST_INTERVAL = 10
-- Several module switches in a row are reported once
local ANNOUNCE_DELAY = 2

local VersionCommunication = {
    versions = {},
    modules = {},
    offline = {},
    onVersionsChanged = nil,
}

local function GetShortName(name)
    return name and (name:match("^([^%-]+)") or name)
end

-- Returns nil while the own modules are not known yet.
local function BuildModulesMessage()
    if not addon.Modules.started then
        return nil
    end
    local active = {}
    for _, id in ipairs(addon.Modules:GetIds()) do
        if addon.Modules:IsActive(id) then
            active[#active + 1] = id
        end
    end
    local message = MODULES_PREFIX .. table.concat(active, ",")
    -- A cut off list would claim that the missing modules are inactive
    return #message <= MAX_MESSAGE_LENGTH and message or nil
end

-- Ids this client does not know (newer versions) are kept.
local function ParseModules(message)
    local list = message:match("^MODULES:1:([a-z,]*)$")
    if not list then
        return nil
    end
    local ids = {}
    for id in list:gmatch("[^,]+") do
        if not addon.Modules:IsValidId(id) then
            return nil
        end
        ids[#ids + 1] = id
    end
    return ids
end

-- entry.modules is nil when unknown (e.g. older versions) and empty when no module is active.
function VersionCommunication:GetVersions()
    local versions = {}
    for characterName, version in pairs(self.versions) do
        versions[#versions + 1] = {
            name = characterName,
            version = version,
            modules = self.modules[characterName],
            offline = self.offline[characterName] == true,
        }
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
        return self:_Answer()
    end
    if type(message) ~= "string" then
        return false
    end

    local characterName = GetShortName(sender)
    local version = message:match("^VERSION:([%w%.%-]+)$")
    if version then
        self.versions[characterName] = version
        -- The player may have changed to an older version; MODULES follows otherwise
        self.modules[characterName] = nil
    else
        local modules = ParseModules(message)
        if not modules then
            return false
        end
        self.modules[characterName] = modules
    end

    self.offline[characterName] = nil
    self:_NotifyVersionsChanged()
    return true
end

function VersionCommunication:_Answer()
    local sent = addon.Comm:Send(RESPONSE_PREFIX .. tostring(addon.VERSION))
    local modules = BuildModulesMessage()
    if modules then
        addon.Comm:Send(modules)
    end
    -- false: answered without modules, so they are reported as soon as they are known
    self.reportedModules = modules or false
    return sent
end

-- Players who got an answer before would keep showing the old modules.
function VersionCommunication:_OnModulesChanged()
    if self.reportedModules == nil or self.announcePending then
        return
    end
    self.announcePending = true
    C_Timer.After(ANNOUNCE_DELAY, function()
        self.announcePending = false
        local modules = BuildModulesMessage()
        if modules and modules ~= self.reportedModules and IsInGuild() and addon.Comm:Send(modules) then
            self.reportedModules = modules
        end
    end)
end

-- Marks listed players the roster shows as offline; their last answer stays listed.
function VersionCommunication:_UpdateOnlineState()
    if not next(self.versions) or not GetNumGuildMembers or not GetGuildRosterInfo then
        return
    end
    local online = {}
    for index = 1, (GetNumGuildMembers()) or 0 do
        local name, _, _, _, _, _, _, _, isOnline = GetGuildRosterInfo(index)
        if name then
            name = GetShortName(name)
            online[name] = online[name] or (isOnline and true or false)
        end
    end

    local changed = false
    for characterName in pairs(self.versions) do
        local offline = online[characterName] == false
        if offline ~= (self.offline[characterName] == true) then
            self.offline[characterName] = offline or nil
            changed = true
        end
    end
    if changed then
        self:_NotifyVersionsChanged()
    end
end

-- Answers may arrive late; they are added whenever they come in.
function VersionCommunication:RequestVersions()
    if not IsInGuild or not IsInGuild() then
        return false, "not_in_guild"
    end
    if not addon.Comm:RegisterPrefix() then
        return false, "unavailable"
    end

    -- Brings the online states up to date
    if C_GuildInfo and C_GuildInfo.GuildRoster then
        C_GuildInfo.GuildRoster()
    end
    -- A recent request is still being answered: keep its list instead of asking everybody again
    if self.requestedAt and GetTime() - self.requestedAt < REQUEST_INTERVAL then
        return true
    end

    self.versions, self.modules, self.offline = {}, {}, {}
    self:_NotifyVersionsChanged()

    if not addon.Comm:Send(REQUEST_MESSAGE) then
        return false, "unavailable"
    end
    self.requestedAt = GetTime()
    return true
end

local function ReceiveMessage(sender, message)
    VersionCommunication:HandleMessage(PREFIX, message, "GUILD", sender)
end

addon.Comm:Register("core.versions", REQUEST_MESSAGE, ReceiveMessage)
addon.Comm:Register("core.versions", "VERSION", ReceiveMessage)
addon.Comm:Register("core.versions", "MODULES", ReceiveMessage)

addon.events:Register("core.versions", "MODULES_CHANGED", function()
    VersionCommunication:_OnModulesChanged()
end)
addon.events:Register("core.versions", "GUILD_ROSTER_CHANGED", function()
    VersionCommunication:_UpdateOnlineState()
end)

VersionCommunication.PREFIX = PREFIX
addon.VersionCommunication = VersionCommunication
addon.core.VersionCommunication = VersionCommunication

return VersionCommunication
