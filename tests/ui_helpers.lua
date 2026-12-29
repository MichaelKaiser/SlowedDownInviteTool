-- Minimal WoW frame API mock for UI tests (window and table system)

local helpers = {}

local widgetMethods = {}

-- Unknown Set*/Register*/Enable* style calls are accepted and ignored.
local function NoOp() end

local widgetMeta = {
    __index = function(_, key)
        if widgetMethods[key] then
            return widgetMethods[key]
        end
        if type(key) == "string" and key:match("^%u") then
            return NoOp
        end
        return nil
    end,
}

local function NewWidget(kind, name, parent)
    local widget = {
        kind = kind,
        name = name,
        parent = parent,
        width = 0,
        height = 0,
        left = 0,
        top = 0,
        shown = true,
        scripts = {},
        points = {},
        text = "",
        color = nil,
        backdropColor = nil,
    }
    return setmetatable(widget, widgetMeta)
end

function widgetMethods:SetSize(w, h) self.width, self.height = w, h end
function widgetMethods:SetWidth(w) self.width = w end
function widgetMethods:SetHeight(h) self.height = h end
function widgetMethods:GetWidth() return self.width end
function widgetMethods:GetHeight() return self.height end
function widgetMethods:GetTop() return self.top end
function widgetMethods:GetLeft() return self.left end
function widgetMethods:GetEffectiveScale() return 1 end
function widgetMethods:SetFrameLevel(level) self.frameLevel = level end
function widgetMethods:GetFrameLevel() return self.frameLevel or (self.parent and self.parent:GetFrameLevel()) or 0 end
function widgetMethods:IsMouseOver() return false end
function widgetMethods:EnableKeyboard(enabled) self.keyboardEnabled = enabled end
function widgetMethods:EnableMouse(enabled) self.mouseEnabled = enabled end
function widgetMethods:SetVerticalScroll(offset) self.verticalScroll = offset end
function widgetMethods:GetVerticalScroll() return self.verticalScroll or 0 end

function widgetMethods:SetPoint(point, relativeTo, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
    self.lastY = y
end

function widgetMethods:ClearAllPoints() self.points = {} end

function widgetMethods:Show() self.shown = true end
function widgetMethods:Hide() self.shown = false end
function widgetMethods:IsShown() return self.shown end
function widgetMethods:IsVisible() return self.shown end

function widgetMethods:SetScript(scriptType, fn) self.scripts[scriptType] = fn end
function widgetMethods:GetScript(scriptType) return self.scripts[scriptType] end

function widgetMethods:SetText(text) self.text = text end
function widgetMethods:GetText() return self.text end
function widgetMethods:SetTextColor(r, g, b, a) self.color = { r, g, b, a } end
function widgetMethods:SetTexture(path) self.texture = path end

-- Modern clients only provide the backdrop API on frames created with BackdropTemplate.
function widgetMethods:SetBackdrop(backdrop)
    if self.requireBackdropTemplate and not tostring(self.template):find("BackdropTemplate", 1, true) then
        error("attempt to call method 'SetBackdrop' (a nil value): frame created without BackdropTemplate", 2)
    end
    self.backdrop = backdrop
end
function widgetMethods:GetBackdrop() return self.backdrop end
function widgetMethods:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function widgetMethods:SetBackdropBorderColor(r, g, b, a) self.backdropBorderColor = { r, g, b, a } end

function widgetMethods:SetMovable(movable) self.movable = movable end
function widgetMethods:IsMovable() return self.movable end
function widgetMethods:SetShown(shown) self.shown = shown and true or false end
function widgetMethods:StartMoving() self.moving = true end
function widgetMethods:StopMovingOrSizing() self.moving = false end

function widgetMethods:CreateFontString(name)
    return NewWidget("FontString", name, self)
end

function widgetMethods:CreateTexture(name)
    return NewWidget("Texture", name, self)
end

function widgetMethods:CreateLine(name)
    return NewWidget("Line", name, self)
end

function widgetMethods:SetScrollChild(child) self.scrollChild = child end

function widgetMethods:SetNormalFontObject()
    self.fontString = self.fontString or NewWidget("FontString", nil, self)
end

function widgetMethods:GetFontString()
    self.fontString = self.fontString or NewWidget("FontString", nil, self)
    return self.fontString
end

function widgetMethods:SetNormalTexture()
    self.normalTexture = self.normalTexture or NewWidget("Texture", nil, self)
end

function widgetMethods:GetNormalTexture()
    self.normalTexture = self.normalTexture or NewWidget("Texture", nil, self)
    return self.normalTexture
end

function widgetMethods:SetHighlightTexture()
    self.highlightTexture = self.highlightTexture or NewWidget("Texture", nil, self)
end

function widgetMethods:GetHighlightTexture()
    self.highlightTexture = self.highlightTexture or NewWidget("Texture", nil, self)
    return self.highlightTexture
end

function helpers.InstallWoWMock()
    local uiParent = NewWidget("Frame", "UIParent")
    uiParent.width, uiParent.height = 1920, 1080
    uiParent.top = 1080

    _G.UIParent = uiParent
    _G.CreateFrame = function(frameType, name, parent, template)
        local frame = NewWidget(frameType, name, parent)
        frame.template = template
        frame.requireBackdropTemplate = true
        frame.width, frame.height = 100, 100
        frame.top = 0
        if name then
            _G[name] = frame
        end
        return frame
    end
    _G.GetCursorPosition = function() return 0, 0 end
    _G.date = _G.date or os.date
    _G.unpack = _G.unpack or table.unpack

    return uiParent
end

return helpers
