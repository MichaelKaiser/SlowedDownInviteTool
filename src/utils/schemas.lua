-- SlowedDownInviteTool - Validation Schemas
-- Zentrale Schema-Definitionen für Event- und Member-Validierung

local addonName, addon = ...

-- ============================================================================
-- WoW-spezifische Enums und Konstanten
-- ============================================================================

local WoWClasses = {
    "Warrior",
    "Paladin",
    "Hunter",
    "Rogue",
    "Priest",
    "Shaman",
    "Mage",
    "Warlock",
    "Druid",
}

local WoWSpecs = {
    -- Warrior
    "Arms",
    "Fury",
    "Protection",
    
    -- Paladin
    "Holy",
    "Retribution",
    "Protection",
    
    -- Hunter
    "Marksmanship",
    "Survival",
    "Beast Mastery",
    
    -- Rogue
    "Assassination",
    "Combat",
    "Subtlety",
    
    -- Priest
    "Holy",
    "Shadow",
    "Discipline",
    
    -- Shaman
    "Restoration",
    "Enhancement",
    "Elemental",
    
    -- Mage
    "Fire",
    "Frost",
    "Arcane",
    
    -- Warlock
    "Affliction",
    "Demonology",
    "Destruction",
    
    -- Druid
    "Restoration",
    "Balance",
    "Feral",
}

-- ============================================================================
-- Role Enum
-- ============================================================================

local Roles = {
    Tank = "Tank",
    Heal = "Heal",
    DD = "DD",
    DPS = "DPS",  -- alias for DD
}

local function IsValidRole(role)
    return role == "Tank" or role == "Heal" or role == "DD" or role == "DPS"
end

-- ============================================================================
-- Status Enum
-- ============================================================================

local Statuses = {
    Active = "active",
    Bank = "bank",
    Late = "late",
}

local function IsValidStatus(status)
    return status == "active" or status == "bank" or status == "late"
end

-- ============================================================================
-- Raid Sizes
-- ============================================================================

local RaidSizes = {
    Dungeon = 5,
    Small = 10,
    Medium = 20,
    Large = 40,
}

-- ============================================================================
-- Discord ID Validation
-- ============================================================================

local function IsValidDiscordId(id)
    if type(id) ~= "string" then
        return false
    end
    
    -- Discord IDs sind Strings aus Zahlen, mindestens 17 Ziffern
    if #id < 17 or #id > 20 then
        return false
    end
    
    -- Prüfe ob nur Zahlen enthalten sind
    return string.match(id, "^%d+$") ~= nil
end

-- ============================================================================
-- Event-Validierungsschema
-- ============================================================================

local EventSchema = {
    {
        name = "name",
        type = "string",
        optional = false,
        description = "Event Name (z.B. 'Raid Molten Core')",
    },
    {
        name = "instance",
        type = "string",
        optional = false,
        description = "Instance Name (z.B. 'Molten Core')",
    },
}

local function ValidateEvent(event, validator)
    if not event or type(event) ~= "table" then
        return false, "Event must be a table"
    end
    
    -- Check required fields
    if not event.name or type(event.name) ~= "string" or event.name == "" then
        return false, "Event.name must be a non-empty string"
    end
    
    if not event.instance or type(event.instance) ~= "string" or event.instance == "" then
        return false, "Event.instance must be a non-empty string"
    end
    
    return true, nil
end

-- ============================================================================
-- Member-Validierungsschema
-- ============================================================================

local MemberSchema = {
    {
        name = "char",
        type = "string",
        optional = true,
        description = "Character name (kann null sein)",
    },
    {
        name = "discord",
        type = "table",
        optional = false,
        description = "Discord user information",
        schema = {
            {
                name = "name",
                type = "string",
                optional = false,
                description = "Discord display name",
            },
            {
                name = "id",
                type = "string",
                optional = false,
                description = "Discord user ID",
            },
        },
    },
    {
        name = "class",
        type = "string",
        optional = true,
        description = "WoW character class",
    },
    {
        name = "spec",
        type = "string",
        optional = true,
        description = "Character specialization",
    },
    {
        name = "role",
        type = "string",
        optional = false,
        description = "Group role (Tank, Heal, DD)",
    },
    {
        name = "status",
        type = "string",
        optional = false,
        description = "Member status (active, bank, late)",
    },
    {
        name = "note",
        type = "string",
        optional = true,
        description = "Optional note",
    },
}

