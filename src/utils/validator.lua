-- SlowedDownInviteTool - Advanced Validator
-- Schema validation and comprehensive error reporting

local addonName, addon = ...

-- ============================================================================
-- Validator Class
-- ============================================================================

local Validator = {}
Validator.__index = Validator

function Validator:new()
    local self = setmetatable({}, Validator)
    self.errors = {}
    return self
end

-- ============================================================================
-- Validation Rules
-- ============================================================================

local function validateString(value, fieldName, options)
    if type(value) ~= "string" then
        return false, fieldName .. " must be a string, got " .. type(value)
    end
    
    if options.minLength and #value < options.minLength then
        return false, fieldName .. " must be at least " .. options.minLength .. " characters"
    end
    
    if options.maxLength and #value > options.maxLength then
        return false, fieldName .. " must be at most " .. options.maxLength .. " characters"
    end
    
    if options.pattern and not string.match(value, options.pattern) then
        return false, fieldName .. " does not match required pattern"
    end
    
    if options.enum then
        local valid = false
        for _, v in ipairs(options.enum) do
            if value == v then
                valid = true
                break
            end
        end
        if not valid then
            return false, fieldName .. " must be one of: " .. table.concat(options.enum, ", ")
        end
    end
    
    return true
end

local function validateNumber(value, fieldName, options)
    if type(value) ~= "number" then
        return false, fieldName .. " must be a number, got " .. type(value)
    end
    
    if options.min and value < options.min then
        return false, fieldName .. " must be at least " .. options.min
    end
    
    if options.max and value > options.max then
        return false, fieldName .. " must be at most " .. options.max
    end
    
    if options.integer and value ~= math.floor(value) then
        return false, fieldName .. " must be an integer"
    end
    
    return true
end

local function validateTable(value, fieldName, options)
    if type(value) ~= "table" then
        return false, fieldName .. " must be a table, got " .. type(value)
    end
    
    if options.minLength and #value < options.minLength then
        return false, fieldName .. " must have at least " .. options.minLength .. " items"
    end
    
    if options.maxLength and #value > options.maxLength then
        return false, fieldName .. " must have at most " .. options.maxLength .. " items"
    end
    
    return true
end

-- ============================================================================
-- Field Validation
-- ============================================================================

-- Records its own error and returns false when the value does not satisfy the schema.
function Validator:ValidateField(value, fieldName, schema)
    if value == nil then
        if schema.optional then
            return true
        end
        table.insert(self.errors, fieldName .. " is required")
        return false
    end
    
    local fieldType = schema.type or type(value)
    local isValid, errorMsg = true, nil
    
    if fieldType == "string" then
        isValid, errorMsg = validateString(value, fieldName, schema)
    elseif fieldType == "number" then
        isValid, errorMsg = validateNumber(value, fieldName, schema)
    elseif fieldType == "table" then
        isValid, errorMsg = validateTable(value, fieldName, schema)
    elseif fieldType == "boolean" and type(value) ~= "boolean" then
        isValid, errorMsg = false, fieldName .. " must be a boolean, got " .. type(value)
    end
    
    if not isValid then
        table.insert(self.errors, errorMsg)
    end
    
    return isValid
end

-- ============================================================================
-- Object Validation
-- ============================================================================

-- schema maps field names to rules: { type, optional, minLength, maxLength, min, max,
-- integer, pattern, enum, properties = <nested schema>, items = <rule for array items> }
function Validator:ValidateObject(obj, schema, path)
    path = path or "root"
    
    if obj == nil or obj == false then
        table.insert(self.errors, path .. " is nil or empty")
        return false
    end
    
    if type(obj) ~= "table" then
        table.insert(self.errors, path .. " must be a table, got " .. type(obj))
        return false
    end
    
    local hasErrors = false
    
    for fieldName, fieldSchema in pairs(schema) do
        local value = obj[fieldName]
        local fieldPath = path .. "." .. fieldName
        
        if not self:ValidateField(value, fieldPath, fieldSchema) then
            hasErrors = true
        elseif type(value) == "table" then
            if fieldSchema.properties
                and not self:ValidateObject(value, fieldSchema.properties, fieldPath) then
                hasErrors = true
            end
            
            if fieldSchema.items then
                for idx, item in ipairs(value) do
                    if not self:ValidateField(item, fieldPath .. "[" .. idx .. "]", fieldSchema.items) then
                        hasErrors = true
                    end
                end
            end
        end
    end
    
    return not hasErrors
end

-- ============================================================================
-- Error Management
-- ============================================================================

function Validator:GetErrors()
    return self.errors
end

function Validator:ClearErrors()
    self.errors = {}
end

function Validator:GetErrorCount()
    return #self.errors
end

function Validator:PrintErrors()
    if #self.errors == 0 then
        addon.log.info("No validation errors")
        return
    end
    
    addon.log.error("Validation failed with %d error(s):", #self.errors)
    for idx, error in ipairs(self.errors) do
        addon.log.error("  %d. %s", idx, error)
    end
end

function Validator:GetErrorsSummary()
    if #self.errors == 0 then
        return "Valid"
    end
    return table.concat(self.errors, "; ")
end

-- ============================================================================
-- WoW-Specific Validators
-- ============================================================================

local WoWValidators = {}

local validRoles = { Tank = true, Heal = true, DD = true, DPS = true }  -- DPS is accepted as alias for DD
local validStatuses = { active = true, bank = true, late = true }

function WoWValidators:ValidateRole(role)
    return validRoles[role] or false
end

function WoWValidators:ValidateStatus(status)
    return validStatuses[status] or false
end

function WoWValidators:ValidateDiscordId(id)
    if type(id) ~= "string" then
        return false
    end
    
    -- Discord IDs are numeric strings, 17-20 digits long
    return string.match(id, "^%d+$") ~= nil and #id >= 17 and #id <= 20
end

function WoWValidators:ValidateMemberObject(member, validator)
    validator = validator or Validator:new()
    
    local schema = {
        char = { type = "string", optional = true, minLength = 1 },
        discord = { 
            type = "table",
            properties = {
                name = { type = "string", minLength = 1 },
                id = { type = "string", pattern = "^%d+$", minLength = 17, maxLength = 20 },
            }
        },
        class = { type = "string", optional = true },
        spec = { type = "string", optional = true },
        role = { type = "string", enum = { "Tank", "Heal", "DD", "DPS" } },
        status = { type = "string", enum = { "active", "bank", "late" } },
        note = { type = "string", optional = true },
    }
    
    return validator:ValidateObject(member, schema, "member")
end

function WoWValidators:ValidateEventObject(event, validator)
    validator = validator or Validator:new()
    
    local schema = {
        name = { type = "string", minLength = 1, maxLength = 100 },
        instance = { type = "string", minLength = 1, maxLength = 100 },
        members = { type = "table", optional = true },
    }
    
    return validator:ValidateObject(event, schema, "event")
end

-- ============================================================================
-- Export Validators
-- ============================================================================

addon.Validator = Validator
addon.WoWValidators = WoWValidators
addon.core.Validator = Validator
addon.core.WoWValidators = WoWValidators

addon.log.debug("Advanced validator module loaded")

return {
    Validator = Validator,
    WoWValidators = WoWValidators,
}
