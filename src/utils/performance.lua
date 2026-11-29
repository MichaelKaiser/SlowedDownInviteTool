-- SlowedDownInviteTool - Performance Monitoring
-- CPU and Memory profiling utilities

local addonName, addon = ...

-- ============================================================================
-- Performance Monitor Class
-- ============================================================================

local PerformanceMonitor = {}
PerformanceMonitor.__index = PerformanceMonitor

function PerformanceMonitor:new(name)
    local self = setmetatable({}, PerformanceMonitor)
    self.name = name or "Monitor"
    self.measurements = {}
    self.startTime = nil
    self.startMemory = nil
    return self
end

-- ============================================================================
-- CPU Time Measurement
-- ============================================================================

function PerformanceMonitor:Start()
    self.startTime = GetTime()
    self.startMemory = collectgarbage("count")
end

function PerformanceMonitor:Stop()
    if not self.startTime then
        addon.log.warn("Monitor not started")
        return 0, 0
    end
    
    local endTime = GetTime()
    local endMemory = collectgarbage("count")
    
    local cpuTime = (endTime - self.startTime) * 1000  -- Convert to milliseconds
    local memoryDelta = endMemory - self.startMemory
    
    self.startTime = nil
    self.startMemory = nil
    
    return cpuTime, memoryDelta
end

function PerformanceMonitor:Measure(func, ...)
    if type(func) ~= "function" then
        return nil, "First argument must be a function"
    end
    
    self:Start()
    local result = func(...)
    local cpuTime, memoryDelta = self:Stop()
    
    return result, cpuTime, memoryDelta
end

-- ============================================================================
-- Measurement Recording
-- ============================================================================

function PerformanceMonitor:Record(label, cpuTime, memoryDelta)
    if not self.measurements[label] then
        self.measurements[label] = {
            count = 0,
            totalTime = 0,
            minTime = math.huge,
            maxTime = 0,
            totalMemory = 0,
            avgTime = 0,
        }
    end
    
    local stats = self.measurements[label]
    stats.count = stats.count + 1
    stats.totalTime = stats.totalTime + cpuTime
    stats.minTime = math.min(stats.minTime, cpuTime)
    stats.maxTime = math.max(stats.maxTime, cpuTime)
    stats.totalMemory = stats.totalMemory + (memoryDelta or 0)
    stats.avgTime = stats.totalTime / stats.count
end

function PerformanceMonitor:MeasureAndRecord(label, func, ...)
    if type(func) ~= "function" then
        return nil, "Second argument must be a function"
    end
    
    local result, cpuTime, memoryDelta = self:Measure(func, ...)
    self:Record(label, cpuTime, memoryDelta)
    
    return result
end

-- ============================================================================
-- Statistics Retrieval
-- ============================================================================

function PerformanceMonitor:GetStats(label)
    return self.measurements[label]
end

function PerformanceMonitor:GetAllStats()
    return self.measurements
end

function PerformanceMonitor:PrintStats()
    if self:IsEmpty() then
        addon.log.info("[%s] No measurements recorded", self.name)
        return
    end
    
    addon.log.info("[%s] Performance Statistics:", self.name)
    addon.log.info("=" .. string.rep("=", 70))
    
    for label, stats in pairs(self.measurements) do
        addon.log.info(label .. ":")
        addon.log.info("  Calls:        %d", stats.count)
        addon.log.info("  Avg Time:     %.3f ms", stats.avgTime)
        addon.log.info("  Min Time:     %.3f ms", stats.minTime)
        addon.log.info("  Max Time:     %.3f ms", stats.maxTime)
        addon.log.info("  Total Time:   %.3f ms", stats.totalTime)
        addon.log.info("  Mem Delta:    %.2f KB", stats.totalMemory)
        addon.log.info("")
    end
    
    addon.log.info("=" .. string.rep("=", 70))
end

