-- SlowedDownInviteTool - JSON Parser Unit Tests
-- Tests for src/utils/json.lua

local testFramework = require("tests.test_framework")
local TestRunner = testFramework.TestRunner
local Assert = testFramework.Assert
local AssertEqual = testFramework.AssertEqual
local AssertNil = testFramework.AssertNil
local AssertNotNil = testFramework.AssertNotNil
local AssertTrue = testFramework.AssertTrue
local AssertFalse = testFramework.AssertFalse

-- Mock WoW globals for standalone testing
_G.GetTime = function() return 0 end
_G.C_Timer = { After = function() end }

-- Load the JSON module
local JSON = require("src.utils.json")

-- ============================================================================
-- JSON Decode Tests
-- ============================================================================

TestRunner:Describe("JSON Parser - Decode", function(it)
    
    it("should decode null", function()
        local result = JSON.Decode("null")
        AssertNil(result)
    end)
    
    it("should decode booleans", function()
        local resultTrue = JSON.Decode("true")
        AssertTrue(resultTrue)
        
        local resultFalse = JSON.Decode("false")
        AssertFalse(resultFalse)
    end)
    
    it("should decode integers", function()
        local result = JSON.Decode("42")
        AssertEqual(result, 42)
    end)
    
    it("should decode negative integers", function()
        local result = JSON.Decode("-17")
        AssertEqual(result, -17)
    end)
    
    it("should decode floats", function()
        local result = JSON.Decode("3.14")
        Assert(math.abs(result - 3.14) < 0.001)
    end)
    
    it("should decode floats with exponent", function()
        local result = JSON.Decode("1.5e2")
        AssertEqual(result, 150)
    end)
    
    it("should decode simple strings", function()
        local result = JSON.Decode('"hello"')
        AssertEqual(result, "hello")
    end)
    
    it("should decode strings with escaped quotes", function()
        local result = JSON.Decode('"say \\"hello\\""')
        AssertEqual(result, 'say "hello"')
    end)
    
    it("should decode strings with escaped backslashes", function()
        local result = JSON.Decode('"path\\\\file"')
        AssertEqual(result, 'path\\file')
    end)
    
    it("should decode strings with escaped newlines", function()
        local result = JSON.Decode('"line1\\nline2"')
        AssertEqual(result, 'line1\nline2')
    end)
    
    it("should decode empty arrays", function()
        local result = JSON.Decode("[]")
        AssertEqual(#result, 0)
    end)
    
    it("should decode simple arrays", function()
        local result = JSON.Decode("[1, 2, 3]")
        AssertEqual(result[1], 1)
        AssertEqual(result[2], 2)
        AssertEqual(result[3], 3)
    end)
    
    it("should decode mixed-type arrays", function()
        local result = JSON.Decode('[1, "hello", true, null]')
        AssertEqual(result[1], 1)
        AssertEqual(result[2], "hello")
        AssertTrue(result[3])
        AssertNil(result[4])
    end)
    
    it("should decode nested arrays", function()
        local result = JSON.Decode("[[1, 2], [3, 4]]")
        AssertEqual(result[1][1], 1)
        AssertEqual(result[1][2], 2)
        AssertEqual(result[2][1], 3)
        AssertEqual(result[2][2], 4)
    end)
    
    it("should decode empty objects", function()
        local result = JSON.Decode("{}")
        AssertNotNil(result)
        AssertEqual(result["key"], nil)
    end)
    
    it("should decode simple objects", function()
        local result = JSON.Decode('{"name": "John", "age": 30}')
        AssertEqual(result.name, "John")
        AssertEqual(result.age, 30)
    end)
    
    it("should decode nested objects", function()
        local result = JSON.Decode('{"person": {"name": "John", "age": 30}}')
        AssertEqual(result.person.name, "John")
        AssertEqual(result.person.age, 30)
    end)
    
    it("should decode complex structures", function()
        local json = [[{
            "event": {"name": "Raid", "instance": "MC"},
            "members": [
                {"char": "Warrior", "class": "Warrior"},
                {"char": "Mage", "class": "Mage"}
            ]
        }]]
        local result = JSON.Decode(json)
        AssertEqual(result.event.name, "Raid")
        AssertEqual(result.event.instance, "MC")
        AssertEqual(result.members[1].char, "Warrior")
        AssertEqual(result.members[2].class, "Mage")
    end)
    
    it("should handle whitespace", function()
        local result = JSON.Decode('  {  "key"  :  "value"  }  ')
        AssertEqual(result.key, "value")
    end)
    
    it("should decode unicode escapes", function()
        AssertEqual(JSON.Decode('"\\u00e4"'), "\195\164")  -- ä as UTF-8
        AssertEqual(JSON.Decode('"\\u20ac"'), "\226\130\172")  -- €
        AssertEqual(JSON.Decode('"\\ud83d\\ude00"'), "\240\159\152\128")  -- surrogate pair
    end)
    
    it("should keep null members as holes in arrays", function()
        local result = JSON.Decode('[null, 2]')
        AssertNil(result[1])
        AssertEqual(result[2], 2)
    end)
    
    it("should omit null values in objects", function()
        local result = JSON.Decode('{"char": null, "role": "Tank"}')
        AssertNil(result.char)
        AssertEqual(result.role, "Tank")
    end)
    
    it("should support colon call style", function()
        local value, err = JSON:Decode('{"a": [1]}')
        AssertNil(err)
        AssertEqual(value.a[1], 1)
        AssertEqual(JSON:Encode({1, 2}), "[1,2]")
    end)
end)

-- ============================================================================
-- JSON Encode Tests
-- ============================================================================

TestRunner:Describe("JSON Parser - Encode", function(it)
    
    it("should encode null", function()
        local result = JSON.Encode(nil)
        AssertEqual(result, "null")
    end)
    
    it("should encode booleans", function()
        AssertEqual(JSON.Encode(true), "true")
        AssertEqual(JSON.Encode(false), "false")
    end)
    
    it("should encode integers", function()
        local result = JSON.Encode(42)
        AssertEqual(result, "42")
    end)
    
    it("should encode floats", function()
        local result = JSON.Encode(3.14)
        Assert(string.match(result, "3%.14") ~= nil)
    end)
    
    it("should encode simple strings", function()
        local result = JSON.Encode("hello")
        AssertEqual(result, '"hello"')
    end)
    
    it("should escape special characters in strings", function()
        local result = JSON.Encode('say "hello"')
        AssertEqual(result, '"say \\"hello\\""')
    end)
    
    it("should encode empty arrays", function()
        local result = JSON.Encode({})
        AssertEqual(result, "[]")
    end)
    
    it("should encode simple arrays", function()
        local result = JSON.Encode({1, 2, 3})
        AssertEqual(result, "[1,2,3]")
    end)
    
    it("should encode mixed-type arrays", function()
        local result = JSON.Encode({1, "hello", true})
        AssertEqual(result, '[1,"hello",true]')
    end)
    
    it("should encode nested arrays", function()
        local result = JSON.Encode({{1, 2}, {3, 4}})
        AssertEqual(result, '[[1,2],[3,4]]')
    end)
    
    it("should encode simple objects", function()
        local result = JSON.Encode({name = "John", age = 30})
        Assert(string.match(result, '"name":"John"') ~= nil)
        Assert(string.match(result, '"age":30') ~= nil)
    end)
    
    it("should encode nested objects", function()
        local result = JSON.Encode({person = {name = "John"}})
        AssertEqual(result, '{"person":{"name":"John"}}')
    end)
    
    it("should round-trip simple values", function()
        local original = {name = "Test", count = 5, active = true, data = nil}
        local encoded = JSON.Encode(original)
        local decoded = JSON.Decode(encoded)
        AssertEqual(decoded.name, original.name)
        AssertEqual(decoded.count, original.count)
        AssertEqual(decoded.active, original.active)
    end)
    
    it("should escape control characters and round-trip them", function()
        local text = "tab\there\nnew \\ \"q\" \1"
        local encoded = JSON.Encode(text)
        AssertEqual(string.find(encoded, "[%c]"), nil)
        AssertEqual(JSON.Decode(encoded), text)
    end)
    
    it("should encode object keys in sorted order", function()
        AssertEqual(JSON.Encode({b = 1, a = 2}), '{"a":2,"b":1}')
    end)
    
    it("should encode non-finite numbers as null", function()
        AssertEqual(JSON.Encode(math.huge), "null")
        AssertEqual(JSON.Encode(0/0), "null")
    end)
end)

-- ============================================================================
-- Error Handling Tests
-- ============================================================================

TestRunner:Describe("JSON Parser - Error Handling", function(it)
    
    -- Decode never throws: it returns nil plus an error message
    local function AssertDecodeFails(text)
        local ok, value, err = pcall(JSON.Decode, text)
        AssertTrue(ok)
        AssertNil(value)
        AssertTrue(type(err) == "string")
    end
    
    it("should error on unterminated string", function()
        AssertDecodeFails('"unterminated')
        AssertDecodeFails('["unterminated')
        AssertDecodeFails('{"key": "unterminated')
    end)
    
    it("should error on invalid escape sequence", function()
        AssertDecodeFails('"invalid\\x"')
        AssertDecodeFails('"\\u12"')
    end)
    
    it("should error on trailing comma in array", function()
        AssertDecodeFails('[1, 2,]')
    end)
    
    it("should error on trailing comma in object", function()
        AssertDecodeFails('{"key": "value",}')
    end)
    
    it("should error on invalid number", function()
        AssertDecodeFails('123abc')
        AssertDecodeFails('-')
        AssertDecodeFails('1.')
    end)
    
    it("should error on unexpected token", function()
        AssertDecodeFails('{key: "value"}')
        AssertDecodeFails('{"key" "value"}')
    end)
    
    it("should error on truncated input", function()
        AssertDecodeFails('{"event": {"name"')
        AssertDecodeFails('[1, 2')
    end)
    
    it("should error on empty and non-string input", function()
        AssertDecodeFails('')
        AssertDecodeFails('   ')
        AssertDecodeFails(nil)
        AssertDecodeFails(42)
    end)
    
    it("should error on trailing characters", function()
        AssertDecodeFails('{} x')
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

TestRunner:Run()
