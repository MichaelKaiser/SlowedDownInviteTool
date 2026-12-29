-- SlowedDownInviteTool - Professions Tab
-- The professions reported by the guild members.

local addonName, addon = ...

addon.GuildManagement = addon.GuildManagement or {}

local ROW_HEIGHT = 22
local NAME_WIDTH = 150
local PROFESSION_WIDTH = 140
local SKILL_WIDTH = 70

local ProfessionsTab = {}
ProfessionsTab.__index = ProfessionsTab

function ProfessionsTab:new(window, panel, title)
    local self = setmetatable({ window = window }, ProfessionsTab)
    local layout = window.LAYOUT
    local width = window.content:GetWidth() - layout.padding * 2
    local tableWidth = width - layout.scrollbarInset

    local hint = window:CreateStatusText(panel, width)
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    hint:SetText(addon.L("PROFESSIONS_HINT"))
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
    self.tableWidth = tableWidth
    self:CreateCells(header, addon.L("COLUMN_CHARACTER"), addon.L("COLUMN_PROFESSION"),
        addon.L("COLUMN_SKILL"), addon.L("COLUMN_REPORTED"))

    self.list = window:CreateRowList(panel, tableWidth, window.content:GetHeight() - 136, ROW_HEIGHT)
    self.list.scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)

    self.empty = window:CreateStatusText(panel, tableWidth)
    self.empty:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 8, -8)
    self.empty:SetText(addon.L("PROFESSIONS_EMPTY"))
    addon.Styles.ApplyTextStyle(self.empty, "secondary")
    return self
end

function ProfessionsTab:CreateCells(parent, name, profession, skill, reported)
    local professionOffset = 8 + NAME_WIDTH + 8
    local skillOffset = professionOffset + PROFESSION_WIDTH + 8
    local reportedOffset = skillOffset + SKILL_WIDTH + 8
    return self.window:CreateCell(parent, 8, NAME_WIDTH, name),
        self.window:CreateCell(parent, professionOffset, PROFESSION_WIDTH, profession),
        self.window:CreateCell(parent, skillOffset, SKILL_WIDTH, skill),
        self.window:CreateCell(parent, reportedOffset, self.tableWidth - reportedOffset, reported)
end

-- Search text matches the character or the profession.
function ProfessionsTab:GetRows()
    local filter = (self.search:GetText() or ""):lower()
    local rows = {}
    for _, row in ipairs(addon.Professions:GetRows()) do
        if filter == "" or row.name:lower():find(filter, 1, true) or row.label:lower():find(filter, 1, true) then
            rows[#rows + 1] = row
        end
    end
    return rows
end

function ProfessionsTab:Render()
    local rows = self:GetRows()
    for index, entry in ipairs(rows) do
        local row = self.list:GetRow(index, function(row)
            row.name, row.profession, row.skill, row.reported = self:CreateCells(row.frame, "", "", "", "")
        end)
        row.name:SetText(addon.GuildMemberAPI.ColorName(entry.name))
        row.profession:SetText(entry.label)
        row.skill:SetText(entry.skill .. "/" .. entry.max)
        row.reported:SetText(date(addon.L("DATE_FORMAT"), entry.updated))
    end
    self.list:Update(#rows)
    self.empty:SetShown(#rows == 0)
end

function ProfessionsTab:OnShow()
    -- Subscribed on every show: disabling guild management removes the subscription
    addon.events:Register("guild.professions", "PROFESSIONS_CHANGED", function()
        if self.window.frame:IsShown() and self.window.activeTab == "professions" then
            self:Render()
        end
    end)
    self:Render()
end

function ProfessionsTab:OnRelease()
    addon.events:UnregisterAll("guild.professions")
end

addon.GuildManagement.ProfessionsTab = ProfessionsTab