function PerformanceMonitor:PrintSummary()
    local totalCalls = 0
    local totalTime = 0
    local totalMemory = 0
    
    for _, stats in pairs(self.measurements) do
        totalCalls = totalCalls + stats.count
        totalTime = totalTime + stats.totalTime
        totalMemory = totalMemory + stats.totalMemory
    end
    
    addon.log.info("[%s] Summary:", self.name)
    addon.log.info("  Total Measurements: %d", totalCalls)
    addon.log.info("  Total Time:         %.3f ms", totalTime)
    addon.log.info("  Total Memory:       %.2f KB", totalMemory)
end

-- ============================================================================
-- Memory Profiling
-- ============================================================================

function PerformanceMonitor:GetMemoryUsage()
    return collectgarbage("count")  -- Returns KB
end

function PerformanceMonitor:PrintMemoryUsage()
    local memory = self:GetMemoryUsage()
    addon.log.info("[%s] Memory Usage: %.2f KB (%.2f MB)", self.name, memory, memory / 1024)
end

function PerformanceMonitor:GarbageCollect()
    collectgarbage("collect")
    addon.log.debug("[%s] Garbage collection triggered", self.name)
end

-- ============================================================================
-- Reset & Clear
-- ============================================================================

function PerformanceMonitor:Clear()
    self.measurements = {}
    self.startTime = nil
    self.startMemory = nil
    addon.log.debug("[%s] Monitor cleared", self.name)
end

function PerformanceMonitor:IsEmpty()
    return self:GetMeasurementCount() == 0
end

function PerformanceMonitor:GetMeasurementCount()
    local count = 0
    for _ in pairs(self.measurements) do
        count = count + 1
    end
    return count
end

-- ============================================================================
-- Global Performance Monitor Instance
-- ============================================================================

local globalMonitor = PerformanceMonitor:new("Global")

local function CreateMonitor(name)
    return PerformanceMonitor:new(name)
end

-- ============================================================================
-- Throttle & Debounce Profiling
-- ============================================================================

local function ProfileThrottle(key, func, delay, label)
    if not globalMonitor.throttleCache then
        globalMonitor.throttleCache = {}
    end
    
    if not globalMonitor.throttleCache[key] then
        globalMonitor.throttleCache[key] = {
            lastCall = 0,
            timer = nil,
        }
    end
    
    local cache = globalMonitor.throttleCache[key]
    local now = GetTime()
    
    if now - cache.lastCall >= delay then
        cache.lastCall = now
        globalMonitor:MeasureAndRecord(label or ("throttle_" .. key), func)
    else
        if cache.timer then
            return
        end
        
        cache.timer = C_Timer.After(delay - (now - cache.lastCall), function()
            cache.lastCall = GetTime()
            cache.timer = nil
            globalMonitor:MeasureAndRecord(label or ("throttle_" .. key), func)
        end)
    end
end

local function ProfileDebounce(key, func, delay, label)
    if not globalMonitor.debounceCache then
        globalMonitor.debounceCache = {}
    end
    
    if not globalMonitor.debounceCache[key] then
        globalMonitor.debounceCache[key] = {
            timer = nil,
        }
    end
    
    local cache = globalMonitor.debounceCache[key]
    
    if cache.timer then
        C_Timer.After(0.001, function()
            cache.timer:Cancel()
        end)
    end
    
    cache.timer = C_Timer.After(delay, function()
        globalMonitor:MeasureAndRecord(label or ("debounce_" .. key), func)
        cache.timer = nil
    end)
end

-- ============================================================================
-- Export Performance Monitor
-- ============================================================================

addon.PerformanceMonitor = PerformanceMonitor
addon.performance = globalMonitor
addon.CreateMonitor = CreateMonitor
addon.ProfileThrottle = ProfileThrottle
addon.ProfileDebounce = ProfileDebounce

addon.core.PerformanceMonitor = PerformanceMonitor
addon.core.performance = globalMonitor

addon.log.debug("Performance monitoring module loaded")

return {
    PerformanceMonitor = PerformanceMonitor,
    CreateMonitor = CreateMonitor,
    ProfileThrottle = ProfileThrottle,
    ProfileDebounce = ProfileDebounce,
}
