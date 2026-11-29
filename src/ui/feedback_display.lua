-- SlowedDownInviteTool - Feedback Display System
-- Toast notifications for invite results

local addonName, addon = ...

-- ============================================================================
-- Feedback Display Class
-- ============================================================================

local FeedbackDisplay = {}
FeedbackDisplay.__index = FeedbackDisplay

function FeedbackDisplay:new(parent)
    local self = setmetatable({}, FeedbackDisplay)
    
    if not parent then
        addon.log.warn("FeedbackDisplay: No parent provided")
        return self
    end
    
    -- Container
    self.parent = parent
    self.container = CreateFrame("Frame", nil, parent)
    self.container:SetSize(300, 400)
    self.container:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 10, -5)
    
    -- Message list
    self.messages = {}
    self.maxMessages = 5
    self.messageHeight = 25
    self.messagePadding = 2
    
    -- Colors
    self.colors = {
        success = { 0.2, 1.0, 0.2 },  -- Green
        error = { 1.0, 0.2, 0.2 },    -- Red
        warning = { 1.0, 0.8, 0.0 },  -- Orange
    }
    
    -- Styling
    self.font = "Fonts/FRIZQT__.TTF"
    self.fontSize = 11
    
    addon.log.debug("FeedbackDisplay created")
    
    return self
end

-- ============================================================================
-- Message Display
-- ============================================================================

function FeedbackDisplay:AddMessage(messageType, text)
    if not text or text == "" then
        return false
    end
    
    -- Validate message type
    if not self.colors[messageType] then
        addon.log.warn("Invalid message type: %s", messageType)
        messageType = "warning"
    end
    
    -- Create message frame
    local messageFrame = CreateFrame("Frame", nil, self.container, "BackdropTemplate")
    messageFrame:SetSize(280, self.messageHeight)
    messageFrame:SetPoint("TOPLEFT", self.container, "TOPLEFT", 0, -((#self.messages) * (self.messageHeight + self.messagePadding)))
    
    -- Background
    messageFrame:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    messageFrame:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
    messageFrame:SetBackdropBorderColor(unpack(self.colors[messageType]))
    
    -- Text
    local textFS = messageFrame:CreateFontString(nil, "OVERLAY")
    textFS:SetFont(self.font, self.fontSize, "OUTLINE")
    textFS:SetPoint("LEFT", messageFrame, "LEFT", 5, 0)
    textFS:SetPoint("RIGHT", messageFrame, "RIGHT", -5, 0)
    textFS:SetJustifyH("LEFT")
    textFS:SetJustifyV("MIDDLE")
    textFS:SetNonSpaceWrap(true)
    textFS:SetText(text)
    textFS:SetTextColor(unpack(self.colors[messageType]))
    
    -- Store message
    table.insert(self.messages, {
        frame = messageFrame,
        type = messageType,
        text = text,
        createdAt = GetTime()
    })
    
    -- Auto-remove after 5 seconds
    messageFrame:SetScript("OnUpdate", function(frame, elapsed)
        local message = self.messages[1]
        if message and (GetTime() - message.createdAt) > 5 then
            self:RemoveMessage(1)
        end
    end)
    
    -- Remove oldest if max reached
    while #self.messages > self.maxMessages do
        self:RemoveMessage(1)
    end
    
    addon.log.debug("Added %s message: %s", messageType, text)
    
    return true
end

function FeedbackDisplay:RemoveMessage(index)
    if not self.messages[index] then
        return false
    end
    
    local message = self.messages[index]
    
    if message.frame then
        message.frame:Hide()
        message.frame = nil
    end
    
    table.remove(self.messages, index)
    
    -- Reposition remaining messages
    for i, msg in ipairs(self.messages) do
        if msg.frame then
            msg.frame:SetPoint("TOPLEFT", self.container, "TOPLEFT", 0, -((i - 1) * (self.messageHeight + self.messagePadding)))
        end
    end
    
    return true
end

function FeedbackDisplay:ClearMessages()
    while #self.messages > 0 do
        self:RemoveMessage(1)
    end
    
    addon.log.debug("All messages cleared")
    
    return true
end

-- ============================================================================
-- Display Messages from Feedback List
-- ============================================================================

function FeedbackDisplay:DisplayFeedback(feedbackMessages)
    if not feedbackMessages then
        return false
    end
    
    self:ClearMessages()
    
    for _, feedback in ipairs(feedbackMessages) do
        self:AddMessage(feedback.type, feedback.message)
    end
    
    addon.log.debug("Displayed %d feedback messages", #feedbackMessages)
    
    return true
end

-- ============================================================================
-- Status Overview
-- ============================================================================

function FeedbackDisplay:DisplaySummary(successCount, failedCount, totalCount)
    self:ClearMessages()
    
    if failedCount == 0 then
        self:AddMessage("success", string.format("✓ %d / %d erfolgreich eingeladen", successCount, totalCount))
    elseif successCount == 0 then
        self:AddMessage("error", string.format("✗ 0 / %d eingeladen - Alle Einladungen fehlgeschlagen", totalCount))
    else
        self:AddMessage("warning", string.format("⚠ %d / %d erfolgreich, %d fehlgeschlagen", successCount, totalCount, failedCount))
    end
    
    return true
end

-- ============================================================================
-- Visibility
-- ============================================================================

function FeedbackDisplay:Show()
    self.container:Show()
end

function FeedbackDisplay:Hide()
    self.container:Hide()
end

function FeedbackDisplay:IsVisible()
    return self.container:IsVisible()
end

-- ============================================================================
-- Configuration
-- ============================================================================

function FeedbackDisplay:SetMaxMessages(max)
    self.maxMessages = max
    
    while #self.messages > max do
        self:RemoveMessage(1)
    end
end

function FeedbackDisplay:SetMessageHeight(height)
    self.messageHeight = height
end

function FeedbackDisplay:SetColors(colorTable)
    if not colorTable then
        return false
    end
    
    for key, color in pairs(colorTable) do
        self.colors[key] = color
    end
    
    return true
end

-- ============================================================================
-- Query Functions
-- ============================================================================

function FeedbackDisplay:GetMessageCount()
    return #self.messages
end

function FeedbackDisplay:GetMessages()
    return self.messages
end

-- ============================================================================
-- Cleanup
-- ============================================================================

function FeedbackDisplay:Destroy()
    self:ClearMessages()
    
    if self.container then
        self.container:Hide()
        self.container = nil
    end
    
    addon.log.debug("FeedbackDisplay destroyed")
end

-- ============================================================================
-- Export
-- ============================================================================

addon.FeedbackDisplay = FeedbackDisplay
addon.ui.FeedbackDisplay = FeedbackDisplay

addon.log.debug("Feedback Display system loaded")

return FeedbackDisplay
