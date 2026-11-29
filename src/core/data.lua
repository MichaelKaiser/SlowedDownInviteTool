-- SlowedDownInviteTool - Data Models
-- Defines data structures and validators

local addonName, addon = ...

-- ============================================================================
-- Data Structure Definitions
-- ============================================================================

local DataModels = {}

-- Character/Member Object
DataModels.Member = {
    char = nil,              -- Character name or nil
    discord = {
        name = "",           -- Discord username
        id = "",             -- Discord ID as string
    },
    class = nil,             -- WoW class name
    spec = nil,              -- Specialization
    role = "DD",             -- Tank, Heal, DD
    status = "active",       -- active, bank, late
    note = nil,              -- Optional note
    selectedCharacter = nil, -- Selected character (if char was nil)
    isInvited = false,       -- Tracks if member was invited
}

-- Event Object
DataModels.Event = {
    name = "",               -- Event name
    instance = "",           -- Instance name
    members = {},            -- Array of Member objects
}

-- ============================================================================
-- Validation Functions
-- ============================================================================

local Validators = {}

-- Check if value is valid role
function Validators:IsValidRole(role)
    local validRoles = { Tank = true, Heal = true, DD = true }
    return validRoles[role] or false
end

-- Check if value is valid status
function Validators:IsValidStatus(status)
    local validStatuses = { active = true, bank = true, late = true }
    return validStatuses[status] or false
end

-- Check if Discord ID is valid
function Validators:IsValidDiscordId(id)
    if not id or type(id) ~= "string" then
        return false
    end
    
    -- Discord IDs are numeric strings, 17-18 digits long
    if string.match(id, "^%d+$") and string.len(id) >= 17 then
        return true
    end
    return false
end

-- Validate single member object
function Validators:ValidateMember(member)
    local errors = {}
    
    if not member.discord then
        table.insert(errors, "Discord object missing")
    else
        if not member.discord.name or member.discord.name == "" then
            table.insert(errors, "Discord name empty")
        end
        if not self:IsValidDiscordId(member.discord.id) then
            table.insert(errors, "Invalid Discord ID: " .. tostring(member.discord.id))
        end
    end
    
    if not self:IsValidRole(member.role) then
        table.insert(errors, "Invalid role: " .. tostring(member.role))
    end
    
    if not self:IsValidStatus(member.status) then
        table.insert(errors, "Invalid status: " .. tostring(member.status))
    end
    
    if member.char and type(member.char) ~= "string" then
        table.insert(errors, "Character name must be string or nil")
    end
    
    return #errors == 0, errors
end

-- Validate event object
function Validators:ValidateEvent(event)
    local errors = {}
    
    if not event.name or event.name == "" then
        table.insert(errors, "Event name empty")
    end
    
    if not event.instance or event.instance == "" then
        table.insert(errors, "Instance name empty")
    end
    
    if not event.members or type(event.members) ~= "table" then
        table.insert(errors, "Members must be an array")
    else
        for idx, member in ipairs(event.members) do
            local isValid, memberErrors = self:ValidateMember(member)
            if not isValid then
                for _, err in ipairs(memberErrors) do
                    table.insert(errors, string.format("Member %d: %s", idx, err))
                end
            end
        end
    end
    
    return #errors == 0, errors
end

-- ============================================================================
-- Data Helper Functions
-- ============================================================================

local DataHelpers = {}

-- Create a new member object
function DataHelpers:CreateMember(char, discordName, discordId, class, spec, role, status, note)
    return {
        char = char,
        discord = {
            name = discordName,
            id = discordId,
        },
        class = class,
        spec = spec,
        role = role or "DD",
        status = status or "active",
        note = note,
        selectedCharacter = nil,
        isInvited = false,
    }
end

-- Create a new event object
function DataHelpers:CreateEvent(name, instance, members)
    return {
        name = name,
        instance = instance,
        members = members or {},
    }
end

-- Clone member object
function DataHelpers:CloneMember(member)
    local cloned = {
        char = member.char,
        discord = {
            name = member.discord.name,
            id = member.discord.id,
        },
        class = member.class,
        spec = member.spec,
        role = member.role,
        status = member.status,
        note = member.note,
        selectedCharacter = member.selectedCharacter,
        isInvited = member.isInvited,
    }
    return cloned
end

-- Get member display name (char or discord name)
function DataHelpers:GetMemberDisplayName(member)
    if member.char and member.char ~= "" then
        return member.char
    end
    if member.selectedCharacter and member.selectedCharacter ~= "" then
        return member.selectedCharacter
    end
    return member.discord.name or "Unknown"
end

-- ============================================================================
-- Export to Addon Namespace
-- ============================================================================

addon.DataModels = DataModels
addon.Validators = Validators
addon.DataHelpers = DataHelpers

addon.core.DataModels = DataModels
addon.core.Validators = Validators
addon.core.DataHelpers = DataHelpers

addon.log.debug("Data models and validators loaded")
