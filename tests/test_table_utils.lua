-- SlowedDownInviteTool - Table Utils Unit Tests
-- Tests for src/utils/table_utils.lua

local testFramework = require("tests.test_framework")
local TestRunner = testFramework.TestRunner
local Assert = testFramework.Assert
local AssertEqual = testFramework.AssertEqual
local AssertNil = testFramework.AssertNil
local AssertNotNil = testFramework.AssertNotNil
local AssertTrue = testFramework.AssertTrue
local AssertFalse = testFramework.AssertFalse

-- Mock WoW globals
_G.GetTime = function() return 0 end
_G.C_Timer = { After = function() end }

-- Load the TableUtils module
local TableUtils = require("src.utils.table_utils")

-- ============================================================================
-- DeepClone Tests
-- ============================================================================

TestRunner:Describe("TableUtils - DeepClone", function(it)
    
    it("should clone simple values", function()
        AssertEqual(TableUtils.DeepClone(42), 42)
        AssertEqual(TableUtils.DeepClone("hello"), "hello")
        AssertTrue(TableUtils.DeepClone(true))
        AssertNil(TableUtils.DeepClone(nil))
    end)
    
    it("should clone arrays", function()
        local original = {1, 2, 3}
        local clone = TableUtils.DeepClone(original)
        AssertEqual(clone[1], 1)
        AssertEqual(clone[2], 2)
        AssertEqual(clone[3], 3)
    end)
    
    it("should clone objects", function()
        local original = {name = "John", age = 30}
        local clone = TableUtils.DeepClone(original)
        AssertEqual(clone.name, "John")
        AssertEqual(clone.age, 30)
    end)
    
    it("should deep clone nested structures", function()
        local original = {
            name = "John",
            address = {
                street = "Main St",
                city = "NYC"
            }
        }
        local clone = TableUtils.DeepClone(original)
        AssertEqual(clone.name, "John")
        AssertEqual(clone.address.street, "Main St")
        AssertEqual(clone.address.city, "NYC")
        
        -- Verify it's a true deep clone
        clone.address.street = "Changed"
        AssertEqual(original.address.street, "Main St")
    end)
    
    it("should clone arrays with mixed types", function()
        local original = {1, "hello", true, {nested = "value"}}
        local clone = TableUtils.DeepClone(original)
        AssertEqual(clone[1], 1)
        AssertEqual(clone[2], "hello")
        AssertTrue(clone[3])
        AssertEqual(clone[4].nested, "value")
    end)
end)

-- ============================================================================
-- Merge Tests
-- ============================================================================

TestRunner:Describe("TableUtils - Merge", function(it)
    
    it("should merge two tables", function()
        local t1 = {a = 1, b = 2}
        local t2 = {c = 3}
        local result = TableUtils.Merge(t1, t2)
        AssertEqual(result.a, 1)
        AssertEqual(result.b, 2)
        AssertEqual(result.c, 3)
    end)
    
    it("should overwrite values in shallow merge", function()
        local t1 = {a = 1, b = 2}
        local t2 = {b = 20, c = 3}
        local result = TableUtils.Merge(t1, t2)
        AssertEqual(result.a, 1)
        AssertEqual(result.b, 20)
        AssertEqual(result.c, 3)
    end)
    
    it("should deep merge nested tables", function()
        local t1 = {a = 1, b = {x = 1, y = 2}}
        local t2 = {b = {y = 20, z = 3}}
        local result = TableUtils.DeepMerge(t1, t2)
        AssertEqual(result.a, 1)
        AssertEqual(result.b.x, 1)
        AssertEqual(result.b.y, 20)
        AssertEqual(result.b.z, 3)
    end)
end)

-- ============================================================================
-- Array Operations Tests
-- ============================================================================

