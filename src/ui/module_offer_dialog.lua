-- SlowedDownInviteTool - Offer to activate Modules
-- Lists the modules the player gained access to, all preselected (see module_access.lua).

local addonName, addon = ...

local WIDTH, ROW_HEIGHT, FIRST_ROW = 440, 40, 72

local Dialog = {}
Dialog.__index = Dialog

function Dialog:new(onAnswer)
    local self = setmetatable({ rows = {}, ids = {}, onAnswer = onAnswer }, Dialog)

    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetWidth(WIDTH)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(130)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetScript("OnMouseDown", function() frame:StartMoving() end)
    frame:SetScript("OnMouseUp", function() frame:StopMovingOrSizing() end)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.98)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    local title = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
    title:SetText(addon.L("MODULE_OFFER_TITLE"))

    local hint = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    hint:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -38)
    hint:SetWidth(WIDTH - 28)
    hint:SetJustifyH("LEFT")
    hint:SetText(addon.L("MODULE_OFFER_HINT"))
    addon.Styles.ApplyTextStyle(hint, "secondary")

    self.activateButton = addon.Styles.CreateFlatButton(
        frame, nil, 130, 26, addon.L("MODULE_OFFER_ACTIVATE"))
    self.activateButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 12)
    self.activateButton:SetScript("OnClick", function() self:Answer(true) end)

    self.declineButton = addon.Styles.CreateFlatButton(
        frame, nil, 130, 26, addon.L("MODULE_OFFER_DECLINE"))
    self.declineButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 12)
    self.declineButton:SetScript("OnClick", function() self:Answer(false) end)

    frame:Hide()
    return self
end

function Dialog:GetRow(index)
    local row = self.rows[index]
    if row then
        return row
    end

    local y = -FIRST_ROW - (index - 1) * ROW_HEIGHT
    row = { checkbox = addon.Checkbox:new(self.frame, 14, y, 18) }
    row.name = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    row.name:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 42, y - 2)
    addon.Styles.ApplyTextStyle(row.name, "normal")
    row.description = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    row.description:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 42, y - 18)
    row.description:SetWidth(WIDTH - 56)
    row.description:SetJustifyH("LEFT")
    row.description:SetWordWrap(false)
    addon.Styles.ApplyTextStyle(row.description, "secondary")

    self.rows[index] = row
    return row
end

-- Modules already listed keep their checkbox; new ones are checked.
function Dialog:Show(ids)
    local unchecked = {}
    for index, id in ipairs(self.ids) do
        unchecked[id] = not self.rows[index].checkbox:IsChecked()
    end
    self.ids = ids

    for index, id in ipairs(ids) do
        local definition = addon.Modules:Get(id)
        local row = self:GetRow(index)
        row.name:SetText(addon.L[definition.nameKey])
        row.description:SetText(addon.L[definition.descriptionKey])
        row.checkbox:SetChecked(not unchecked[id])
        row.checkbox:Show()
        row.name:Show()
        row.description:Show()
    end
    for index = #ids + 1, #self.rows do
        local row = self.rows[index]
        row.checkbox:Hide()
        row.name:Hide()
        row.description:Hide()
    end
    self.frame:SetHeight(FIRST_ROW + #ids * ROW_HEIGHT + 50)
    self.frame:Show()
end

function Dialog:Answer(activate)
    local ids, selected = self.ids, {}
    for index, id in ipairs(ids) do
        selected[id] = activate and self.rows[index].checkbox:IsChecked() or nil
    end
    self:Hide()
    self.onAnswer(ids, selected)
end

function Dialog:Hide()
    self.ids = {}
    self.frame:StopMovingOrSizing()
    self.frame:Hide()
end

function Dialog:IsShown()
    return self.frame:IsShown()
end

addon.ModuleOfferDialog = Dialog
addon.ui.ModuleOfferDialog = Dialog
