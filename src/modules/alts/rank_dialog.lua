-- SlowedDownInviteTool - Rank Dialog
-- Asks for the ranks of a new main and its former main. Addons may not change ranks themselves,
-- so "Apply" is a secure button that runs the game's /gpromote and /gdemote commands.

local addonName, addon = ...

addon.MainTwinks = addon.MainTwinks or {}

local DIALOG_WIDTH = 460
local LABEL_WIDTH = 230
local DROPDOWN_WIDTH = 190

local Dialog = {}
Dialog.__index = Dialog

local function InCombat()
    return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end

local function OwnRankIndex()
    local _, _, rankIndex = GetGuildInfo("player")
    return rankIndex
end

-- Whether the own guild rights allow moving a member from one rank to another.
function Dialog.CanSetRank(current, target)
    local own = OwnRankIndex()
    if not own or current <= own or target <= own or current == target then
        return false
    end
    if target < current then
        return not CanGuildPromote or CanGuildPromote() and true or false
    end
    return not CanGuildDemote or CanGuildDemote() and true or false
end

-- One command line per rank step
function Dialog.BuildMacro(changes)
    local lines = {}
    for _, change in ipairs(changes) do
        local steps = change.current - change.target
        local command = steps > 0 and (SLASH_GUILD_PROMOTE1 or "/gpromote") or (SLASH_GUILD_DEMOTE1 or "/gdemote")
        for _ = 1, math.abs(steps) do
            lines[#lines + 1] = command .. " " .. change.fullName
        end
    end
    return table.concat(lines, "\n")
end

function Dialog:new(onApplied)
    local self = setmetatable({ rows = {}, onApplied = onApplied }, Dialog)

    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(DIALOG_WIDTH, 190)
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
    close:SetScript("OnClick", function() self:Hide() end)

    for index = 1, 2 do
        local y = -44 - (index - 1) * 34
        local label = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
        label:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, y - 5)
        label:SetWidth(LABEL_WIDTH)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        addon.Styles.ApplyTextStyle(label, "normal")

        local dropdown = addon.Dropdown:new(frame, {})
        dropdown.width = DROPDOWN_WIDTH
        dropdown.maxVisibleItems = 8
        dropdown.emptyText = addon.L("ALTS_RANK_KEEP")
        dropdown:CreateFrame()
        dropdown.frame:ClearAllPoints()
        dropdown.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", 20 + LABEL_WIDTH, y)
        dropdown.onSelectionChanged = function() self:UpdateMacro() end
        self.rows[index] = { label = label, dropdown = dropdown }
    end

    self.status = frame:CreateFontString(nil, "ARTWORK", "SDIT_FontNormal")
    self.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -118)
    self.status:SetWidth(DIALOG_WIDTH - 24)
    self.status:SetJustifyH("LEFT")

    self.applyButton = addon.Styles.CreateFlatButton(frame, nil, 130, 26, addon.L("BUTTON_APPLY"),
        nil, nil, "SecureActionButtonTemplate")
    self.applyButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.applyButton:RegisterForClicks("AnyUp")
    self.applyButton:SetAttribute("useOnKeyDown", false)
    self.applyButton:SetAttribute("type", "macro")
    self.applyButton:SetScript("PostClick", function() self:Apply() end)

    -- A frame with a secure button cannot be hidden in combat, so it closes when combat starts
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:SetScript("OnEvent", function() frame:Hide() end)
    frame:Hide()
    return self
end

function Dialog:Hide()
    if not InCombat() then
        self.frame:Hide()
    end
end

local function RankOptions(member, ranks)
    local options = {}
    for _, rank in ipairs(ranks) do
        if rank.index == member.rankIndex or Dialog.CanSetRank(member.rankIndex, rank.index) then
            options[#options + 1] = { name = rank.name, index = rank.index }
        end
    end
    return options
end

-- member = { name, fullName, rankIndex }; the two members swap their ranks by default.
function Dialog:Show(newMain, formerMain)
    if InCombat() then
        return false
    end
    self.members = { newMain, formerMain }
    self.title:SetText(addon.L("ALTS_DIALOG_TITLE"):format(addon.GuildMemberAPI.ColorName(newMain.name)))
    local ranks = addon.Roles:GetGuildRanks()
    local labels = { "ALTS_NEW_MAIN", "ALTS_NEW_TWINK" }
    local editable = false

    for index, row in ipairs(self.rows) do
        local member, other = self.members[index], self.members[3 - index]
        row.label:SetText(addon.L(labels[index]):format(addon.GuildMemberAPI.ColorName(member.name)))
        row.dropdown:Close()
        row.dropdown:SetOptions(RankOptions(member, ranks))
        local wanted = Dialog.CanSetRank(member.rankIndex, other.rankIndex) and other.rankIndex
            or member.rankIndex
        for position, option in ipairs(row.dropdown.options) do
            if option.index == wanted then
                row.dropdown:SetSelected(position, option.name)
            end
        end
        editable = editable or #row.dropdown.options > 1
    end

    self.status:SetText(addon.L(editable and "ALTS_RANK_HINT" or "ALTS_RANK_FORBIDDEN"))
    addon.Styles.ApplyTextStyle(self.status, editable and "secondary" or "warning")
    self:UpdateMacro()
    self.frame:Show()
    return true
end

function Dialog:GetChanges()
    local changes = {}
    for index, row in ipairs(self.rows) do
        local member = self.members and self.members[index]
        local _, option = row.dropdown:GetSelected()
        if member and option and option.index ~= member.rankIndex then
            changes[#changes + 1] = {
                name = member.name, fullName = member.fullName,
                current = member.rankIndex, target = option.index, rankName = option.name,
            }
        end
    end
    return changes
end

function Dialog:UpdateMacro()
    if not InCombat() then
        self.applyButton:SetAttribute("macrotext", Dialog.BuildMacro(self:GetChanges()))
    end
end

-- Runs after the secure commands of the click
function Dialog:Apply()
    local changes = self:GetChanges()
    local done, reason = addon.TagData:MakeMain(self.members[1].name)
    if not done then
        self.status:SetText(addon.L(reason == "forbidden" and "GUILD_FORBIDDEN" or "TAGS_SAVE_FAILED"))
        addon.Styles.ApplyTextStyle(self.status, "error")
        return false
    end
    self:Hide()
    self.onApplied(changes)
    return true
end

addon.MainTwinks.RankDialog = Dialog
