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

function Validator:ValidateField(value, fieldName, schema)
    if schema.optional and value == nil then
        return true
    end
    
    if value == nil and not schema.optional then
        table.insert(self.errors, fieldName .. " is required")
        return false
    end
    
    if value == nil then
        return true
    end
    
    local fieldType = schema.type or type(value)
    
    if fieldType == "string" then
        return validateString(value, fieldName, schema)
    elseif fieldType == "number" then
        return validateNumber(value, fieldName, schema)
    elseif fieldType == "table" then
        return validateTable(value, fieldName, schema)
    elseif fieldType == "boolean" then
        if type(value) ~= "boolean" then
            return false, fieldName .. " must be a boolean, got " .. type(value)
        end
        return true
    else
        return true
    end
end

-- ============================================================================
-- Object Validation
-- ============================================================================

function Validator:ValidateObject(obj, schema, path)
    if not obj then
        table.insert(self.errors, (path or "Object") .. " is nil or empty")
        return false
    end
    
    if type(obj) ~= "table" then
        table.insert(self.errors, (path or "Object") .. " must be a table, got " .. type(obj))
        return false
    end
    
    path = path or "root"
    local hasErrors = false
    
    for fieldName, fieldSchema in pairs(schema) do
        local value = obj[fieldName]
        local fieldPath = path .. "." .. fieldName
        
        local isValid, errorMsg = self:ValidateField(value, fieldPath, fieldSchema)
        
        if not isValid then
            table.insert(self.errors, errorMsg)
            hasErrors = true
        end
        
        -- Validate nested objects
        if fieldSchema.properties and value and type(value) == "table" then
            if not self:ValidateObject(value, fieldSchema.properties, fieldPath) then
                hasErrors = true
            end
        end
        
        -- Validate array items
        if fieldSchema.items and value and type(value) == "table" then
            for idx, item in ipairs(value) do
                local itemPath = fieldPath .. "[" .. idx .. "]"
                if not self:ValidateField(item, itemPath, fieldSchema.items) then
                    hasErrors = true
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

function WoWValidators:ValidateRole(role)
    local validRoles = { Tank = true, Heal = true, DD = true }
    return validRoles[role] or false
end

function WoWValidators:ValidateStatus(status)
    local validStatuses = { active = true, bank = true, late = true }
    return validStatuses[status] or false
end

function WoWValidators:ValidateDiscordId(id)
    if not id or type(id) ~= "string" then
        return false
    end
    
    -- Discord IDs are numeric strings, 17-18 digits long
    if string.match(id, "^%d+$") and string.len(id) >= 17 then
        return true
    end
    return false
end

function WoWValidators:ValidateMemberObject(member, validator)
    validator = validator or Validator:new()
    
    local schema = {
        char = { type = "string", optional = true, minLength = 1 },
        discord = { 
            type = "table",
            properties = {
                name = { type = "string", minLength = 1 },
                id = { type = "string", minLength = 17 },
            }
        },
        class = { type = "string", optional = true },
        spec = { type = "string", optional = true },
        role = { type = "string", enum = { "Tank", "Heal", "DD" } },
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
        members = { 
            type = "table",
            minLength = 0,
            maxLength = 40,
        }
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
