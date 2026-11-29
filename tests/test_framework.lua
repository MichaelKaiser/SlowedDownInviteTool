-- SlowedDownInviteTool - Unit Test Framework
-- Simple BDD-style test runner for WoW addons

local addonName = "SlowedDownInviteTool"

require("tests.bootstrap")

-- ============================================================================
-- Test Framework
-- ============================================================================

local TestRunner = {}
TestRunner.suites = {}
TestRunner.stats = {
    totalTests = 0,
    passedTests = 0,
    failedTests = 0,
}

-- ============================================================================
-- Test Suite Definition
-- ============================================================================

function TestRunner:Describe(name, setupFn)
    local suite = {
        name = name,
        tests = {},
        beforeEach = nil,
        afterEach = nil,
    }
    
    table.insert(self.suites, suite)
    
    setupFn(function(testName, testFn)
        table.insert(suite.tests, {
            name = testName,
            fn = testFn,
        })
    end, suite)
    
    return suite
end

-- ============================================================================
-- Assertions
-- ============================================================================

local function Assert(condition, message)
    if not condition then
        error("Assertion failed: " .. (message or "condition is false"), 2)
    end
end

local function AssertEqual(actual, expected, message)
    if actual ~= expected then
        error(string.format("Assertion failed: expected %q, got %q. %s", 
            tostring(expected), tostring(actual), message or ""), 2)
    end
end

local function AssertNotEqual(actual, notExpected, message)
    if actual == notExpected then
        error(string.format("Assertion failed: value should not be %q. %s", 
            tostring(notExpected), message or ""), 2)
    end
end

local function AssertNil(value, message)
    if value ~= nil then
        error(string.format("Assertion failed: expected nil, got %q. %s", 
            tostring(value), message or ""), 2)
    end
end

local function AssertNotNil(value, message)
    if value == nil then
        error(string.format("Assertion failed: expected non-nil value. %s", 
            message or ""), 2)
    end
end

local function AssertTrue(condition, message)
    if condition ~= true then
        error(string.format("Assertion failed: expected true, got %q. %s", 
            tostring(condition), message or ""), 2)
    end
end

local function AssertFalse(condition, message)
    if condition ~= false then
        error(string.format("Assertion failed: expected false, got %q. %s", 
            tostring(condition), message or ""), 2)
    end
end

-- ============================================================================
-- Test Execution
-- ============================================================================

function TestRunner:Run()
    print("\n╔════════════════════════════════════════════════════════╗")
    print("║          " .. addonName .. " - Unit Test Suite        ║")
    print("╚════════════════════════════════════════════════════════╝\n")
    
    for _, suite in ipairs(self.suites) do
        print("▶ " .. suite.name)
        
        for _, test in ipairs(suite.tests) do
            self:RunTest(suite, test)
        end
        
        print("")
    end
    
    self:PrintSummary()
end

function TestRunner:RunTest(suite, test)
    self.stats.totalTests = self.stats.totalTests + 1
    
    local success, errorMsg = pcall(function()
        if suite.beforeEach then
            suite.beforeEach()
        end
        
        test.fn()
        
        if suite.afterEach then
            suite.afterEach()
        end
    end)
    
    if success then
        self.stats.passedTests = self.stats.passedTests + 1
        print("  ✓ " .. test.name)
    else
        self.stats.failedTests = self.stats.failedTests + 1
        print("  ✗ " .. test.name)
        print("    └─ " .. errorMsg)
    end
end

function TestRunner:PrintSummary()
    print("════════════════════════════════════════════════════════")
    print(string.format("Total Tests:   %d", self.stats.totalTests))
    print(string.format("Passed:        %d", self.stats.passedTests))
    print(string.format("Failed:        %d", self.stats.failedTests))
    print("════════════════════════════════════════════════════════")
    
    if self.stats.failedTests == 0 then
        print("✓ All tests passed!\n")
    else
        print("✗ Some tests failed!\n")
        os.exit(1)
    end
end

-- ============================================================================
-- Export Test Framework
-- ============================================================================

return {
    TestRunner = TestRunner,
    Assert = Assert,
    AssertEqual = AssertEqual,
    AssertNotEqual = AssertNotEqual,
    AssertNil = AssertNil,
    AssertNotNil = AssertNotNil,
    AssertTrue = AssertTrue,
    AssertFalse = AssertFalse,
}
