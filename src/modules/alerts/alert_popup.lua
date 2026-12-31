-- SlowedDownInviteTool - Alert Popup
-- Shows the oldest waiting alert like a Battle.net notice: symbol, text, OK and the number of
-- further alerts. It stays hidden in combat.

local addonName, addon = ...

local WIDTH, MIN_HEIGHT = 320, 92
local ICON_SIZE = 48
local TEXT_LEFT = 12 + ICON_SIZE + 12
local TEXT_TOP = 16
local BUTTON_AREA = 44
local BADGE_SIZE = 24
local DEFAULT_TOP = -120
local FRAME_LEVEL = 140
local STATE_NAME = "alertPopup"
-- Several alerts raised at once sound only once
local SOUND_PAUSE = 1
local UI_BNET_TOAST = 18019

local BADGE_TEXTURE = addon.ASSET_PATH .. "alert_badge.tga"

local AlertPopup = { announced = 0 }

local function Now()
    return (_G.GetTime or os.clock)()
end

function AlertPopup:Create()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, MIN_HEIGHT)
    frame:SetPoint("TOP", UIParent, "TOP", 0, DEFAULT_TOP)
    addon.windowStateManager:RestoreFramePosition(STATE_NAME, frame)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(FRAME_LEVEL)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetScript("OnMouseDown", function() frame:StartMoving() end)
    frame:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        addon.windowStateManager:SaveFramePosition(STATE_NAME, frame)
    end)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.98)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    self.icon = frame:CreateTexture(nil, "ARTWORK")
    self.icon:SetSize(ICON_SIZE, ICON_SIZE)
    self.icon:SetPoint("LEFT", frame, "LEFT", 12, 0)

    local text = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    text:SetPoint("TOPLEFT", frame, "TOPLEFT", TEXT_LEFT, -TEXT_TOP)
    text:SetWidth(WIDTH - TEXT_LEFT - 20)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    text:SetWordWrap(true)
    text:SetMaxLines(6)
    addon.Styles.ApplyTextStyle(text, "normal")
    self.text = text

    self.okButton = addon.Styles.CreateFlatButton(frame, nil, 70, 22, addon.L("ALERT_OK"))
    self.okButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 10)
    self.okButton:SetScript("OnClick", function()
        addon.Alerts:Remove(self.shownId)
    end)

    local badge = CreateFrame("Frame", nil, frame)
    badge:SetSize(BADGE_SIZE, BADGE_SIZE)
    badge:SetPoint("CENTER", frame, "TOPRIGHT", -6, -6)
    badge:SetFrameLevel(FRAME_LEVEL + 5)
    local circle = badge:CreateTexture(nil, "BACKGROUND")
    circle:SetTexture(BADGE_TEXTURE)
    circle:SetAllPoints(badge)
    self.count = badge:CreateFontString(nil, "OVERLAY", "SDIT_FontSmall")
    self.count:SetPoint("CENTER", badge, "CENTER", 0, 0)
    self.count:SetTextColor(1, 1, 1, 1)
    self.badge = badge

    frame:Hide()
end

function AlertPopup:Announce()
    local newest = addon.Alerts:GetNewestId()
    if newest <= self.announced then
        return
    end
    self.announced = newest
    if _G.PlaySound and (not self.soundAt or Now() - self.soundAt >= SOUND_PAUSE) then
        self.soundAt = Now()
        PlaySound(_G.SOUNDKIT and SOUNDKIT.UI_BNET_TOAST or UI_BNET_TOAST)
    end
end

function AlertPopup:Refresh()
    local alert = self.active and not self.inCombat and addon.Alerts:GetCurrent()
    if not alert then
        self:Hide()
        return
    end
    if not self.frame then
        self:Create()
    end

    self.shownId = alert.id
    self.icon:SetTexture(addon.Alerts.TEXTURES[alert.icon])
    self.text:SetText(alert.text)
    local textHeight = self.text:GetStringHeight() or 0
    self.frame:SetHeight(math.max(MIN_HEIGHT, textHeight + TEXT_TOP + BUTTON_AREA))

    local waiting = addon.Alerts:Count() - 1
    if waiting > 0 then
        self.count:SetText(waiting > 99 and "99+" or tostring(waiting))
        self.badge:Show()
    else
        self.badge:Hide()
    end

    self.frame:Show()
    self:Announce()
end

function AlertPopup:IsShown()
    return self.frame ~= nil and self.frame:IsShown() and true or false
end

function AlertPopup:Hide()
    if self.frame then
        self.frame:StopMovingOrSizing()
        self.frame:Hide()
    end
end

function AlertPopup:Start()
    self.active = true
    self.inCombat = _G.InCombatLockdown ~= nil and InCombatLockdown() and true or false
    addon.events:Register("alerts.popup", "ALERTS_CHANGED", function()
        self:Refresh()
    end)
    if not self.combatFrame then
        self.combatFrame = CreateFrame("Frame")
        -- InCombatLockdown() is still false while PLAYER_REGEN_DISABLED is delivered
        self.combatFrame:SetScript("OnEvent", function(_, event)
            self.inCombat = event == "PLAYER_REGEN_DISABLED"
            self:Refresh()
        end)
    end
    self.combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    self.combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:Refresh()
end

function AlertPopup:Stop()
    self.active = false
    if self.combatFrame then
        self.combatFrame:UnregisterAllEvents()
    end
    self:Hide()
end

addon.AlertPopup = AlertPopup
