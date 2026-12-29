-- SlowedDownInviteTool - Manage Main/Twinks Tab
-- All guild members: mains with their twinks, unassigned twinks and members without either tag.

local addonName, addon = ...

addon.MainTwinks = addon.MainTwinks or {}

local ROW_HEIGHT = 24
local NAME_X, TWINK_X = 26, 44
local NAME_WIDTH = 170
local RANK_X, RANK_WIDTH = 214, 90
local DROPDOWN_WIDTH = 180
-- Time the server has to report the new ranks before a hint is shown
local RANK_CHECK_DELAY = 6

local Tab = {}
Tab.__index = Tab

local function ByName(a, b)
    return a.name:lower() < b.name:lower()
end

function Tab:new(window, panel, title)
    local self = setmetatable({ window = window, guildAPI = addon.GuildMemberAPI:new(), collapsed = {} }, Tab)
    local layout = window.LAYOUT
    local width = window.content:GetWidth() - layout.padding * 2
    local tableWidth = width - layout.scrollbarInset
    self.tableWidth = tableWidth

    local hint = window:CreateStatusText(panel, width)
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    hint:SetText(addon.L("ALTS_HINT"))
    addon.Styles.ApplyTextStyle(hint, "secondary")

    local header = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    header:SetSize(tableWidth, layout.rowHeight)
    header:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    local color = addon.Styles.Colors.SectionHeader
    header:SetBackdropColor(color.r, color.g, color.b, color.a)
    window:CreateCell(header, NAME_X, NAME_WIDTH, addon.L("COLUMN_CHARACTER"))
    window:CreateCell(header, RANK_X, RANK_WIDTH, addon.L("BROKER_RANK"))

    self.list = window:CreateRowList(panel, tableWidth, window.content:GetHeight() - 140, ROW_HEIGHT)
    self.list.scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)

    self.empty = window:CreateStatusText(panel, tableWidth)
    self.empty:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 8, -8)
    self.empty:SetText(addon.L("CHARTAGS_EMPTY"))
    addon.Styles.ApplyTextStyle(self.empty, "secondary")

    self.status = window:CreateStatusText(panel, width)
    self.status:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", layout.padding, layout.padding)
    return self
end

-- ============================================================================
-- Data
-- ============================================================================

