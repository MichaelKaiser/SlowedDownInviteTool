-- Guild roster data source and interactive tooltip for LibDataBroker displays.
local addonName, addon = ...

local Broker = { sortKey = "name", ascending = true, rows = {} }
local columns = {
    { key = "name", label = "BROKER_NAME" },
    { key = "level", label = "BROKER_LEVEL" },
    { key = "rank", label = "BROKER_RANK" },
    { key = "zone", label = "COLUMN_ZONE" },
    { key = "note", label = "BROKER_NOTE" },
    { key = "discord", label = "COLUMN_DISCORD" },
    { key = "main", label = "COLUMN_MAIN", isCharacterName = true },
}
local padding, gap = 10, 12
local buttonSize, buttonGap = 24, 4

local function RequestRoster()
    if not IsInGuild() then return end
    if C_GuildInfo and C_GuildInfo.GuildRoster then
        C_GuildInfo.GuildRoster()
    elseif GuildRoster then
        GuildRoster()
    end
end

local function GetDiscordNames()
    local names = {}
    -- GetRows is sorted, so conflicting assignments resolve consistently. Prefer confirmed ones.
    for _, row in ipairs(addon.CharacterData:GetRows()) do
        local key = row.char:lower()
        if not names[key] or row.status == addon.CharacterData.STATUS_CONFIRMED
            and names[key].status ~= addon.CharacterData.STATUS_CONFIRMED then
            names[key] = { name = row.discordName, status = row.status }
        end
    end
    return names
end

-- Fills in the main and, when needed, the Discord name of every assigned twink.
-- ranks: rank index of every guild member by lower case name, offline mains included
local function SetMains(rows, ranks, names)
    local tags = addon.TagData:GetTags()
    for _, row in ipairs(rows) do
        local main = addon.TagData:GetMain(row.name)
        local mainRank = main and ranks[main:lower()]
        if mainRank and addon.TagData:GetAltRole(row.name, row.rankIndex, tags) == "twink"
            and addon.TagData:GetAltRole(main, mainRank, tags) == "main" then
            row.main = main
            if row.discord == "" then
                local assignment = names[main:lower()]
                if not assignment then
                    for _, twink in ipairs(addon.TagData:GetTwinks(main)) do
                        local rank = ranks[twink:lower()]
                        if rank and addon.TagData:GetAltRole(twink, rank, tags) == "twink" then
                            assignment = names[twink:lower()]
                            if assignment then break end
                        end
                    end
                end
                row.discord = assignment and assignment.name or ""
            end
        end
    end
end

function Broker:Collect()
    local rows, ranks = {}, {}
    if not IsInGuild() then return rows, 0, 0 end
    local total, online = GetNumGuildMembers()
    local names = GetDiscordNames()
    for i = 1, total or 0 do
        local name, rank, rankIndex, level, _, zone, note, _, isOnline, status, class = GetGuildRosterInfo(i)
        if name then
            name = addon.CharacterData.NormalizeCharacterName(name) or name
            ranks[name:lower()] = rankIndex
        end
        if name and isOnline then
            local assignment = names[name:lower()]
            rows[#rows + 1] = {
                name = name, rank = rank or "", rankIndex = rankIndex, level = level or 0,
                zone = zone or "", note = note or "", class = class, afk = status == 1,
                discord = assignment and assignment.name or "", main = "",
            }
        end
    end
    SetMains(rows, ranks, names)
    return rows, total or 0, online or #rows
end

function Broker:Sort()
    local key, ascending = self.sortKey == "rank" and "rankIndex" or self.sortKey, self.ascending
    table.sort(self.rows, function(a, b)
        local av, bv = a[key], b[key]
        if av == nil and bv ~= nil then return false end
        if bv == nil and av ~= nil then return true end
        if type(av) == "string" then av, bv = av:lower(), bv:lower() end
        if av == bv then return a.name:lower() < b.name:lower() end
        if ascending then return av < bv end
        return av > bv
    end)
end

function Broker:SortBy(key)
    if self.sortKey == key then
        self.ascending = not self.ascending
    else
        self.sortKey, self.ascending = key, true
    end
    self:Sort()
    self:RefreshTooltip()
end

function Broker:Update()
    self.rows, self.total, self.online = self:Collect()
    self:Sort()
    local guild = IsInGuild() and GetGuildInfo("player")
    self.object.text = string.format("%s %d/%d", guild or addon.L.BROKER_NO_GUILD, self.online, self.total)
    self:RefreshTooltip()
