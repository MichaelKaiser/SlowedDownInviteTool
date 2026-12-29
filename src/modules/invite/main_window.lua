-- SlowedDownInviteTool - Invite List
-- Content of the InviteList tab: the participant table and its actions. The window around it
-- belongs to the core (ui/settings_window.lua).

local addonName, addon = ...

-- ============================================================================
-- Invite List Class
-- ============================================================================

local MainWindow = {}
MainWindow.__index = MainWindow

-- Seconds between two checks of who is grouped and where the listed characters are
local STATUS_POLL_INTERVAL = 1.0
local RAID_CONVERSION_TIMEOUT = 5
local RAID_CONFIRM_DIALOG = "SDIT_CONFIRM_RAID_CONVERSION"

function MainWindow:new(name)
    local self = setmetatable({}, MainWindow)
    self.name = name or "SlowedDownInviteTool_MainWindow"
    self.frame = nil
    self.contentFrame = nil
    self.guildMeetingButton = nil

    -- Default dimensions (the tab sets the size of the window's content area)
    self.width = 676
    self.height = 524
    self.footerHeight = 40
    self.footerButtonWidth = 100
    self.footerButtonHeight = 24

    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function MainWindow:CreateFrame(parent)
    parent = parent or UIParent
    self.frame = CreateFrame("Frame", self.name, parent)
    self.frame:SetSize(self.width, self.height)
    self.frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)

    addon.log.debug("Invite list frame created: %s", self.name)

    return self.frame
end

-- ============================================================================
-- Footer (Import, Guild Meeting, Invite)
-- ============================================================================

function MainWindow:CreateFooter()
    local Styles = addon.Styles
    local padding = 8

    self.footerFrame = CreateFrame("Frame", self.name .. "_Footer", self.frame, "BackdropTemplate")
    self.footerFrame:SetSize(self.width, self.footerHeight)
    self.footerFrame:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", 0, 0)
    self.footerFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    self.footerFrame:SetBackdropColor(0.15, 0.15, 0.18, 1.0)

    self.importButton = Styles.CreateFlatButton(self.footerFrame, self.name .. "_ImportButton",
        self.footerButtonWidth, self.footerButtonHeight, addon.L("BUTTON_IMPORT"))
    self.importButton:SetPoint("LEFT", self.footerFrame, "LEFT", padding, 0)
    self.importButton:SetScript("OnClick", function()
        self:OnImportClick()
    end)

    self.inviteButton = Styles.CreateFlatButton(self.footerFrame, self.name .. "_InviteButton",
        self.footerButtonWidth, self.footerButtonHeight, addon.L("BUTTON_INVITE"))
    self.inviteButton:SetPoint("RIGHT", self.footerFrame, "RIGHT", -padding, 0)
    self.inviteButton:SetScript("OnClick", function()
        self:OnInviteClick()
    end)

    self.guildMeetingButton = Styles.CreateFlatButton(self.footerFrame, self.name .. "_GuildMeetingButton",
        140, self.footerButtonHeight, addon.L("BUTTON_GUILD_MEETING"))
    self.guildMeetingButton:SetPoint("CENTER", self.footerFrame, "CENTER", 0, 0)
    self.guildMeetingButton:SetScript("OnClick", function()
        self:OnGuildMeetingClick()
    end)

    if not addon.Roles:Can("guild.meeting") then
        self.guildMeetingButton:Hide()
    end

    addon.log.debug("Footer created for invite list: %s", self.name)

    return self.footerFrame
end

-- Components are created on first use so that opening the window stays cheap.
function MainWindow:GetTableContainer()
    if not self.tableContainer then
        local container = addon.TableContainer:new(self.contentFrame)
        container.width = self.contentFrame:GetWidth()
        container.height = self.contentFrame:GetHeight()
        container.memberSelection = self:GetMemberSelection()
        container.onSelectionChanged = function()
            self:UpdateInviteButton()
        end
        container:CreateFrame()
        container:InitializeDefaultCategories()
        container:RefreshLayout()
        self.tableContainer = container
        self:RegisterTableEventListeners()
        container:RefreshMemberStatuses()
    end
    return self.tableContainer
end