-- Rows in display order and the names of all mains
function Tab:BuildEntries()
    local tags = addon.TagData:GetTags()
    local mains, twinks, untagged = {}, {}, {}
    local mainByName = {}
    for _, member in ipairs(self.guildAPI:GetGuildMembers(true)) do
        local role = addon.TagData:GetAltRole(member.name, member.rankIndex, tags)
        if role == "main" then
            mains[#mains + 1] = member
            mainByName[member.name:lower()] = member
        elseif role == "twink" then
            twinks[#twinks + 1] = member
        else
            untagged[#untagged + 1] = member
        end
    end
    table.sort(mains, ByName)
    table.sort(twinks, ByName)
    table.sort(untagged, ByName)

    local assigned, unassigned = {}, {}
    for _, twink in ipairs(twinks) do
        local mainName = addon.TagData:GetMain(twink.name)
        local main = mainName and mainByName[mainName:lower()]
        if main then
            assigned[main] = assigned[main] or {}
            table.insert(assigned[main], twink)
        else
            unassigned[#unassigned + 1] = twink
        end
    end

    local entries = {}
    for _, main in ipairs(mains) do
        local own = assigned[main] or {}
        local collapsed = self.collapsed[main.name] == true
        entries[#entries + 1] = { kind = "main", member = main, expandable = #own > 0, collapsed = collapsed }
        if not collapsed then
            for _, twink in ipairs(own) do
                entries[#entries + 1] = { kind = "twink", member = twink, main = main }
            end
        end
    end
    local sections = { { "ALTS_UNASSIGNED", "unassigned", unassigned }, { "ALTS_UNTAGGED", "untagged", untagged } }
    for _, section in ipairs(sections) do
        local label, kind, members = unpack(section)
        if #members > 0 then
            entries[#entries + 1] = { kind = "section", text = addon.L(label) }
            for _, member in ipairs(members) do
                entries[#entries + 1] = { kind = kind, member = member }
            end
        end
    end

    local mainNames = {}
    for index, main in ipairs(mains) do
        mainNames[index] = main.name
    end
    return entries, mainNames
end

-- ============================================================================
-- Actions
-- ============================================================================

function Tab:ShowResult(done, reason)
    if done or reason == "unchanged" then
        self.status:SetText("")
    else
        self.window:SetStatus(self.status,
            addon.L(reason == "forbidden" and "GUILD_FORBIDDEN" or "TAGS_SAVE_FAILED"), "error")
    end
end

function Tab:Toggle(name)
    self.collapsed[name] = not self.collapsed[name] or nil
    self:Render()
end

-- The roster name for the guild commands; the own realm is left out, as their names are limited
local function RosterMember(member)
    local fullName = member.guildIndex and GetGuildRosterInfo(member.guildIndex) or member.name
    local realm = GetRealmName and (GetRealmName() or ""):gsub("[%s%-]", "")
    if realm and fullName == member.name .. "-" .. realm then
        fullName = member.name
    end
    return { name = member.name, fullName = fullName, rankIndex = member.rankIndex }
end

function Tab:MakeMain(entry)
    self.dialog = self.dialog or addon.MainTwinks.RankDialog:new(function(changes)
        self:ExpectRanks(changes)
    end)
    if not self.dialog:Show(RosterMember(entry.member), RosterMember(entry.main)) then
        self.window:SetStatus(self.status, addon.L("ALTS_IN_COMBAT"), "warning")
    end
end

-- Watches the roster for the ranks requested by the dialog.
function Tab:ExpectRanks(changes)
    if #changes == 0 then
        self.window:SetStatus(self.status, addon.L("ALTS_CHANGED"), "success")
        return
    end
    self.expected = changes
    self.window:SetStatus(self.status, addon.L("ALTS_RANKS_PENDING"), "secondary")
    self.guildAPI:_RequestRosterUpdate()
    local timer = _G.C_Timer
    if timer and timer.After then
        timer.After(RANK_CHECK_DELAY, function()
            self:CheckRanks(true)
        end)
    end
end

function Tab:CheckRanks(final)
    if not self.expected then
        return
    end
    local ranks = {}
    for _, member in ipairs(self.guildAPI:GetGuildMembers(true)) do
        ranks[member.name] = member.rankIndex
    end
    local missing = {}
    for _, change in ipairs(self.expected) do
        if ranks[change.name] ~= change.target then
            missing[#missing + 1] = addon.GuildMemberAPI.ColorName(change.name) .. " → " .. change.rankName
        end
    end
    if #missing == 0 then
        self.expected = nil
        self.window:SetStatus(self.status, addon.L("ALTS_CHANGED"), "success")
    elseif final then
        self.expected = nil
        self.window:SetStatus(self.status,
            addon.L("ALTS_RANKS_FAILED"):format(table.concat(missing, ", ")), "warning")
    end
end

-- ============================================================================
-- Rows
-- ============================================================================

function Tab:CreateRow(row)
    local frame = row.frame
    row.toggle = addon.Styles.CreateFlatButton(frame, nil, 16, 16, "")
    row.toggle:SetPoint("LEFT", frame, "LEFT", 6, 0)
    row.toggle:SetScript("OnClick", function() self:Toggle(row.entry.member.name) end)

    row.name = self.window:CreateCell(frame, NAME_X, NAME_WIDTH, "")
    row.rank = self.window:CreateCell(frame, RANK_X, RANK_WIDTH, "")

    row.unassign = addon.Styles.CreateFlatButton(frame, nil, 56, 20, addon.L("ALTS_UNASSIGN"))
    row.unassign:SetPoint("RIGHT", frame, "RIGHT", -4, 0)
    row.unassign:SetScript("OnClick", function()
        self:ShowResult(addon.TagData:AssignTwink(row.entry.member.name, nil))
    end)
    row.makeMain = addon.Styles.CreateFlatButton(frame, nil, 120, 20, addon.L("ALTS_MAKE_MAIN"))
    row.makeMain:SetPoint("RIGHT", row.unassign, "LEFT", -4, 0)
    row.makeMain:SetScript("OnClick", function() self:MakeMain(row.entry) end)
end

local function CreateDropdown(tab, row)
    local dropdown = addon.Dropdown:new(row.frame, {})
    dropdown.width = DROPDOWN_WIDTH
    dropdown.height = 20
    dropdown.maxVisibleItems = 8
    dropdown.emptyText = " "
    dropdown:CreateFrame()
    dropdown.frame:ClearAllPoints()
    dropdown.frame:SetPoint("RIGHT", row.frame, "RIGHT", -4, 0)
    dropdown.onSelectionChanged = function(_, option)
        if option then
            -- Rebuilt with an empty selection the next time the twink is unassigned
            row.dropdownKey = nil
            tab:ShowResult(addon.TagData:AssignTwink(row.entry.member.name, option.name))
        end
    end
    return dropdown
end

function Tab:RenderRow(row, entry, mainNames)
    row.entry = entry
    local isSection = entry.kind == "section"
    local x = entry.kind == "twink" and TWINK_X or isSection and 6 or NAME_X

    row.toggle:SetShown(entry.expandable == true)
    row.toggle:SetText(entry.collapsed and "+" or "-")
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", row.frame, "LEFT", x, 0)
    row.name:SetWidth(isSection and self.tableWidth - 12 or NAME_WIDTH - (x - NAME_X))
    row.name:SetText(isSection and entry.text
        or addon.GuildMemberAPI.ColorName(entry.member.name, entry.member.classFileName))
    addon.Styles.ApplyTextStyle(row.name, isSection and "secondary" or "normal")
    row.rank:SetText(not isSection and entry.member.rank or "")
    row.makeMain:SetShown(entry.kind == "twink")
    row.unassign:SetShown(entry.kind == "twink")

    if entry.kind ~= "unassigned" then
        if row.dropdown then
            row.dropdown:Hide()
        end
        return
    end
    row.dropdown = row.dropdown or CreateDropdown(self, row)
    -- Only rebuilt on a change, so that roster updates do not close an open list
    local key = entry.member.name .. "|" .. table.concat(mainNames, "|")
    if row.dropdownKey ~= key then
        row.dropdownKey = key
        local options = {}
        for index, name in ipairs(mainNames) do
            options[index] = { name = name, displayName = addon.GuildMemberAPI.ColorName(name) }
        end
        row.dropdown:Close()
        row.dropdown:SetOptions(options)
    end
    row.dropdown:Show()
end

function Tab:Render()
    local entries, mainNames = self:BuildEntries()
    for index, entry in ipairs(entries) do
        local row = self.list:GetRow(index, function(row) self:CreateRow(row) end)
        self:RenderRow(row, entry, mainNames)
    end
    self.list:Update(#entries)
    self.empty:SetShown(#entries == 0)
end

-- ============================================================================
-- Tab
-- ============================================================================

function Tab:OnShow()
    local function RenderIfVisible()
        if self.window.frame:IsShown() and self.window.activeTab == "alts" then
            self:CheckRanks()
            self:Render()
        end
    end
    -- Subscribed on every show: disabling the module removes the subscriptions
    addon.events:Register("alts.list", "TAGS_CHANGED", RenderIfVisible)
    addon.events:Register("alts.list", "GUILD_ROSTER_CHANGED", RenderIfVisible)
    self.status:SetText("")
    self:Render()
    self.guildAPI:_RequestRosterUpdate()
end

function Tab:OnHide()
    if self.dialog then
        self.dialog:Hide()
    end
end

function Tab:OnRelease()
    addon.events:UnregisterAll("alts.list")
    self.expected = nil
    self:OnHide()
end

function addon.MainTwinks.RegisterSettingsTabs()
    addon.UI:RegisterSettingsTab("alts", "alts", "SETTINGS_TAB_ALTS", function(...)
        return Tab:new(...)
    end)
end
