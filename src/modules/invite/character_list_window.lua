-- SlowedDownInviteTool - Character List Window
-- Movable window with a scrollable, searchable table of all characters and their Discord names.

local addonName, addon = ...

local CharacterListWindow = {}
CharacterListWindow.__index = CharacterListWindow

local WINDOW_WIDTH = 440
local WINDOW_HEIGHT = 420
local HEADER_HEIGHT = 32
local ROW_HEIGHT = 22
local PADDING = 10
local SCROLLBAR_INSET = 24
local CHARACTER_COLUMN_WIDTH = 170
local SEARCH_WIDTH = 150
local SEARCH_HEIGHT = 22
local ICON_BUTTON_SIZE = 24
local CLEAR_BUTTON_SIZE = 16
local STATE_KEY = "SlowedDownInviteTool_CharacterListWindow"

function CharacterListWindow:new()
    local self = setmetatable({}, CharacterListWindow)
    self.rows = {}
    self.filter = ""
    self:CreateFrame()
    return self
end

-- ============================================================================
-- Frame
-- ============================================================================

function CharacterListWindow:CreateFrame()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(110)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetBackdrop(addon.Styles.Backdrops.Window)
    frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame = frame

    self:CreateHeader()
    self:CreateTable()

    frame:SetScript("OnHide", function()
        frame:StopMovingOrSizing()
    end)
    if addon.windowStateManager then
        addon.windowStateManager:RestoreFramePosition(STATE_KEY, frame)
    end

    frame:Hide()
end

function CharacterListWindow:CreateHeader()
    local frame = self.frame
    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetSize(WINDOW_WIDTH - 4, HEADER_HEIGHT)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    header:SetBackdropColor(0.15, 0.15, 0.18, 1)
    header:EnableMouse(true)
    header:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then
            frame:StartMoving()
        end
    end)
    header:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        if addon.windowStateManager then
            addon.windowStateManager:SaveFramePosition(STATE_KEY, frame)
        end
    end)
    self.header = header

    local title = header:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    title:SetPoint("LEFT", header, "LEFT", 8, 0)
    title:SetText(addon.L("CHARACTER_LIST_TITLE"))
    title:SetTextColor(0.95, 0.95, 1, 1)

    local closeButton = addon.Styles.CreateFlatButton(
        header, nil, ICON_BUTTON_SIZE, ICON_BUTTON_SIZE, addon.L("BUTTON_CLOSE"), "danger", "SDIT_FontClose")
    closeButton:SetPoint("TOPRIGHT", header, "TOPRIGHT", -4, -4)
    closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)
    self.closeButton = closeButton

    -- Search: [ input  x ] [lens]; the filter is applied by the lens button (or Enter)
    self.searchButton = addon.Styles.CreateFlatButton(header, nil, ICON_BUTTON_SIZE, ICON_BUTTON_SIZE, "")
    self.searchButton:SetPoint("RIGHT", closeButton, "LEFT", -4, 0)
    local lens = self.searchButton:CreateTexture(nil, "OVERLAY")
    lens:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    lens:SetSize(14, 14)
    lens:SetPoint("CENTER", self.searchButton, "CENTER", 0, 0)
    self.searchButton:SetScript("OnClick", function()
        self:ApplyFilter()
    end)

    local searchFrame = CreateFrame("Frame", nil, header, "BackdropTemplate")
    searchFrame:SetSize(SEARCH_WIDTH, SEARCH_HEIGHT)
    searchFrame:SetPoint("RIGHT", self.searchButton, "LEFT", -4, 0)
    searchFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    searchFrame:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
    searchFrame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.searchFrame = searchFrame

    local input = CreateFrame("EditBox", nil, searchFrame)
    input:SetPoint("TOPLEFT", searchFrame, "TOPLEFT", 6, -2)
    input:SetPoint("BOTTOMRIGHT", searchFrame, "BOTTOMRIGHT", -(CLEAR_BUTTON_SIZE + 6), 2)
    input:SetFontObject("ChatFontNormal")
    input:SetAutoFocus(false)
    input:SetMaxLetters(40)
    input:SetTextColor(0.9, 0.9, 0.95, 1)
    input:SetScript("OnEnterPressed", function()
        self:ApplyFilter()
    end)
    input:SetScript("OnEscapePressed", function(box)
        box:ClearFocus()
    end)
    input:SetScript("OnTextChanged", function()
        self:UpdateClearButton()
    end)
    self.searchInput = input

    -- The small "x" only exists while there is text to clear
    local clearButton = addon.Styles.CreateFlatButton(
        searchFrame, nil, CLEAR_BUTTON_SIZE, CLEAR_BUTTON_SIZE, addon.L("BUTTON_CLOSE"), nil, "SDIT_FontClose")
    clearButton:SetPoint("RIGHT", searchFrame, "RIGHT", -3, 0)
    clearButton:SetScript("OnClick", function()
        self:ClearFilter()
    end)
    clearButton:Hide()
    self.clearButton = clearButton