function MainWindow:RegisterTableEventListeners()
    if self.tableEventsRegistered or not addon.events or not addon.events.Register then
        return
    end

    addon.events:Register("invite.table", "GROUP_CHANGED", function()
        if self.tableContainer then
            self.tableContainer:RefreshMemberStatuses()
        end
        self:FinishRaidConversion()
    end)

    local function refreshGuildStatuses()
        if self.memberSelection then
            self.memberSelection.guildAPI:UpdateOnlineStatus(true)
            self.memberSelection:RefreshAutoSelections()
        end
        if self.tableContainer then
            self.tableContainer:RefreshMemberStatuses()
        end
    end

    addon.events:Register("invite.table", "GUILD_ROSTER_CHANGED", refreshGuildStatuses)
    addon.events:Register("invite.table", "PLAYER_ZONE_CHANGED", refreshGuildStatuses)
    addon.events:Register("invite.table", "CHARACTER_DB_CHANGED", function()
        if self.memberSelection then
            self.memberSelection:RefreshAutoSelections()
        end
    end)

    -- Not every client fires the roster events reliably, so the visible window also polls
    local elapsed = 0
    self.frame:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + (delta or 0)
        if elapsed < STATUS_POLL_INTERVAL then
            return
        end
        elapsed = 0
        if self.tableContainer then
            local ok, err = pcall(self.tableContainer.RefreshMemberStatuses, self.tableContainer)
            if not ok then
                addon.log.error("Member status refresh failed: %s", tostring(err))
            end
        end
        self:FinishRaidConversion()
    end)
    self.tableEventsRegistered = true
end

function MainWindow:GetMemberSelection()
    if not self.memberSelection then
        local selection = addon.MemberSelectionManager:new()
        selection.onSelectionChanged = function()
            if not self.restoringSelections then
                self:SaveSelections()
            end
        end
        self.memberSelection = selection
    end
    return self.memberSelection
end

-- Stores the chosen characters next to the imported members so they survive a reload.
function MainWindow:SaveSelections()
    if self.memberSelection then
        addon.Storage:EventData().selectedMembers = self.memberSelection:SaveSelections()
    end
end

-- Rebuilds the table from the last import, including the characters picked in the dropdowns.
function MainWindow:RestoreImportedData()
    local saved = addon.data and addon.data.GetEventData and addon.data:GetEventData()
    if not saved or #saved.members == 0 then
        return false
    end
    
    local manager = self:GetImportManager()
    local savedSelections = addon.Storage:EventData().selectedMembers
    
    -- Suggestions must not replace (or be saved over) the characters the user picked before
    self.restoringSelections = true
    self.memberSelection.suspendAutoSelect = true
    local restored = manager:RestoreSavedData()
    if not restored then
        self.restoringSelections = false
        self.memberSelection.suspendAutoSelect = false
        return false
    end
    
    local tableContainer = self:GetTableContainer()
    tableContainer:RefreshLayout()
    
    if savedSelections and #savedSelections > 0 then
        self.memberSelection:RestoreSelections(savedSelections, saved.members)
        tableContainer:ShowRestoredSelections()
    end
    
    self.memberSelection.suspendAutoSelect = false
    self.memberSelection:RefreshAutoSelections()
    self.restoringSelections = false
    self:SaveSelections()
    
    tableContainer:RefreshMemberStatuses()
    self:UpdateInviteButton()
    
    return true
end

-- Row heights depend on the font size; a changed font needs a new layout pass.
function MainWindow:OnFontChanged()
    if self.tableContainer then
        self.tableContainer:RefreshLayout()
    end
end

-- The invite button is yellow while at least one member is selected, grey otherwise.
function MainWindow:UpdateInviteButton()
    if not self.inviteButton then
        return
    end
    
    local hasSelection = self.tableContainer ~= nil and self.tableContainer:HasCheckedMembers()
    self.inviteButton:SetHighlighted(hasSelection)
end

function MainWindow:GetImportManager()
    if not self.importManager then
        local manager = addon.ImportManager:new()
        manager.memberSelection = self:GetMemberSelection()
        manager:SetTableContainer(self:GetTableContainer())
        
        local dialog = addon.ImportDialog:new(self.frame)
        dialog.frame:SetFrameLevel(self.frame:GetFrameLevel() + 50)
        manager:SetImportDialog(dialog)
        manager.onImportComplete = function()
            self:GetTableContainer():RefreshLayout()
            self.tableContainer:RefreshMemberStatuses()
            self:UpdateInviteButton()
        end
        
        self.importManager = manager
    end
    return self.importManager
end

function MainWindow:GetInviteSystem()
    if not self.inviteSystem then
        self.inviteSystem = addon.InviteSystem:new(nil, self:GetMemberSelection())
    end
    return self.inviteSystem
end

function MainWindow:OnImportClick()
    self:GetImportManager():OpenImportDialog()
end

