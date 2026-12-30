-- SlowedDownInviteTool - Shared Tag Data
-- The modules' view of the tags: everybody may read, only the guild master defines tags, only
-- players with the right "guild.tags" give them to characters and only players with the right
-- "guild.alts" manage mains and twinks. Changes are shared with the guild.

local addonName, addon = ...

local TagData = {}

local function Database()
    return addon.TagDatabase
end

local function Share(record, ...)
    if record then
        addon.TagSync:Publish(record)
    end
    return record, ...
end

local function CanManageAlts()
    return addon.Roles:Can("guild.alts")
end

-- Completes the Discord assignments of a main and its twinks, see account_links.lua
local function LinkAccounts(characterName)
    if addon.AccountLinks then
        addon.AccountLinks:Reconcile({ characterName })
    end
end

function TagData:GetAltRole(characterName, rankIndex, tags)
    return Database():GetAltRole(characterName, rankIndex, tags)
end

function TagData:GetMain(characterName)
    return Database():GetMain(characterName)
end

function TagData:GetTwinks(mainName)
    return Database():GetTwinks(mainName)
end

-- main = nil removes the assignment, together with the Discord accounts shared with the main
function TagData:AssignTwink(twinkName, mainName)
    if not CanManageAlts() then
        return false, "forbidden"
    end
    local formerMain = Database():GetMain(twinkName)
    local record, reason = Share(Database():SetMain(twinkName, mainName))
    if record and mainName then
        LinkAccounts(twinkName)
    elseif record and formerMain and addon.AccountLinks then
        addon.AccountLinks:Unassigned(twinkName, formerMain)
    end
    return record ~= nil, reason
end

-- The twink becomes the main; its former main becomes a twink of it, and so do the other twinks.
function TagData:MakeMain(characterName)
    if not CanManageAlts() then
        return false, "forbidden"
    end
    local database = Database()
    local formerMain = database:GetMain(characterName)
    local twinks = formerMain and database:GetTwinks(formerMain) or {}

    Share(database:SetAltRole(characterName, "main"))
    Share(database:SetMain(characterName, nil))
    if formerMain then
        Share(database:SetAltRole(formerMain, "twink"))
        Share(database:SetMain(formerMain, characterName))
        for _, twink in ipairs(twinks) do
            if twink:lower() ~= characterName:lower() then
                Share(database:SetMain(twink, characterName))
            end
        end
    end
    LinkAccounts(characterName)
    return true
end

function TagData:GetTags()
    return Database():GetTags()
end

function TagData:GetTag(id)
    return Database():GetTag(id)
end

function TagData:GetCharacterTags(characterName)
    return Database():GetCharacterTags(characterName)
end

-- Returns true and the tag id, or false and a reason.
function TagData:SaveTag(definition)
    if not addon.Roles:Can("tags.manage") then
        return false, "forbidden"
    end
    local record, idOrReason = Share(Database():SaveTag(definition))
    return record ~= nil, idOrReason
end

function TagData:DeleteTag(id)
    if not addon.Roles:Can("tags.manage") then
        return false, "forbidden"
    end
    local record, reason = Share(Database():DeleteTag(id))
    return record ~= nil, reason
end

function TagData:SetCharacterTags(characterName, tagIds)
    if not addon.Roles:Can("guild.tags") then
        return false, "forbidden"
    end
    local record, reason = Share(Database():SetCharacterTags(characterName, tagIds))
    return record ~= nil, reason
end

addon.TagData = TagData
addon.core.TagData = TagData