end

function CharacterListWindow:CreateTable()
    local frame = self.frame
    local tableWidth = WINDOW_WIDTH - PADDING * 2 - SCROLLBAR_INSET
    local headerColor = addon.Styles.Colors.SectionHeader

    local columns = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    columns:SetSize(tableWidth, ROW_HEIGHT)
    columns:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, -(HEADER_HEIGHT + 2 + PADDING))
    columns:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    columns:SetBackdropColor(headerColor.r, headerColor.g, headerColor.b, headerColor.a)
    self:CreateCells(columns, addon.L("COLUMN_CHARACTER"), addon.L("COLUMN_DISCORD"))

    self.scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    self.scroll:SetPoint("TOPLEFT", columns, "BOTTOMLEFT", 0, 0)
    self.scroll:SetSize(tableWidth, WINDOW_HEIGHT - HEADER_HEIGHT - 2 - PADDING * 2 - ROW_HEIGHT - PADDING)

    self.content = CreateFrame("Frame", nil, self.scroll)
    self.content:SetSize(self.scroll:GetWidth(), self.scroll:GetHeight())
    self.scroll:SetScrollChild(self.content)

    self.message = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.message:SetPoint("TOPLEFT", columns, "BOTTOMLEFT", 8, -8)
    self.message:SetWidth(tableWidth - 16)
    self.message:SetJustifyH("LEFT")
    self.message:SetText("")
    addon.Styles.ApplyTextStyle(self.message, "secondary")
end

function CharacterListWindow:CreateCells(parent, characterText, discordText)
    local character = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    character:SetPoint("LEFT", parent, "LEFT", 8, 0)
    character:SetWidth(CHARACTER_COLUMN_WIDTH)
    character:SetJustifyH("LEFT")
    character:SetWordWrap(false)
    character:SetText(characterText)
    addon.Styles.ApplyTextStyle(character, "normal")

    local discord = parent:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    discord:SetPoint("LEFT", parent, "LEFT", 8 + CHARACTER_COLUMN_WIDTH + 8, 0)
    discord:SetWidth(WINDOW_WIDTH - PADDING * 2 - SCROLLBAR_INSET - CHARACTER_COLUMN_WIDTH - 24)
    discord:SetJustifyH("LEFT")
    discord:SetWordWrap(false)
    discord:SetText(discordText)
    addon.Styles.ApplyTextStyle(discord, "normal")

    return character, discord
end

-- ============================================================================
-- Search
-- ============================================================================

function CharacterListWindow:UpdateClearButton()
    if self.searchInput:GetText() ~= "" then
        self.clearButton:Show()
    else
        self.clearButton:Hide()
    end
end

function CharacterListWindow:ApplyFilter()
    self.filter = self.searchInput:GetText() or ""
    self:Render()
end

function CharacterListWindow:ClearFilter()
    self.searchInput:SetText("")
    self.searchInput:ClearFocus()
    self:UpdateClearButton()
    self:ApplyFilter()