TestRunner:Describe("TableUtils - Array Operations", function(it)
    
    it("should check if array contains value", function()
        local arr = {1, 2, 3, "test"}
        AssertTrue(TableUtils.Contains(arr, 2))
        AssertTrue(TableUtils.Contains(arr, "test"))
        AssertFalse(TableUtils.Contains(arr, 999))
    end)
    
    it("should find index of value", function()
        local arr = {10, 20, 30}
        AssertEqual(TableUtils.IndexOf(arr, 20), 2)
        AssertEqual(TableUtils.IndexOf(arr, 999), nil)
    end)
    
    it("should remove first matching value from array", function()
        local arr = {1, 2, 3, 2, 4}
        AssertTrue(TableUtils.RemoveValue(arr, 2))
        AssertEqual(#arr, 4)
        AssertEqual(arr[2], 3)
        AssertEqual(arr[3], 2)
        AssertFalse(TableUtils.RemoveValue(arr, 999))
        AssertEqual(#arr, 4)
    end)
    
    it("should filter array", function()
        local arr = {1, 2, 3, 4, 5}
        local result = TableUtils.Filter(arr, function(v) return v > 2 end)
        AssertEqual(result[1], 3)
        AssertEqual(result[2], 4)
        AssertEqual(result[3], 5)
    end)
    
    it("should map array values", function()
        local arr = {1, 2, 3}
        local result = TableUtils.Map(arr, function(v) return v * 2 end)
        AssertEqual(result[1], 2)
        AssertEqual(result[2], 4)
        AssertEqual(result[3], 6)
    end)
    
    it("should reduce array", function()
        local arr = {1, 2, 3, 4}
        local result = TableUtils.Reduce(arr, function(acc, v) return acc + v end, 0)
        AssertEqual(result, 10)
    end)
end)

-- ============================================================================
-- Dictionary Operations Tests
-- ============================================================================

TestRunner:Describe("TableUtils - Dictionary Operations", function(it)
    
    it("should get all keys from table", function()
        local t = {a = 1, b = 2, c = 3}
        local keys = TableUtils.Keys(t)
        AssertEqual(TableUtils.Contains(keys, "a"), true)
        AssertEqual(TableUtils.Contains(keys, "b"), true)
        AssertEqual(TableUtils.Contains(keys, "c"), true)
    end)
    
    it("should get all values from table", function()
        local t = {a = 1, b = 2, c = 3}
        local values = TableUtils.Values(t)
        AssertEqual(TableUtils.Contains(values, 1), true)
        AssertEqual(TableUtils.Contains(values, 2), true)
        AssertEqual(TableUtils.Contains(values, 3), true)
    end)
    
    it("should invert key-value pairs", function()
        local t = {a = "x", b = "y", c = "z"}
        local result = TableUtils.Invert(t)
        AssertEqual(result.x, "a")
        AssertEqual(result.y, "b")
        AssertEqual(result.z, "c")
    end)
    
    it("should group by function", function()
        local arr = {{type = "A", val = 1}, {type = "B", val = 2}, {type = "A", val = 3}}
        local result = TableUtils.GroupBy(arr, function(v) return v.type end)
        AssertEqual(#result.A, 2)
        AssertEqual(#result.B, 1)
    end)
    
    it("should get distinct values", function()
        local arr = {1, 2, 2, 3, 3, 3, 1}
        local result = TableUtils.Distinct(arr)
        AssertEqual(#result, 3)
    end)
end)

-- ============================================================================
-- Type Detection Tests
-- ============================================================================

TestRunner:Describe("TableUtils - Type Detection", function(it)
    
    it("should detect arrays", function()
        AssertTrue(TableUtils.IsArray({1, 2, 3}))
        AssertTrue(TableUtils.IsArray({}))
        AssertFalse(TableUtils.IsArray({a = 1}))
    end)
    
    it("should detect dictionaries", function()
        AssertTrue(TableUtils.IsDict({a = 1, b = 2}))
        AssertFalse(TableUtils.IsDict({1, 2, 3}))
    end)
    
    it("should detect empty tables", function()
        AssertTrue(TableUtils.IsEmpty({}))
        AssertFalse(TableUtils.IsEmpty({1}))
        AssertFalse(TableUtils.IsEmpty({a = 1}))
    end)
    
    it("should check for key existence", function()
        local t = {a = 1, b = false, c = 3}
        AssertTrue(TableUtils.HasKey(t, "a"))
        AssertTrue(TableUtils.HasKey(t, "b"))
        AssertFalse(TableUtils.HasKey(t, "d"))
    end)
    
    it("should count table size", function()
        AssertEqual(TableUtils.Size({1, 2, 3}), 3)
        AssertEqual(TableUtils.Size({a = 1, b = 2}), 2)
        AssertEqual(TableUtils.Size({}), 0)
    end)
end)

TestRunner:Describe("TableUtils - Call styles and edge cases", function(it)
    
    it("should support colon call style", function()
        local clone = TableUtils:DeepClone({a = {b = 1}})
        AssertEqual(clone.a.b, 1)
        AssertEqual(TableUtils:Size({1, 2}), 2)
        AssertTrue(TableUtils:IsEmpty({}))
    end)
    
    it("should clone circular references without recursing forever", function()
        local original = {name = "root"}
        original.self = original
        local clone = TableUtils.DeepClone(original)
        AssertEqual(clone.name, "root")
        AssertTrue(clone.self == clone)
        AssertTrue(clone ~= original)
    end)
    
    it("should clone deeply nested structures", function()
        local original = {}
        local node = original
        for _ = 1, 20 do
            node.child = {}
            node = node.child
        end
        node.value = "deep"
        local clone = TableUtils.DeepClone(original)
        node = clone
        for _ = 1, 20 do
            node = node.child
        end
        AssertEqual(node.value, "deep")
    end)
    
    it("should keep distinct values of different types apart", function()
        AssertEqual(#TableUtils.Distinct({1, "1", 1, "1"}), 2)
    end)
    
    it("should serialize pairs to a string", function()
        AssertEqual(TableUtils.ToStringPairs({a = 1}), '{a="1"}')
        AssertEqual(TableUtils.ToStringPairs(nil), "")
    end)
    
    it("should handle invalid arguments gracefully", function()
        AssertEqual(TableUtils.RemoveAt({1, 2}, nil), nil)
        AssertEqual(TableUtils.RemoveAt({1, 2}, 5), nil)
        AssertEqual(TableUtils.RemoveAt({1, 2}, 1), 1)
        AssertFalse(TableUtils.Contains(nil, 1))
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
