-- SlowedDownInviteTool - Table Utilities
-- Helper functions for table operations and transformations

local addonName, addon = ...

-- ============================================================================
-- Table Utilities Module
-- ============================================================================

local TableUtils = {}

-- ============================================================================
-- Deep Clone
-- ============================================================================

function TableUtils:DeepClone(original, depth)
    depth = depth or 0
    
    if depth > 10 then
        addon.log.warn("Deep clone depth exceeded 10 levels")
        return original
    end
    
    if type(original) ~= "table" then
        return original
    end
    
    local cloned = {}
    
    for key, value in pairs(original) do
        if type(value) == "table" then
            cloned[key] = self:DeepClone(value, depth + 1)
        else
            cloned[key] = value
        end
    end
    
    return cloned
end

-- ============================================================================
-- Shallow Clone
-- ============================================================================

function TableUtils:ShallowClone(original)
    if type(original) ~= "table" then
        return original
    end
    
    local cloned = {}
    
    for key, value in pairs(original) do
        cloned[key] = value
    end
    
    return cloned
end

-- ============================================================================
-- Merge Tables
-- ============================================================================

function TableUtils:Merge(target, source, deep)
    if type(source) ~= "table" then
        return target
    end
    
    for key, value in pairs(source) do
        if deep and type(value) == "table" and type(target[key]) == "table" then
            self:Merge(target[key], value, true)
        else
            target[key] = value
        end
    end
    
    return target
end

-- ============================================================================
-- Array Operations
-- ============================================================================

function TableUtils:Contains(array, value)
    if type(array) ~= "table" then
        return false
    end
    
    for _, v in ipairs(array) do
        if v == value then
            return true
        end
    end
    
    return false
end

function TableUtils:IndexOf(array, value)
    if type(array) ~= "table" then
        return nil
    end
    
    for idx, v in ipairs(array) do
        if v == value then
            return idx
        end
    end
    
    return nil
end

function TableUtils:RemoveValue(array, value)
    if type(array) ~= "table" then
        return false
    end
    
    for idx, v in ipairs(array) do
        if v == value then
            table.remove(array, idx)
            return true
        end
    end
    
    return false
end

function TableUtils:RemoveAt(array, index)
    if type(array) ~= "table" or index < 1 or index > #array then
        return nil
    end
    
    return table.remove(array, index)
end

function TableUtils:Filter(array, predicate)
    if type(array) ~= "table" or type(predicate) ~= "function" then
        return {}
    end
    
    local filtered = {}
    
    for _, value in ipairs(array) do
        if predicate(value) then
            table.insert(filtered, value)
        end
    end
    
    return filtered
end

function TableUtils:Map(array, transformer)
    if type(array) ~= "table" or type(transformer) ~= "function" then
        return {}
    end
    
    local mapped = {}
    
    for _, value in ipairs(array) do
        table.insert(mapped, transformer(value))
    end
    
    return mapped
end

function TableUtils:Reduce(array, reducer, initial)
    if type(array) ~= "table" or type(reducer) ~= "function" then
        return initial
    end
    
    local accumulator = initial
    
    for _, value in ipairs(array) do
        accumulator = reducer(accumulator, value)
    end
    
    return accumulator
end

-- ============================================================================
-- Object/Dictionary Operations
-- ============================================================================

function TableUtils:Keys(tbl)
    if type(tbl) ~= "table" then
        return {}
    end
    
    local keys = {}
    
    for key in pairs(tbl) do
        table.insert(keys, key)
    end
    
    return keys
end

function TableUtils:Values(tbl)
    if type(tbl) ~= "table" then
        return {}
    end
    
    local values = {}
    
    for _, value in pairs(tbl) do
        table.insert(values, value)
    end
    
    return values
end

function TableUtils:Invert(tbl)
    if type(tbl) ~= "table" then
        return {}
    end
    
    local inverted = {}
    
    for key, value in pairs(tbl) do
        if type(value) == "string" or type(value) == "number" then
            inverted[value] = key
        end
    end
    
    return inverted
end

function TableUtils:GroupBy(array, keyFn)
    if type(array) ~= "table" or type(keyFn) ~= "function" then
        return {}
    end
    
    local groups = {}
    
    for _, value in ipairs(array) do
        local key = keyFn(value)
        
        if not groups[key] then
            groups[key] = {}
        end
        
        table.insert(groups[key], value)
    end
    
    return groups
end

function TableUtils:Distinct(array)
    if type(array) ~= "table" then
        return {}
    end
    
    local seen = {}
    local distinct = {}
    
    for _, value in ipairs(array) do
        local key = tostring(value)
        if not seen[key] then
            seen[key] = true
            table.insert(distinct, value)
        end
    end
    
    return distinct
end

-- ============================================================================
-- Table Size & Existence
-- ============================================================================

function TableUtils:Size(tbl)
    if type(tbl) ~= "table" then
        return 0
    end
    
    local count = 0
    
    for _ in pairs(tbl) do
        count = count + 1
    end
    
    return count
end

function TableUtils:IsEmpty(tbl)
    if type(tbl) ~= "table" then
        return true
    end
    
    for _ in pairs(tbl) do
        return false
    end
    
    return true
end

function TableUtils:HasKey(tbl, key)
    if type(tbl) ~= "table" then
        return false
    end
    
    return tbl[key] ~= nil
end

-- ============================================================================
-- String Serialization
-- ============================================================================

function TableUtils:ToTableString(tbl, indent)
    if type(tbl) ~= "table" then
        return tostring(tbl)
    end
    
    indent = indent or 0
    local indentStr = string.rep("  ", indent)
    local nextIndentStr = string.rep("  ", indent + 1)
    
    local lines = { "{" }
    
    for key, value in pairs(tbl) do
        local keyStr = tostring(key)
        local valueStr
        
        if type(value) == "table" then
            valueStr = self:ToTableString(value, indent + 1)
        else
            valueStr = string.format("%q", tostring(value))
        end
        
        table.insert(lines, nextIndentStr .. keyStr .. " = " .. valueStr .. ",")
    end
    
    table.insert(lines, indentStr .. "}")
    
    return table.concat(lines, "\n")
end

function TableUtils:ToStringPairs(tbl)
    if type(tbl) ~= "table" then
        return ""
    end
    
    local pairs = {}
    
    for key, value in pairs(tbl) do
        table.insert(pairs, string.format("%s=%q", tostring(key), tostring(value)))
    end
    
    return "{" .. table.concat(pairs, ", ") .. "}"
end

-- ============================================================================
-- Validation Helpers
-- ============================================================================

function TableUtils:IsArray(tbl)
    if type(tbl) ~= "table" then
        return false
    end
    
    if #tbl == 0 then
        return self:IsEmpty(tbl)
    end
    
    for key in pairs(tbl) do
        if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then
            return false
        end
    end
    
    return true
end

function TableUtils:IsDict(tbl)
    if type(tbl) ~= "table" then
        return false
    end
    
    if self:IsEmpty(tbl) then
        return true
    end
    
    for key in pairs(tbl) do
        if type(key) == "number" then
            return false
        end
    end
    
    return true
end

-- ============================================================================
-- Export Table Utilities
-- ============================================================================

addon.TableUtils = TableUtils
addon.core.TableUtils = TableUtils

addon.log.debug("Table utilities module loaded")

return TableUtils