local function ValidateMember(member, validator)
    if not member or type(member) ~= "table" then
        return false, "Member must be a table"
    end
    
    -- Validate char (optional)
    if member.char ~= nil and type(member.char) ~= "string" then
        return false, "Member.char must be a string or null"
    end
    
    -- Validate discord (required)
    if not member.discord or type(member.discord) ~= "table" then
        return false, "Member.discord must be a table"
    end
    
    if not member.discord.name or type(member.discord.name) ~= "string" or member.discord.name == "" then
        return false, "Member.discord.name must be a non-empty string"
    end
    
    if not member.discord.id or type(member.discord.id) ~= "string" then
        return false, "Member.discord.id must be a string"
    end
    
    if not IsValidDiscordId(member.discord.id) then
        return false, "Member.discord.id must be a valid Discord ID"
    end
    
    -- Validate class (optional)
    if member.class ~= nil and type(member.class) ~= "string" then
        return false, "Member.class must be a string or null"
    end
    
    -- Validate spec (optional)
    if member.spec ~= nil and type(member.spec) ~= "string" then
        return false, "Member.spec must be a string or null"
    end
    
    -- Validate role (required)
    if not member.role or type(member.role) ~= "string" then
        return false, "Member.role must be a string"
    end
    
    if not IsValidRole(member.role) then
        return false, "Member.role must be 'Tank', 'Heal', or 'DD'"
    end
    
    -- Validate status (required)
    if not member.status or type(member.status) ~= "string" then
        return false, "Member.status must be a string"
    end
    
    if not IsValidStatus(member.status) then
        return false, "Member.status must be 'active', 'bank', or 'late'"
    end
    
    -- Validate note (optional)
    if member.note ~= nil and type(member.note) ~= "string" then
        return false, "Member.note must be a string or null"
    end
    
    -- Prüfe dass char oder discord verfügbar ist
    if not member.char and not member.discord.name then
        return false, "Member must have either char name or Discord name"
    end
    
    return true, nil
end

-- ============================================================================
-- Import-Payload-Validierung
-- ============================================================================

local ImportPayloadSchema = {
    {
        name = "event",
        type = "table",
        optional = false,
        description = "Event information",
    },
    {
        name = "members",
        type = "table",
        optional = false,
        description = "Array of member objects",
    },
}

local function ValidateImportPayload(payload, validator)
    if not payload or type(payload) ~= "table" then
        return false, "Payload must be a table"
    end
    
    -- Validate event
    if not payload.event then
        return false, "Payload.event is required"
    end
    
    local eventValid, eventError = ValidateEvent(payload.event, validator)
    if not eventValid then
        return false, "Invalid event: " .. tostring(eventError)
    end
    
    -- Validate members array
    if not payload.members or type(payload.members) ~= "table" then
        return false, "Payload.members must be an array"
    end
    
    -- Prüfe dass members ein Array ist (hat numerische Indizes)
    if #payload.members == 0 and next(payload.members) ~= nil then
        return false, "Payload.members must be an array, not a dictionary"
    end
    
    -- Validate each member
    for idx, member in ipairs(payload.members) do
        local memberValid, memberError = ValidateMember(member, validator)
        if not memberValid then
            return false, string.format("Invalid member at index %d: %s", idx, tostring(memberError))
        end
    end
    
    return true, nil
end

-- ============================================================================
-- Character Resolution Helper
-- ============================================================================

local function ResolveCharacterName(member)
    -- Priorisierung:
    -- 1. Character name falls vorhanden und nicht null
    -- 2. Discord name als Fallback
    -- 3. nil wenn nichts verfügbar
    
    if member.char and member.char ~= "" then
        return member.char, "char"
    elseif member.discord and member.discord.name then
        return member.discord.name, "discord"
    else
        return nil, nil
    end
end

-- ============================================================================
-- Status Group Helper
-- ============================================================================

local function GetStatusGroup(status)
    -- Kategorisiere Member nach Status
    if status == "active" then
        return "Angemeldet"
    elseif status == "bank" then
        return "Bank"
    elseif status == "late" then
        return "Später"
    else
        return "Unbekannt"
    end
end

local function GetRoleGroup(role)
    -- Kategorisiere Member nach Rolle
    if role == "Tank" then
        return "Tank"
    elseif role == "Heal" then
        return "Heiler"
    elseif role == "DD" or role == "DPS" then
        return "DD"
    else
        return "Unbekannt"
    end
end

-- ============================================================================
-- Export Validation Schemas
-- ============================================================================

addon.ValidationSchemas = {
    -- Enums
    WoWClasses = WoWClasses,
    WoWSpecs = WoWSpecs,
    Roles = Roles,
    Statuses = Statuses,
    RaidSizes = RaidSizes,
    
    -- Validation functions
    IsValidRole = IsValidRole,
    IsValidStatus = IsValidStatus,
    IsValidDiscordId = IsValidDiscordId,
    
    -- Schemas
    EventSchema = EventSchema,
    MemberSchema = MemberSchema,
    ImportPayloadSchema = ImportPayloadSchema,
    
    -- Validation functions
    ValidateEvent = ValidateEvent,
    ValidateMember = ValidateMember,
    ValidateImportPayload = ValidateImportPayload,
    
    -- Helper functions
    ResolveCharacterName = ResolveCharacterName,
    GetStatusGroup = GetStatusGroup,
    GetRoleGroup = GetRoleGroup,
}

addon.core.ValidationSchemas = addon.ValidationSchemas

addon.log.debug("Validation schemas module loaded")

return addon.ValidationSchemas
