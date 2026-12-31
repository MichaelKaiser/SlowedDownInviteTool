-- SlowedDownInviteTool - Shared WoW API mocks for the import/commands/config/localization tests

local bootstrap = require("tests.bootstrap")

local helpers = {
    addon = bootstrap.addon,
    addonName = bootstrap.addonName,
    createdFrames = {},
}

-- ============================================================================
-- Frame mock
-- ============================================================================

local Frame = {}

local function noop() end

setmetatable(Frame, {
    -- Any other WoW widget method (they are all capitalised) is a harmless no-op.
    __index = function(_, key)
        if type(key) == "string" and key:match("^%u") then
            return noop
        end
    end,
})

local frameMeta = {
    __index = function(frame, key)
        return Frame[key]
    end,
}

local function NewFrame(kind, name, parent)
    local frame = setmetatable({
        kind = kind,
        name = name,
        parent = parent,
        children = {},
        scripts = {},
        events = {},
        points = {},
        width = 0,
        height = 0,
        shown = true,
        alpha = 1,
        movable = false,
        text = "",
    }, frameMeta)
    
    if parent and parent.children then
        table.insert(parent.children, frame)
    end
    table.insert(helpers.createdFrames, frame)
    return frame
end

function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:SetWidth(width) self.width = width end
function Frame:SetHeight(height) self.height = height end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
function Frame:SetPoint(...) table.insert(self.points, { ... }) end
function Frame:ClearAllPoints() self.points = {} end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown end
function Frame:SetScript(event, fn) self.scripts[event] = fn end
function Frame:GetScript(event) return self.scripts[event] end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:UnregisterEvent(event) self.events[event] = nil end
function Frame:UnregisterAllEvents() self.events = {} end
function Frame:IsEventRegistered(event) return self.events[event] == true end
function Frame:SetText(text) self.text = text end
function Frame:GetText() return self.text end
function Frame:SetAlpha(alpha) self.alpha = alpha end
function Frame:GetAlpha() return self.alpha end
function Frame:SetMovable(movable) self.movable = movable end
function Frame:IsMovable() return self.movable end
function Frame:SetBackdrop(backdrop)
    -- Modern clients only provide the backdrop API on frames created with BackdropTemplate.
    if not tostring(self.template):find("BackdropTemplate", 1, true) then
        error("SetBackdrop called on a frame created without BackdropTemplate", 2)
    end
    self.backdrop = backdrop
end
function Frame:GetBackdrop() return self.backdrop end
function Frame:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function Frame:SetTextColor(r, g, b, a) self.textColor = { r, g, b, a } end
function Frame:SetTexture(path) self.texture = path end
function Frame:SetScrollChild(child) self.scrollChild = child end
function Frame:CreateFontString(name) return NewFrame("FontString", name, self) end

function Frame:Fire(event, ...)
    local handler = self.scripts.OnEvent
    if handler then
        handler(self, event, ...)
    end
end

function Frame:Click(button)
    local handler = self.scripts.OnClick
    if handler then
        handler(self, button)
    end
end

-- ============================================================================
-- Global WoW API
-- ============================================================================

function helpers.InstallWoWMocks()
    _G.date = _G.date or os.date
    helpers.addon.logger:EnableChat(false)
    _G.CreateFrame = function(kind, name, parent, template)
        local frame = NewFrame(kind, name, parent)
        frame.template = template
        return frame
    end
    _G.UIParent = _G.UIParent or NewFrame("Frame", "UIParent")
    _G.SlashCmdList = _G.SlashCmdList or {}
    _G.IsLoggedIn = _G.IsLoggedIn or function() return helpers.loggedIn end
    _G.GetAddOnMetadata = function(_, field)
        return helpers.metadata[field]
    end
    
    helpers.loggedIn = false
    helpers.metadata = { Title = "SlowedDownInviteTool", Version = "0.1.0", Author = "SlowedDown Dev Team" }
    helpers.addon.VERSION = helpers.addon.VERSION or "0.1.0"
end

function helpers.InstallLibStub(libs)
    _G.LibStub = {
        GetLibrary = function(_, name)
            return libs[name]
        end,
    }
end

function helpers.RemoveLibStub()
    _G.LibStub = nil
end

-- Calls fn while collecting everything printed; returns the printed lines.
function helpers.CapturePrint(fn, ...)
    local lines = {}
    local originalPrint = _G.print
    _G.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do
            parts[i] = tostring((select(i, ...)))
        end
        table.insert(lines, table.concat(parts, " "))
    end
    
    local ok, err = pcall(fn, ...)
    _G.print = originalPrint
    if not ok then
        error(err, 0)
    end
    return lines
end

function helpers.Joined(lines)
    return table.concat(lines, "\n")
end

-- Loads src modules through the bootstrap loader (called with addonName, addon like WoW does).
function helpers.Load(...)
    for _, path in ipairs({ ... }) do
        require(path)
    end
    return helpers.addon
end

function helpers.SetLocale(locale)
    helpers.addon.L.activeLocale = locale
end

return helpers
