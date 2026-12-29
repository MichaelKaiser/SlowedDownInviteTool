-- SlowedDownInviteTool - Character Tags Tab
-- Guild members with their tags; a click opens the dialog to give or take tags.

local addonName, addon = ...

addon.GuildManagement = addon.GuildManagement or {}

local ROW_HEIGHT = 22
local NAME_WIDTH = 150
local RANK_WIDTH = 110

local DIALOG_WIDTH = 440
local DIALOG_COLUMN_WIDTH = 210
local DIALOG_ROW_HEIGHT = 24

-- ============================================================================
-- Dialog
-- ============================================================================

local Dialog = {}
Dialog.__index = Dialog

function Dialog:new()
    local self = setmetatable({ options = {} }, Dialog)

    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetWidth(DIALOG_WIDTH)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(120)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.98)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    self.title = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    self.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -10)

    local close = addon.Styles.CreateFlatButton(
        frame, nil, 24, 24, addon.L("BUTTON_CLOSE"), "danger", "SDIT_FontClose")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)
    close:SetScript("OnClick", function() frame:Hide() end)

    self.status = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.status:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 18)
    self.status:SetWidth(DIALOG_WIDTH - 140)
    self.status:SetJustifyH("LEFT")

    self.applyButton = addon.Styles.CreateFlatButton(frame, nil, 110, 26, addon.L("BUTTON_APPLY"))
    self.applyButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.applyButton:SetScript("OnClick", function() self:Apply() end)

    frame:Hide()
    return self
end

function Dialog:GetOption(index)
    local option = self.options[index]
    if option then
        return option
    end
    local column = (index - 1) % 2
    local x = 12 + column * DIALOG_COLUMN_WIDTH
    local y = -44 - math.floor((index - 1) / 2) * DIALOG_ROW_HEIGHT

    option = { checkbox = addon.Checkbox:new(self.frame, x, y, 16) }
    option.label = self.frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    option.label:SetPoint("LEFT", option.checkbox.frame, "RIGHT", 6, 0)
    option.label:SetWidth(DIALOG_COLUMN_WIDTH - 30)
    option.label:SetJustifyH("LEFT")
    option.label:SetWordWrap(false)
    self.options[index] = option
    return option
end

-- member = { name, rankIndex, classFileName }
function Dialog:Show(member)
    self.member = member
    self.title:SetText(addon.GuildMemberAPI.ColorName(member.name, member.classFileName))
    self.status:SetText("")

    local tags = addon.TagData:GetTags()
    local manual = addon.TagData:GetCharacterTags(member.name)
    local effective = addon.Roles:GetMemberTags(member.name, member.rankIndex)

    for index, tag in ipairs(tags) do
        local option = self:GetOption(index)
        option.id = tag.id
        option.fromRank = effective[tag.id] == "rank"
        option.manual = manual[tag.id] == true
        option.checkbox:SetState(addon.Checkbox.STATE_UNCHECKED)
        if option.fromRank then
            option.checkbox:SetAlreadyInGroup()
            option.label:SetText(tag.name .. " *")
        else
            option.checkbox:SetChecked(option.manual)
            option.label:SetText(tag.name)
        end
        addon.Styles.ApplyTextStyle(option.label, option.fromRank and "secondary" or "normal")
        option.checkbox:Show()
        option.label:Show()
    end
    for index = #tags + 1, #self.options do
        self.options[index].id = nil
        self.options[index].checkbox:Hide()
        self.options[index].label:Hide()
    end

    self.frame:SetHeight(96 + math.ceil(#tags / 2) * DIALOG_ROW_HEIGHT)
    self.frame:Show()
end

function Dialog:Apply()
    local selected = {}
    for _, option in ipairs(self.options) do
        if option.id then
            -- Tags that currently follow the rank keep what was given by hand
            if option.fromRank then
                selected[option.id] = option.manual or nil
            else
                selected[option.id] = option.checkbox:IsChecked() or nil
            end
        end
    end

    local saved, reason = addon.TagData:SetCharacterTags(self.member.name, selected)
    if not saved and reason ~= "unchanged" then
        self.status:SetText(addon.L(reason == "forbidden" and "GUILD_FORBIDDEN" or "TAGS_SAVE_FAILED"))
        addon.Styles.ApplyTextStyle(self.status, "error")
        return false
    end
    self.frame:Hide()
    return true
end

-- ============================================================================
-- Tab
-- ============================================================================

local CharacterTagsTab = {}
CharacterTagsTab.__index = CharacterTagsTab

function CharacterTagsTab:new(window, panel, title)
    local self = setmetatable({ window = window, guildAPI = addon.GuildMemberAPI:new() }, CharacterTagsTab)
    local layout = window.LAYOUT
    local width = window.content:GetWidth() - layout.padding * 2
    local tableWidth = width - layout.scrollbarInset

    local hint = window:CreateStatusText(panel, width)
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    hint:SetText(addon.L("CHARTAGS_HINT"))
    addon.Styles.ApplyTextStyle(hint, "secondary")

    local searchLabel = panel:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    searchLabel:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -10)
    searchLabel:SetText(addon.L("LABEL_SEARCH"))
    addon.Styles.ApplyTextStyle(searchLabel, "normal")

    local searchBackground
    self.search, searchBackground = window:CreateInput(panel, 200)
    searchBackground:SetPoint("LEFT", searchLabel, "RIGHT", 8, 0)
    self.search:SetScript("OnTextChanged", function() self:Render() end)

    local header = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    header:SetSize(tableWidth, layout.rowHeight)
    header:SetPoint("TOPLEFT", searchLabel, "BOTTOMLEFT", 0, -12)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    local color = addon.Styles.Colors.SectionHeader
    header:SetBackdropColor(color.r, color.g, color.b, color.a)
    self:CreateCells(header, addon.L("COLUMN_CHARACTER"), addon.L("BROKER_RANK"), addon.L("COLUMN_TAGS"),
        tableWidth)

    self.list = window:CreateRowList(panel, tableWidth, window.content:GetHeight() - 136, ROW_HEIGHT)
    self.list.scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)

    self.empty = window:CreateStatusText(panel, tableWidth)
    self.empty:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 8, -8)
    self.empty:SetText(addon.L("CHARTAGS_EMPTY"))
    addon.Styles.ApplyTextStyle(self.empty, "secondary")

    self.tableWidth = tableWidth
    return self