function MainWindow:OnInviteClick()
    local L = addon.L
    local tableContainer = self.tableContainer

    if self.pendingRaidPrompt or self.pendingRaidConversion then
        return false
    end

    if not tableContainer or tableContainer:GetMemberCount() == 0 then
        print("|cFFFFFF00" .. L.INFO_IMPORT_HINT .. "|r")
        return false
    end

    local inviteSystem = self:GetInviteSystem()
    local queued, queuedCount = inviteSystem:QueueCheckedMembers(tableContainer)
    if not queued then
        print("|cFFFFFF00" .. L.INVITE_NO_CHARACTER .. "|r")
        return false
    end
    
    local groupAPI = inviteSystem.partyGroupAPI
    groupAPI:RefreshGroupStatus()
    if tableContainer:GetMemberCount() > 5 and not groupAPI:IsInRaid() then
        if groupAPI:GetGroupSize() <= 1 then
            print("|cFFFFFF00" .. L.INVITE_RAID_SOLO .. "|r")
        else
            if not StaticPopupDialogs or not StaticPopup_Show then
                addon.log.error("Raid conversion confirmation dialog is unavailable")
                print("|cFFFF0000" .. L.INVITE_RAID_DIALOG_UNAVAILABLE .. "|r")
                return false
            end
            StaticPopupDialogs[RAID_CONFIRM_DIALOG] = {
                text = L.INVITE_RAID_CONFIRM,
                button1 = YES,
                button2 = NO,
                OnAccept = function(_, window) window:AcceptRaidConversion() end,
                OnCancel = function(_, window) window:CancelRaidConversion() end,
                timeout = 0,
                whileDead = true,
                hideOnEscape = false,
            }
            self.pendingRaidPrompt = queuedCount
            if not StaticPopup_Show(RAID_CONFIRM_DIALOG, nil, nil, self) then
                self.pendingRaidPrompt = nil
                addon.log.error("Could not display raid conversion confirmation")
                print("|cFFFF0000" .. L.INVITE_RAID_DIALOG_UNAVAILABLE .. "|r")
                return false
            end
            return true
        end
    end

    return self:ExecuteQueuedInvites(queuedCount)
end

function MainWindow:ExecuteQueuedInvites(queuedCount)
    local L = addon.L
    local inviteSystem = self:GetInviteSystem()
    local executed, results = inviteSystem:ExecuteInvites()
    if not executed then
        print("|cFFFF0000" .. string.format(L.INVITE_ERROR, tostring(results)) .. "|r")
        return false
    end
    
    local successCount = #results.success
    if successCount == queuedCount then
        print("|cFF00FF00" .. string.format(L.INVITE_SUCCESS, successCount) .. "|r")
    else
        print("|cFFFFFF00" .. string.format(L.INVITE_PARTIAL_SUCCESS, successCount, queuedCount) .. "|r")
    end
    
    for _, feedback in ipairs(inviteSystem:GetFeedbackMessages()) do
        if feedback.type ~= "success" then
            print(feedback.message)
        end
    end
    
    return true
end

function MainWindow:CancelRaidConversion()
    local queuedCount = self.pendingRaidPrompt
    self.pendingRaidPrompt = nil
    if queuedCount then
        self:ExecuteQueuedInvites(queuedCount)
    end
end

function MainWindow:AcceptRaidConversion()
    local queuedCount = self.pendingRaidPrompt
    self.pendingRaidPrompt = nil
    if not queuedCount then
        return
    end

    local groupAPI = self:GetInviteSystem().partyGroupAPI
    groupAPI:RefreshGroupStatus()
    if groupAPI:IsInRaid() then
        self:ExecuteQueuedInvites(queuedCount)
        return
    end
    if groupAPI:GetGroupSize() <= 1 then
        print("|cFFFFFF00" .. addon.L.INVITE_RAID_SOLO .. "|r")
        self:ExecuteQueuedInvites(queuedCount)
        return
    end
    if not C_Timer or not C_Timer.After then
        addon.log.error("Cannot wait for raid conversion: timer unavailable")
        print("|cFFFF0000" .. addon.L.INVITE_RAID_FAILED .. "|r")
        return
    end

    local pending = { queuedCount = queuedCount }
    self.pendingRaidConversion = pending
    if not groupAPI:ConvertToRaid() then
        self.pendingRaidConversion = nil
        print("|cFFFF0000" .. addon.L.INVITE_RAID_FAILED .. "|r")
        return
    end
    self:FinishRaidConversion()
    C_Timer.After(RAID_CONVERSION_TIMEOUT, function()
        if self.pendingRaidConversion == pending then
            self:FinishRaidConversion()
            if self.pendingRaidConversion == pending then
                self.pendingRaidConversion = nil
                addon.log.warn("Raid conversion was not confirmed")
                print("|cFFFF0000" .. addon.L.INVITE_RAID_FAILED .. "|r")
            end
        end
    end)
end

