-- SlowedDownInviteTool - Module Management
-- Keeps three things apart for every module: what the player wants (saved per character),
-- whether the module is currently available and whether it is actually running.

local addonName, addon = ...

-- Module ids are sent to other players, so they are short and lower case
local MAX_ID_LENGTH = 16

local Modules = {
    definitions = {},
    ids = {},
    active = {},
    failed = {},
    started = false,
}

function Modules:IsValidId(id)
    return type(id) == "string" and #id <= MAX_ID_LENGTH and id:match("^[a-z]+$") ~= nil
end

-- definition = {
--     nameKey, descriptionKey,
--     shortNameKey = for narrow places like the version overview (defaults to nameKey),
--     planned = true for modules that are not implemented yet,
--     needsRight = true when isAvailable depends on the player's rights (see module_access.lua),
--     dependencies = { id, ... },
--     isAvailable = function() -> boolean, reasonKey,
--     onEnable = function(), onDisable = function(),
-- }
-- Subscriptions made with the module id (or "<id>.<part>") as owner are removed automatically.
function Modules:Register(id, definition)
    assert(self:IsValidId(id), "invalid module id: " .. tostring(id))
    assert(not self.definitions[id], "module registered twice: " .. id)
    definition.dependencies = definition.dependencies or {}
    -- Dependencies come first: this fixes the start order and rules out cycles
    for _, dependency in ipairs(definition.dependencies) do
        assert(self.definitions[dependency], "module " .. id .. " needs unregistered module " .. dependency)
    end
    self.definitions[id] = definition
    self.ids[#self.ids + 1] = id
end

function Modules:GetIds()
    return self.ids
end

function Modules:Get(id)
    return self.definitions[id]
end

-- Modules are enabled unless the player switched them off.
function Modules:IsEnabled(id)
    return addon.SettingsManager:GetSetting("modules", id, true) ~= false
end

function Modules:IsActive(id)
    return self.active[id] == true
end

function Modules:GetAvailability(id)
    local definition = self.definitions[id]
    if not definition or definition.planned then
        return false, "MODULE_STATUS_PLANNED"
    end
    if not definition.isAvailable then
        return true
    end
    local ok, available, reasonKey = pcall(definition.isAvailable)
    if not ok then
        addon.log.error("Availability check of module %s failed: %s", id, tostring(available))
        return false
    end
    return available == true, reasonKey
end

-- Returns "planned", "disabled", "unavailable" (plus reason), "error", "active" or "inactive".
function Modules:GetStatus(id)
    local definition = self.definitions[id]
    if not definition or definition.planned then
        return "planned"
    end
    if not self:IsEnabled(id) then
        return "disabled"
    end
    local available, reasonKey = self:GetAvailability(id)
    if not available then
        return "unavailable", reasonKey
    end
    if self.failed[id] then
        return "error"
    end
    return self.active[id] and "active" or "inactive"
end

function Modules:SetEnabled(id, enabled)
    local definition = self.definitions[id]
    if not definition or definition.planned then
        return false
    end
    addon.SettingsManager:SetSetting("modules", id, enabled and true or false)
    self.failed[id] = nil
    self:Refresh()
    return true
end

local function Release(id)
    addon.events:UnregisterAll(id)
    addon.UI:UnregisterAll(id)
    addon.Comm:UnregisterAll(id)
end

local function Run(id, callback)
    if not callback then
        return true
    end
    local ok, err = pcall(callback)
    if not ok then
        addon.log.error("Module %s failed: %s", id, tostring(err))
    end
    return ok
end

function Modules:_Deactivate(id)
    self.active[id] = nil
    Run(id, self.definitions[id].onDisable)
    Release(id)
end

function Modules:_Activate(id)
    for _, dependency in ipairs(self.definitions[id].dependencies) do
        if not self.active[dependency] then
            return
        end
    end
    if Run(id, self.definitions[id].onEnable) then
        self.active[id] = true
    else
        self.failed[id] = true
        self:_Deactivate(id)
    end
end

function Modules:_Apply()
    local wanted = {}
    for _, id in ipairs(self.ids) do
        wanted[id] = self:IsEnabled(id) and self:GetAvailability(id) and not self.failed[id]
        for _, dependency in ipairs(self.definitions[id].dependencies) do
            wanted[id] = wanted[id] and wanted[dependency]
        end
    end

    -- Dependents stop before their dependencies and start after them
    for index = #self.ids, 1, -1 do
        local id = self.ids[index]
        if self.active[id] and not wanted[id] then
            self:_Deactivate(id)
        end
    end
    for _, id in ipairs(self.ids) do
        if wanted[id] and not self.active[id] then
            self:_Activate(id)
        end
    end
end

-- Starts and stops modules until they match choice and availability; safe to call repeatedly.
function Modules:Refresh()
    if not self.started then
        return
    end
    if self.refreshing then
        self.dirty = true
        return
    end
    self.refreshing = true
    repeat
        self.dirty = false
        self:_Apply()
    until not self.dirty
    self.refreshing = false
    addon.events:FireEvent("MODULES_CHANGED")
end

function Modules:Start()
    self.started = true
    addon.events:Register("core.modules", "ROLE_CHANGED", function()
        self:Refresh()
    end)
    self:Refresh()
end

addon.Modules = Modules
addon.core.Modules = Modules
