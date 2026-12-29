-- SlowedDownInviteTool - Tag Management Tab
-- The guild master defines tags, their rights and the guild ranks that get them automatically.

local addonName, addon = ...

addon.TagManagement = addon.TagManagement or {}

local LIST_WIDTH = 130
local FORM_X = 175
local INPUT_X = FORM_X + 90
local ROW_HEIGHT = 22
local CHECK_ROW_HEIGHT = 18
local RANK_COLUMN_WIDTH = 175
local RIGHTS_Y = -108
local RANKS_Y = -238

local ERRORS = {
    forbidden = "GUILD_FORBIDDEN",
    protected = "TAGS_PROTECTED",
    invalid_name = "TAGS_INVALID_NAME",
    duplicate_name = "TAGS_DUPLICATE_NAME",
    too_long = "TAGS_TOO_LONG",
    too_many = "TAGS_TOO_MANY",
}

local TagsTab = {}
TagsTab.__index = TagsTab

local function CreateLabel(panel, text, x, y, style)
    local label = panel:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    label:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    label:SetText(text)
    addon.Styles.ApplyTextStyle(label, style or "normal")
    return label
end

local function CreateCheck(panel, x, y, text)
    local check = { checkbox = addon.Checkbox:new(panel, x, y, 16) }
    check.label = panel:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    check.label:SetPoint("LEFT", check.checkbox.frame, "RIGHT", 6, 0)
    check.label:SetJustifyH("LEFT")
    check.label:SetWordWrap(false)
    check.label:SetText(text or "")
    addon.Styles.ApplyTextStyle(check.label, "normal")
    return check
end

function TagsTab:new(window, panel, title)
    local self = setmetatable({ window = window, panel = panel, rightChecks = {}, rankChecks = {} }, TagsTab)
    local layout = window.LAYOUT
    local height = window.content:GetHeight()
    local formWidth = window.content:GetWidth() - FORM_X - layout.padding

    self.list = window:CreateRowList(panel, LIST_WIDTH, height - 40 - layout.buttonHeight - 2 * layout.padding,
        ROW_HEIGHT)
    self.list.scroll:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)

    self.newButton = addon.Styles.CreateFlatButton(
        panel, nil, LIST_WIDTH, layout.buttonHeight, addon.L("TAGS_NEW"))
    self.newButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", layout.padding, layout.padding)
    self.newButton:SetScript("OnClick", function() self:Select(nil) end)

    CreateLabel(panel, addon.L("TAGS_NAME"), FORM_X, -40)
    local background
    self.nameInput, background = window:CreateInput(panel, formWidth - 90)
    background:SetPoint("TOPLEFT", panel, "TOPLEFT", INPUT_X, -34)
    CreateLabel(panel, addon.L("TAGS_DESCRIPTION"), FORM_X, -66)
    self.descriptionInput, background = window:CreateInput(panel, formWidth - 90)
    background:SetPoint("TOPLEFT", panel, "TOPLEFT", INPUT_X, -60)

    CreateLabel(panel, addon.L("TAGS_RIGHTS"), FORM_X, RIGHTS_Y + 18, "secondary")
    for index, right in ipairs(addon.Roles:GetRights()) do
        local module = right.module and addon.Modules:Get(right.module)
        local text = addon.L(module and module.nameKey or "RIGHTS_GENERAL") .. ": " .. addon.L(right.labelKey)
        local check = CreateCheck(panel, FORM_X, RIGHTS_Y - (index - 1) * CHECK_ROW_HEIGHT, text)
        check.id = right.id
        self.rightChecks[index] = check
    end

    CreateLabel(panel, addon.L("TAGS_RANKS"), FORM_X, RANKS_Y + 18, "secondary")

    self.status = window:CreateStatusText(panel, formWidth)
    self.status:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", FORM_X, layout.padding + layout.buttonHeight + 6)

    self.saveButton = addon.Styles.CreateFlatButton(
        panel, nil, layout.buttonWidth, layout.buttonHeight, addon.L("BUTTON_SAVE"))
    self.saveButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -layout.padding, layout.padding)
    self.saveButton:SetScript("OnClick", function() self:Save() end)

    self.deleteButton = addon.Styles.CreateFlatButton(
        panel, nil, 140, layout.buttonHeight, addon.L("BUTTON_DELETE"), "danger")
    self.deleteButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", FORM_X, layout.padding)
    self.deleteButton:SetScript("OnClick", function() self:Delete() end)
    return self
end

