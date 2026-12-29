-- SlowedDownInviteTool - Addon Channel
-- One frame, one prefix and one send queue for every message of the addon.

local addonName, addon = ...

local PREFIX = "SDIT"
-- Addon messages are throttled by the client, so queued messages are sent with a gap
local SEND_INTERVAL = 0.15

local Comm = {
    PREFIX = PREFIX,
    handlers = {},
    outbox = {},
    pumping = false,
}

-- Keeps the separators of the message formats out of free text
function Comm.Escape(text)
    return (tostring(text):gsub("[%%:;,|~%c]", function(char)
        return string.format("%%%02X", char:byte())
    end))
end

function Comm.Unescape(text)
    return (text:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end))
end

function Comm.Split(text, separator)
    local parts, start = {}, 1
    while true do
        local found = text:find(separator, start, true)
        if not found then
            parts[#parts + 1] = text:sub(start)
            return parts
        end
        parts[#parts + 1] = text:sub(start, found - 1)
        start = found + #separator
    end
end

local function SendNow(message)
    local send = C_ChatInfo and C_ChatInfo.SendAddonMessage or _G.SendAddonMessage
    if not send then
        return false
    end
    local ok, result = pcall(send, PREFIX, message, "GUILD")
    if not ok or result == false then
        addon.log.error("Could not send addon channel message: %s", tostring(result))
        return false
    end
    return true
end

function Comm:RegisterPrefix()
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or _G.RegisterAddonMessagePrefix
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

-- The message type is everything before the first ":". handler(sender, message)
function Comm:Register(owner, messageType, handler)
    self.handlers[messageType] = { owner = owner, handler = handler }
end

function Comm:UnregisterAll(owner)
    for messageType, entry in pairs(self.handlers) do
        if entry.owner == owner or entry.owner:sub(1, #owner + 1) == owner .. "." then
            self.handlers[messageType] = nil
        end
    end
end

function Comm:Dispatch(prefix, message, channel, sender)
    if prefix ~= PREFIX or channel ~= "GUILD" or type(message) ~= "string" or not sender then
        return false
    end
    local entry = self.handlers[message:match("^[^:]*")]
    if not entry then
        return false
    end
    local ok, err = pcall(entry.handler, sender, message)
    if not ok then
        addon.log.error("Error in addon message handler: %s", tostring(err))
    end
    return ok
end

-- Sends right away when the channel is idle and reports the result; otherwise the message is queued.
function Comm:Send(message)
    self.outbox[#self.outbox + 1] = message
    if self.pumping then
        return true
    end
    return self:_Pump()
end

function Comm:_Pump()
    self.pumping = true
    local sent = true
    while #self.outbox > 0 do
        sent = SendNow(table.remove(self.outbox, 1))
        if #self.outbox > 0 and _G.C_Timer and _G.C_Timer.After then
            _G.C_Timer.After(SEND_INTERVAL, function()
                self.pumping = false
                self:_Pump()
            end)
            return sent
        end
    end
    self.pumping = false
    return sent
end

if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:SetScript("OnEvent", function(_, _, prefix, message, channel, sender)
        Comm:Dispatch(prefix, message, channel, sender)
    end)
    Comm:RegisterPrefix()
end

addon.Comm = Comm
addon.core.Comm = Comm