end

local function ConfigureText(text, path, size)
    if text:SetFont(path, size, "") == false then
        text:SetFont(addon.FontManager.DEFAULT_PATH, size, "")
    end
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
end

local function NewText(parent)
    return parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
end

local function OpenMainWindow(settings)
    if settings then
        addon.UI:Open("core.settings")
    else
        addon.UI:Open("invite.window", "Show")
    end
end

local function RowClick(_, button, name)
    if button == "LeftButton" then
        if ChatFrameUtil and ChatFrameUtil.SendTell then
            ChatFrameUtil.SendTell(name)
        elseif ChatFrame_SendTell then
            ChatFrame_SendTell(name)
        else
            addon.log.error("%s", addon.L.BROKER_WHISPER_UNAVAILABLE)
        end
    elseif button == "RightButton" then
        if C_PartyInfo and C_PartyInfo.InviteUnit then
            C_PartyInfo.InviteUnit(name)
        elseif InviteUnit then
            InviteUnit(name)
        elseif InviteToRaid then
            InviteToRaid(name)
        else
            addon.log.error("%s", addon.L.BROKER_INVITE_UNAVAILABLE)
        end
    end
end

function Broker:CreateTooltip()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetFrameStrata("TOOLTIP")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    frame.motd = NewText(frame)
    frame.motd:SetWordWrap(true)
    frame.motd:SetNonSpaceWrap(false)
    frame.hint = NewText(frame)
    frame.measure = NewText(frame)
    frame.measure:Hide()
    frame.headers, frame.rowWidgets = {}, {}

    frame.scroll = CreateFrame("ScrollFrame", nil, frame)
    frame.scroll:EnableMouseWheel(true)
    frame.scroll:SetScript("OnMouseWheel", function(scroll, delta)
        local maxScroll = math.max(0, scroll.content:GetHeight() - scroll:GetHeight())
        scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, scroll:GetVerticalScroll() - delta * 40)))
    end)
    frame.scroll.content = CreateFrame("Frame", nil, frame.scroll)
    frame.scroll:SetScrollChild(frame.scroll.content)

    frame.plus = addon.Styles.CreateFlatButton(frame, nil, buttonSize, buttonSize, "+")
    frame.plus:SetScript("OnClick", function() OpenMainWindow(false) end)
    frame.settings = addon.Styles.CreateFlatButton(frame, nil, buttonSize, buttonSize, "")
    local icon = frame.settings:CreateTexture(nil, "OVERLAY")
    icon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    frame.settings:SetScript("OnClick", function() OpenMainWindow(true) end)

    for i, column in ipairs(columns) do
        local button = CreateFrame("Button", nil, frame)
        button.text = NewText(button)
        button.text:SetPoint("TOPLEFT")
        button:SetScript("OnClick", function() Broker:SortBy(column.key) end)
        frame.headers[i] = button
    end
    frame:SetScript("OnUpdate", function(self, elapsed)
        if self:IsMouseOver() or Broker.owner and Broker.owner:IsMouseOver() then
            self.leaveTime = 0
        else
            self.leaveTime = (self.leaveTime or 0) + elapsed
            if self.leaveTime > 0.3 then self:Hide() end
        end
    end)
    self.frame = frame
    return frame
end

-- Other characters than the one of the row get their own class color
local function CellText(row, column)
    local value = row[column.key]
    if column.isCharacterName and value ~= "" then
        return addon.GuildMemberAPI.ColorName(value)
    end
    return tostring(value)
end

local function GetRowWidget(frame, index)
    local row = frame.rowWidgets[index]
    if row then return row end
    row = CreateFrame("Button", nil, frame.scroll.content)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    row:GetHighlightTexture():SetAllPoints(row)
    row:GetHighlightTexture():SetVertexColor(1, .82, 0, .2)
    row.afkIcon = row:CreateTexture(nil, "OVERLAY")
    row.afkIcon:SetTexture("Interface\\FriendsFrame\\StatusIcon-Away")
    row.afkIcon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
    row.cells = {}
    for i = 1, #columns do row.cells[i] = NewText(row) end
    row:SetScript("OnClick", function(self, button) RowClick(self, button, self.characterName) end)
    frame.rowWidgets[index] = row
    return row
end