function TagsTab:RenderList()
    local tags = addon.TagData:GetTags()
    for index, tag in ipairs(tags) do
        local row = self.list:GetRow(index, function(row)
            row.name = self.window:CreateCell(row.frame, 6, LIST_WIDTH - 8, "")
            row.frame:SetScript("OnClick", function() self:Select(row.id) end)
        end)
        row.id = tag.id
        row.name:SetText(tag.name)
        addon.Styles.ApplyTextStyle(row.name, tag.id == self.selectedId and "success" or "normal")
    end
    self.list:Update(#tags)
end

function TagsTab:RenderRanks(tag)
    local ranks = addon.Roles:GetGuildRanks()
    for index, rank in ipairs(ranks) do
        local check = self.rankChecks[index]
        if not check then
            local column = (index - 1) % 2
            check = CreateCheck(self.panel, FORM_X + column * RANK_COLUMN_WIDTH,
                RANKS_Y - math.floor((index - 1) / 2) * CHECK_ROW_HEIGHT)
            check.label:SetWidth(RANK_COLUMN_WIDTH - 26)
            self.rankChecks[index] = check
        end
        check.rank = rank.index
        check.label:SetText(rank.name)
        check.checkbox:SetChecked(tag ~= nil and (tag.ranks[rank.index] == true
            or (tag.officerRanks and addon.Roles:IsOfficerRank(rank.index))))
        check.checkbox:Show()
        check.label:Show()
    end
    for index = #ranks + 1, #self.rankChecks do
        self.rankChecks[index].rank = nil
        self.rankChecks[index].checkbox:Hide()
        self.rankChecks[index].label:Hide()
    end
end

-- Loads a tag into the form; nil starts a new one.
function TagsTab:Select(id)
    local tag = id and addon.TagData:GetTag(id)
    self.selectedId = tag and tag.id
    self.confirmDelete = false
    self.status:SetText("")
    self.nameInput:ClearFocus()
    self.descriptionInput:ClearFocus()
    self.nameInput:SetText(tag and tag.name or "")
    self.descriptionInput:SetText(tag and tag.description or "")
    for _, check in ipairs(self.rightChecks) do
        check.checkbox:SetChecked(tag ~= nil and tag.perms[check.id] == true)
    end
    self:RenderRanks(tag)
    self.deleteButton:SetText(addon.L("BUTTON_DELETE"))
    self.deleteButton:SetShown(tag ~= nil and not tag.protected)
    self:RenderList()
end

-- Rights and ranks this form does not show (e.g. of newer versions) are kept.
function TagsTab:ReadForm()
    local tag = self.selectedId and addon.TagData:GetTag(self.selectedId)
    local perms, ranks = tag and tag.perms or {}, tag and tag.ranks or {}
    for _, check in ipairs(self.rightChecks) do
        perms[check.id] = check.checkbox:IsChecked() or nil
    end
    for _, check in ipairs(self.rankChecks) do
        if check.rank then
            ranks[check.rank] = check.checkbox:IsChecked() or nil
        end
    end
    return {
        id = self.selectedId,
        name = self.nameInput:GetText(),
        description = self.descriptionInput:GetText(),
        perms = perms,
        ranks = ranks,
    }
end

function TagsTab:SetError(reason)
    self.window:SetStatus(self.status, addon.L(ERRORS[reason] or "TAGS_SAVE_FAILED"), "error")
end

function TagsTab:Save()
    local saved, idOrReason = addon.TagData:SaveTag(self:ReadForm())
    if not saved then
        self:SetError(idOrReason)
        return false
    end
    self:Select(idOrReason)
    self.window:SetStatus(self.status, addon.L("TAGS_SAVED"), "success")
    return true
end

-- The first click asks for confirmation.
function TagsTab:Delete()
    if not self.selectedId then
        return false
    end
    if not self.confirmDelete then
        self.confirmDelete = true
        self.deleteButton:SetText(addon.L("TAGS_CONFIRM_DELETE"))
        return false
    end
    local deleted, reason = addon.TagData:DeleteTag(self.selectedId)
    if not deleted then
        self:SetError(reason)
        return false
    end
    self:Select(nil)
    return true
end

function TagsTab:OnShow()
    -- Subscribed on every show: disabling tag management removes the subscription
    addon.events:Register("tags.editor", "TAGS_CHANGED", function()
        if self.window.frame:IsShown() and self.window.activeTab == "tags" then
            if self.selectedId and not addon.TagData:GetTag(self.selectedId) then
                self:Select(nil)
            else
                self:RenderList()
            end
        end
    end)
    self:Select(self.selectedId)
end

function TagsTab:OnRelease()
    addon.events:UnregisterAll("tags.editor")
    self.selectedId = nil
end

function addon.TagManagement.RegisterSettingsTabs()
    addon.UI:RegisterSettingsTab("tags", "tags", "SETTINGS_TAB_TAGS", function(...)
        return TagsTab:new(...)
    end)
end