function MainWindow:FinishRaidConversion()
    local pending = self.pendingRaidConversion
    if not pending then
        return
    end
    local groupAPI = self:GetInviteSystem().partyGroupAPI
    groupAPI:RefreshGroupStatus()
    if groupAPI:IsInRaid() then
        self.pendingRaidConversion = nil
        self:ExecuteQueuedInvites(pending.queuedCount)
    end
end

-- Role changes may show or hide the button after the list was created.
function MainWindow:SetAvailableActions(guildMeeting)
    if self.guildMeetingButton then
        self.guildMeetingButton:SetShown(guildMeeting and true or false)
    end
end

-- Ends everything that runs on its own while the invite module is disabled; imported data stays.
function MainWindow:Suspend()
    local prompted = self.pendingRaidPrompt
    -- Cleared first: the popup's cancel handler and a pending timer must not invite anybody
    self.pendingRaidPrompt = nil
    self.pendingRaidConversion = nil
    if prompted and StaticPopup_Hide then
        StaticPopup_Hide(RAID_CONFIRM_DIALOG)
    end
    if self.inviteSystem then
        self.inviteSystem:ClearQueue()
    end
    self:Hide()
    if self.tableEventsRegistered then
        addon.events:UnregisterAll("invite.table")
        self.frame:SetScript("OnUpdate", nil)
        self.tableEventsRegistered = false
    end
end

function MainWindow:Resume()
    self:Show()
    if not self.tableContainer then
        return
    end
    self:RegisterTableEventListeners()
    -- Catch up on what changed in the meantime
    if self.memberSelection then
        self.memberSelection:RefreshAutoSelections()
    end
    self.tableContainer:RefreshMemberStatuses()
end

function MainWindow:OnGuildMeetingClick()
    if not addon.Roles:Can("guild.meeting") then
        addon.log.warn("Guild meeting list is only available to the guild master")
        return false
    end

    if not IsInGuild() then
        print("|cFFFFFF00" .. addon.L("ERROR_GUILD_NOT_FOUND") .. "|r")
        return false
    end

    local memberSelection = self:GetMemberSelection()
    local members = memberSelection.guildAPI:GetGuildMembers(true)
    if #members == 0 then
        print("|cFFFFFF00" .. addon.L("GUILD_MEETING_EMPTY") .. "|r")
        return false
    end

    local tableContainer = self:GetTableContainer()
    tableContainer:ClearMembers()
    memberSelection:ClearAllSelections()

    for _, member in ipairs(members) do
        tableContainer:AddMember({
            char = member.name,
            discord = { name = member.name, id = "" },
            class = member.class,
            classFile = member.classFileName,
            role = "DD",
            status = "active",
            isOnline = member.isOnline,
        })
    end

    tableContainer:RefreshLayout()
    tableContainer:RefreshMemberStatuses()
    self:UpdateInviteButton()
    return true
end

-- ============================================================================
-- Content Frame
-- ============================================================================

function MainWindow:CreateContentFrame()
    -- Holds the table above the footer
    self.contentFrame = CreateFrame("Frame", self.name .. "_Content", self.frame)
    self.contentFrame:SetSize(self.width, self.height - self.footerHeight)
    self.contentFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
    self.contentFrame:EnableMouse(false)

    addon.log.debug("Content frame created for invite list: %s", self.name)

    return self.contentFrame
end

-- ============================================================================
-- Sizing
-- ============================================================================

function MainWindow:SetSize(width, height)
    self.width = width
    self.height = height
    if not self.frame then
        return
    end

    self.frame:SetSize(width, height)
    if self.footerFrame then
        self.footerFrame:SetWidth(width)
    end
    if self.contentFrame then
        local contentHeight = height - self.footerHeight
        self.contentFrame:SetSize(width, contentHeight)
        if self.tableContainer then
            self.tableContainer:SetSize(width, contentHeight)
        end
    end
end

-- ============================================================================
-- Visibility
-- ============================================================================

function MainWindow:Show()
    if self.frame then
        self.frame:Show()
    end
end

function MainWindow:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function MainWindow:IsShown()
    return self.frame and self.frame:IsShown() or false
end

-- ============================================================================
-- Initialization
-- ============================================================================

function MainWindow:Initialize(parent)
    -- The font objects used by all child frames must carry the saved font before they are created
    if addon.FontManager then
        addon.FontManager:Apply()
    end

    self:CreateFrame(parent)
    self:CreateContentFrame()
    self:CreateFooter()

    addon.log.debug("Invite list initialized: %s", self.name)
end

-- ============================================================================
-- Export
-- ============================================================================

addon.MainWindow = MainWindow
addon.core.MainWindow = MainWindow

addon.log.debug("Invite list module loaded")

return MainWindow