end

-- Plain, case-insensitive substring match on the character and the Discord name.
local function Matches(entry, needle)
    return needle == ""
        or entry.char:lower():find(needle, 1, true) ~= nil
        or entry.discordName:lower():find(needle, 1, true) ~= nil
end

-- ============================================================================
-- Rows
-- ============================================================================

function CharacterListWindow:GetRow(index)
    local row = self.rows[index]
    if row then
        return row
    end

    local frame = CreateFrame("Frame", nil, self.content, "BackdropTemplate")
    frame:SetSize(self.content:GetWidth(), ROW_HEIGHT)
    frame:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    if index % 2 == 0 then
        frame:SetBackdropColor(0.15, 0.15, 0.18, 0.6)
    else
        frame:SetBackdropColor(0.08, 0.08, 0.1, 0.4)
    end

    row = { frame = frame }
    row.character, row.discord = self:CreateCells(frame, "", "")
    self.rows[index] = row
    return row
end

-- The database stores no class; it is taken from the guild roster (characters outside the guild
-- or without roster data keep the neutral text color).
function CharacterListWindow:GetClassLookup(forceRefresh)
    local lookup = {}
    local canRead = addon.GuildMemberAPI and type(IsInGuild) == "function" and IsInGuild()
        and type(GetNumGuildMembers) == "function"
    if not canRead then
        return lookup
    end

    self.guildAPI = self.guildAPI or addon.GuildMemberAPI:new()
    for _, member in ipairs(self.guildAPI:GetGuildMembers(forceRefresh)) do
        lookup[member.name:lower()] = member
    end
    return lookup
end

function CharacterListWindow:GetEntries()
    local entries = addon.CharacterData:GetRows()
    table.sort(entries, function(a, b)
        local nameA, nameB = a.char:lower(), b.char:lower()
        if nameA ~= nameB then
            return nameA < nameB
        end
        return a.id < b.id
    end)
    return entries
end

function CharacterListWindow:Render(forceRefresh)
    local needle = self.filter:lower()
    local entries = self:GetEntries()
    local classes = self:GetClassLookup(forceRefresh)

    for _, row in ipairs(self.rows) do
        row.frame:Hide()
    end

    local shown = 0
    for _, entry in ipairs(entries) do
        if Matches(entry, needle) then
            shown = shown + 1
            local row = self:GetRow(shown)
            row.character:SetText(entry.char)
            row.discord:SetText(entry.discordName)

            local member = classes[entry.char:lower()]
            local color = member and addon.Styles.GetClassColor(member.class, member.classFileName)
            if color then
                row.character:SetTextColor(color.r, color.g, color.b, 1.0)
            else
                addon.Styles.ApplyTextStyle(row.character, "normal")
            end
            row.frame:Show()
        end
    end

    if #entries == 0 then
        self.message:SetText(addon.L("CHARACTER_LIST_EMPTY"))
    elseif shown == 0 then
        self.message:SetText(addon.L("CHARACTER_LIST_NO_MATCH"))
    else
        self.message:SetText("")
    end
    self.content:SetHeight(math.max(self.scroll:GetHeight(), shown * ROW_HEIGHT))
    self.shownCount = shown
end

-- ============================================================================
-- Visibility
-- ============================================================================

function CharacterListWindow:Show()
    -- Subscribed on every show: disabling the invite module removes the subscription
    if type(addon.events) == "table" and type(addon.events.Register) == "function" then
        addon.events:Register("invite.characters", "CHARACTER_DB_CHANGED", function()
            if self.frame:IsShown() then
                self:Render()
            end
        end)
    end
    self.frame:Show()
    self:Render(true)
end

function CharacterListWindow:Hide()
    self.frame:Hide()
end

function CharacterListWindow:Toggle()
    if self.frame:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

addon.CharacterListWindow = CharacterListWindow
addon.ui.CharacterListWindow = CharacterListWindow

return CharacterListWindow