end

function CharacterTagsTab:CreateCells(parent, name, rank, tags, width)
    local rankOffset = 8 + NAME_WIDTH + 8
    local tagsOffset = rankOffset + RANK_WIDTH + 8
    return self.window:CreateCell(parent, 8, NAME_WIDTH, name),
        self.window:CreateCell(parent, rankOffset, RANK_WIDTH, rank),
        self.window:CreateCell(parent, tagsOffset, width - tagsOffset, tags)
end

-- "*" marks tags that come from the guild rank
local function FormatTags(tags, effective)
    local names = {}
    for _, tag in ipairs(tags) do
        if effective[tag.id] then
            names[#names + 1] = effective[tag.id] == "rank" and tag.name .. "*" or tag.name
        end
    end
    return table.concat(names, ", ")
end

function CharacterTagsTab:GetMembers()
    local filter = (self.search:GetText() or ""):lower()
    local members = {}
    for _, member in ipairs(self.guildAPI:GetGuildMembers(true)) do
        if filter == "" or member.name:lower():find(filter, 1, true) then
            members[#members + 1] = member
        end
    end
    table.sort(members, function(a, b) return a.name:lower() < b.name:lower() end)
    return members
end

function CharacterTagsTab:Render()
    local members = self:GetMembers()
    local tags = addon.TagData:GetTags()

    for index, member in ipairs(members) do
        local row = self.list:GetRow(index, function(row)
            row.name, row.rank, row.tags = self:CreateCells(row.frame, "", "", "", self.tableWidth)
            row.frame:SetScript("OnClick", function()
                self.dialog = self.dialog or Dialog:new()
                self.dialog:Show(row.member)
            end)
        end)
        row.member = member
        row.name:SetText(addon.GuildMemberAPI.ColorName(member.name, member.classFileName))
        row.rank:SetText(member.rank or "")
        row.tags:SetText(FormatTags(tags, addon.Roles:GetMemberTags(member.name, member.rankIndex)))
    end
    self.list:Update(#members)
    self.empty:SetShown(#members == 0)
end

function CharacterTagsTab:OnShow()
    local function RenderIfVisible()
        if self.window.frame:IsShown() and self.window.activeTab == "chartags" then
            self:Render()
        end
    end
    -- Subscribed on every show: disabling guild management removes the subscriptions
    addon.events:Register("guild.chartags", "TAGS_CHANGED", RenderIfVisible)
    addon.events:Register("guild.chartags", "GUILD_ROSTER_CHANGED", RenderIfVisible)
    self:Render()
    self.guildAPI:_RequestRosterUpdate()
end

function CharacterTagsTab:OnHide()
    if self.dialog then
        self.dialog.frame:Hide()
    end
end

function CharacterTagsTab:OnRelease()
    addon.events:UnregisterAll("guild.chartags")
    self:OnHide()
end

addon.GuildManagement.CharacterTagsTab = CharacterTagsTab