function Broker:RefreshTooltip()
    local frame = self.frame
    if not frame or not frame:IsShown() then return end
    local settings = addon.SettingsManager
    local fontName = settings:GetSetting("broker", "fontName", addon.FontManager.DEFAULT_NAME)
    local path = addon.FontManager:ResolvePath(fontName) or addon.FontManager.DEFAULT_PATH
    local size = math.max(8, math.min(24, tonumber(settings:GetSetting("broker", "fontSize", 12)) or 12))
    local color = settings:GetSetting("broker", "backgroundColor", { r = .1, g = .1, b = .1, a = .95 })
    local background = settings:GetSetting("broker", "background", "Blizzard Tooltip")
    local media = addon.FontManager:GetMedia()
    local texture = background ~= "Blizzard Tooltip" and media and media:Fetch("background", background, true)
    frame:SetBackdrop({
        bgFile = texture or "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(color.r, color.g, color.b, color.a)

    local widths, tableWidth = {}, 0
    ConfigureText(frame.measure, path, size)
    for i, column in ipairs(columns) do
        frame.measure:SetText(addon.L[column.label])
        widths[i] = frame.measure:GetStringWidth() + 4
        for _, row in ipairs(self.rows) do
            frame.measure:SetText(CellText(row, column))
            widths[i] = math.max(widths[i], frame.measure:GetStringWidth() + 4)
        end
        tableWidth = tableWidth + widths[i]
    end
    local iconWidth = size
    tableWidth = tableWidth + gap * (#columns - 1) + iconWidth + gap
    local available = math.max(200, UIParent:GetWidth() - 2 * padding - 20)
    if tableWidth > available then
        local fixedWidth = iconWidth + gap * #columns
        local factor = (available - fixedWidth) / (tableWidth - fixedWidth)
        for i = 1, #widths do widths[i] = widths[i] * factor end
        tableWidth = available
    end

    local motd = ""
    if IsInGuild() then
        if C_GuildInfo and C_GuildInfo.GetMOTD then motd = C_GuildInfo.GetMOTD()
        elseif GetGuildRosterMOTD then motd = GetGuildRosterMOTD() end
    end
    motd = string.format(addon.L.BROKER_MOTD, motd or "")
    ConfigureText(frame.motd, path, size)
    ConfigureText(frame.hint, path, size - 2)
    frame.motd:SetWidth(tableWidth)
    frame.motd:SetText(motd)
    frame.motd:ClearAllPoints()
    frame.motd:SetPoint("TOPLEFT", frame, "TOPLEFT", padding, -padding)
    local motdHeight = math.max(size + 2, frame.motd:GetStringHeight())
    local headerY = padding + motdHeight + 8
    local headerHeight = size + 6
    local x = iconWidth + gap
    for i, column in ipairs(columns) do
        local header = frame.headers[i]
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", frame, "TOPLEFT", padding + x, -headerY)
        ConfigureText(header.text, path, size)
        header.text:SetWidth(widths[i])
        header.text:SetText(addon.L[column.label])
        header.text:SetTextColor(1, .82, 0)
        headerHeight = math.max(headerHeight, header.text:GetStringHeight() + 4)
        x = x + widths[i] + gap
    end
    for i, header in ipairs(frame.headers) do header:SetSize(widths[i], headerHeight) end

    local contentHeight = 0
    for index, data in ipairs(self.rows) do
        local row = GetRowWidget(frame, index)
        local classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[data.class] or { r = 1, g = 1, b = 1 }
        local rowHeight = size + 4
        row.afkIcon:SetSize(iconWidth, iconWidth)
        if data.afk then row.afkIcon:Show() else row.afkIcon:Hide() end
        x = iconWidth + gap
        for i, column in ipairs(columns) do
            local cell = row.cells[i]
            ConfigureText(cell, path, size)
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", row, "TOPLEFT", x, 0)
            cell:SetWidth(widths[i])
            cell:SetText(CellText(data, column))
            cell:SetTextColor(classColor.r, classColor.g, classColor.b)
            rowHeight = math.max(rowHeight, cell:GetStringHeight() + 4)
            x = x + widths[i] + gap
        end
        row.characterName = data.name
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", frame.scroll.content, "TOPLEFT", 0, -contentHeight)
        row:SetSize(tableWidth, rowHeight)
        row:Show()
        contentHeight = contentHeight + rowHeight
    end
    for i = #self.rows + 1, #frame.rowWidgets do frame.rowWidgets[i]:Hide() end
    local canInvite = addon.UI:IsAvailable("invite.window")
    local canConfigure = addon.UI:IsAvailable("core.settings")
    local buttonsWidth = (canInvite and buttonSize or 0) + (canConfigure and buttonSize or 0)
        + (canInvite and canConfigure and buttonGap or 0)
    frame.hint:SetWidth(math.max(1, tableWidth - buttonsWidth - gap))
    frame.hint:SetText(addon.L.BROKER_HINT)
    local hintHeight = frame.hint:GetStringHeight()
    local footerHeight = math.max(buttonSize, hintHeight)
    local scrollHeight = math.min(math.max(1, contentHeight),
        math.max(40, UIParent:GetHeight() * .75 - headerY - headerHeight - footerHeight - padding - 10))
    frame.scroll:ClearAllPoints()
    frame.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", padding, -headerY - headerHeight - 2)
    frame.scroll:SetSize(tableWidth, scrollHeight)
    frame.scroll.content:SetSize(tableWidth, math.max(1, contentHeight))
    frame.scroll:SetVerticalScroll(math.min(frame.scroll:GetVerticalScroll(), math.max(0, contentHeight - scrollHeight)))
    local height = headerY + headerHeight + 2 + scrollHeight + 8 + footerHeight + padding
    frame:SetSize(tableWidth + 2 * padding, height)
    frame.hint:ClearAllPoints()
    frame.hint:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", padding, padding + (footerHeight - hintHeight) / 2)
    frame.plus:ClearAllPoints()
    frame.plus:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT",
        -padding, padding + (footerHeight - buttonSize) / 2)
    frame.settings:ClearAllPoints()
    if canInvite then
        frame.settings:SetPoint("RIGHT", frame.plus, "LEFT", -buttonGap, 0)
        frame.plus:Show()
    else
        frame.settings:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT",
            -padding, padding + (footerHeight - buttonSize) / 2)
        frame.plus:Hide()
    end
    if canConfigure then frame.settings:Show() else frame.settings:Hide() end
end

function Broker:Show(owner)
    self.owner = owner
    local frame = self.frame or self:CreateTooltip()
    frame:ClearAllPoints()
    local _, y = owner:GetCenter()
    if y and y < UIParent:GetHeight() / 2 then
        frame:SetPoint("BOTTOM", owner, "TOP", 0, 0)
    else
        frame:SetPoint("TOP", owner, "BOTTOM", 0, 0)
    end
    frame.leaveTime = 0
    frame:Show()
    self:RefreshTooltip()
    RequestRoster()
end

-- Creates the data object once; calling it again after Disable() resumes the updates.
function Broker:Init()
    if self.enabled and self.object then return true end
    if not self.object then
        local ldb = LibStub and LibStub:GetLibrary("LibDataBroker-1.1", true)
        if not ldb then
            addon.log.error("LibDataBroker-1.1 unavailable; guild broker disabled")
            return false
        end
        self.object = ldb:NewDataObject(addonName .. "_Guild", {
            type = "data source",
            icon = addon.ASSET_PATH .. "minimap_icon.tga",
            OnEnter = function(owner)
                if Broker.enabled then Broker:Show(owner) end
            end,
        })
    end
    local events = self.eventFrame or CreateFrame("Frame")
    for _, event in ipairs({ "GUILD_ROSTER_UPDATE", "GUILD_MOTD", "PLAYER_GUILD_UPDATE" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_GUILD_UPDATE" and unit == "player" then RequestRoster() end
        Broker:Update()
    end)
    self.eventFrame = events
    self.enabled = true
    for _, eventName in ipairs({ "CHARACTER_DB_CHANGED", "TAGS_CHANGED" }) do
        addon.events:Register("broker", eventName, function() Broker:Update() end)
    end
    addon.events:Register("broker", "CONFIG_CHANGED", function(_, section)
        if section == "broker" then Broker:RefreshTooltip() end
    end)
    self:Update()
    RequestRoster()
    return true
end

-- LibDataBroker objects cannot be removed, so the display only shows that the broker is off.
function Broker:Disable()
    self.enabled = false
    if self.eventFrame then self.eventFrame:UnregisterAllEvents() end
    if self.frame then self.frame:Hide() end
    if self.object then self.object.text = addon.L.BROKER_DISABLED end
end

addon.GuildBroker = Broker
addon.ui.GuildBroker = Broker
