-- SlowedDownInviteTool - Mapping Import
-- Parses and checks the JSON with the Discord ID to character assignments.

local addonName, addon = ...

addon.GuildManagement = addon.GuildManagement or {}

-- All imported assignments are confirmed. Returns the import result (see CharacterData:Import),
-- or nil and an error code: "empty", "invalid_json" (with the parser message), "invalid_format"
-- or "forbidden".
function addon.GuildManagement.ImportMappings(text)
    if type(text) ~= "string" or not text:match("%S") then
        return nil, "empty"
    end

    local data, parseError = addon.JSON:Decode(text)
    if data == nil then
        return nil, "invalid_json", parseError
    end

    local result, reason = addon.CharacterData:Import(data)
    if not result then
        return nil, reason
    end
    return result
end
