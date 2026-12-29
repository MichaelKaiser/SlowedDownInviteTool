-- SlowedDownInviteTool - Main Window Frame
-- Core UI window with header, controls, and layout management

local addonName, addon = ...

-- ============================================================================
-- Main Window Class
-- ============================================================================

local MainWindow = {}
MainWindow.__index = MainWindow

-- Seconds between two checks of who is grouped and where the listed characters are
local STATUS_POLL_INTERVAL = 1.0
local RAID_CONVERSION_TIMEOUT = 5
local RAID_CONFIRM_DIALOG = "SDIT_CONFIRM_RAID_CONVERSION"

-- Offsets from UIParent's TOPLEFT (y grows downward), matching SetPosition().
local function GetFrameOffsets(frame)
    return frame:GetLeft(), UIParent:GetHeight() - frame:GetTop()
end

function MainWindow:new(name)
    local self = setmetatable({}, MainWindow)
    self.name = name or "SlowedDownInviteTool_MainWindow"
    self.frame = nil
    self.headerFrame = nil
    self.contentFrame = nil
    self.minimizeButton = nil
    self.closeButton = nil
    self.settingsButton = nil
    self.guildMeetingButton = nil
    self.isDragging = false
    self.dragOffsetX = 0
    self.dragOffsetY = 0
    self.isMinimized = false
    
    -- Default dimensions
    self.defaultWidth = 680
    self.defaultHeight = 560
    self.headerHeight = 32
    self.buttonSize = 24
    self.borderWidth = 2
    self.footerHeight = 40
    self.footerButtonWidth = 100
    self.footerButtonHeight = 24
    
    -- Position and size
    self.x = 100
    self.y = 100
    self.width = self.defaultWidth
    self.height = self.defaultHeight
    
    return self
end

-- ============================================================================
-- Frame Creation
-- ============================================================================

function MainWindow:CreateFrame()
    -- Create main frame
    self.frame = CreateFrame("Frame", self.name, UIParent, "BackdropTemplate")
    self.frame:SetSize(self.width, self.height)
    self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", self.x, -self.y)
    self.frame:SetFrameStrata("HIGH")
    self.frame:SetFrameLevel(100)
    self.frame:SetMovable(true)
    self.frame:EnableMouse(true)
    
    -- Create backdrop (border and background)
    self.frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 16,
        insets = {left = 4, right = 4, top = 4, bottom = 4}
    })
    
    -- Set backdrop color (EllesmereUI-inspired dark theme)
    self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    self.frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    
    addon.log.debug("Main window frame created: %s", self.name)
    
    return self.frame
end

-- ============================================================================
-- Header Creation
-- ============================================================================

function MainWindow:CreateHeader()
    -- Create header frame
    self.headerFrame = CreateFrame("Frame", self.name .. "_Header", self.frame, "BackdropTemplate")
    self.headerFrame:SetSize(self.width - (self.borderWidth * 2), self.headerHeight)
    self.headerFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", self.borderWidth, -self.borderWidth)
    self.headerFrame:EnableMouse(true)
    
    -- Header background
    self.headerFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    self.headerFrame:SetBackdropColor(0.15, 0.15, 0.18, 1.0)
    
    -- Title text
    local titleText = self.headerFrame:CreateFontString(nil, "ARTWORK", "SDIT_FontLarge")
    titleText:SetPoint("LEFT", self.headerFrame, "LEFT", 8, 0)
    titleText:SetText(addon.L("WINDOW_TITLE"))
    titleText:SetTextColor(0.95, 0.95, 1.0, 1.0)
    self.headerTitle = titleText
    
    -- Make header draggable
    self:SetupDragAndDrop()
    
    addon.log.debug("Header created for window: %s", self.name)
    
    return self.headerFrame
end

-- ============================================================================
-- Control Buttons (Minimize, Close)
-- ============================================================================

function MainWindow:CreateControlButtons()
    local buttonY = -4  -- Y offset from top
    local Styles = addon.Styles
    
    -- Close button (X)
    self.closeButton = Styles.CreateFlatButton(self.headerFrame, self.name .. "_CloseButton",
        self.buttonSize, self.buttonSize, addon.L("BUTTON_CLOSE"), "danger", "SDIT_FontClose")
    self.closeButton:SetPoint("TOPRIGHT", self.headerFrame, "TOPRIGHT", -4, buttonY)
    self.closeButton:SetScript("OnClick", function()
        self:Hide()
        addon.log.debug("Window closed: %s", self.name)
    end)
    
    -- Minimize button (_)
    self.minimizeButton = Styles.CreateFlatButton(self.headerFrame, self.name .. "_MinimizeButton",
        self.buttonSize, self.buttonSize, addon.L("BUTTON_MINIMIZE"))
    self.minimizeButton:SetPoint("TOPRIGHT", self.headerFrame, "TOPRIGHT", -32, buttonY)
    self.minimizeButton:SetScript("OnClick", function()
        self:ToggleMinimize()
    end)

    -- Character list (three bars), directly left of the minimize button
    self.listButton = Styles.CreateFlatButton(self.headerFrame, self.name .. "_CharacterListButton",
        self.buttonSize, self.buttonSize, "")
    self.listButton:SetPoint("TOPRIGHT", self.headerFrame, "TOPRIGHT", -60, buttonY)
    for index, offset in ipairs({ 4, 0, -4 }) do
        local bar = self.listButton:CreateTexture(nil, "OVERLAY")
        bar:SetTexture("Interface\\Buttons\\WHITE8X8")
        bar:SetSize(14, 2)
        bar:SetPoint("CENTER", self.listButton, "CENTER", 0, offset)
        bar:SetVertexColor(0.85, 0.85, 0.9, 1.0)
        self.listButton["bar" .. index] = bar
    end
    self.listButton:SetScript("OnClick", function()
        self:OpenCharacterList()
    end)

    self.settingsButton = Styles.CreateFlatButton(self.headerFrame, self.name .. "_SettingsButton",
        self.buttonSize, self.buttonSize, "")
    self.settingsButton:SetPoint("TOPRIGHT", self.headerFrame, "TOPRIGHT", -88, buttonY)
    local settingsIcon = self.settingsButton:CreateTexture(nil, "OVERLAY")
    settingsIcon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    settingsIcon:SetSize(18, 18)
    settingsIcon:SetPoint("CENTER", self.settingsButton, "CENTER", 0, 0)
    self.settingsButton:SetScript("OnClick", function()
        self:OpenSettings()
    end)

    if not addon.UI:IsAvailable("core.settings") then
        self.settingsButton:Hide()
    end
    
    addon.log.debug("Control buttons created for window: %s", self.name)
end

-- ============================================================================
-- Footer (Import, Invite)
-- ============================================================================

function MainWindow:CreateFooter()
    local Styles = addon.Styles
    local padding = 8
    
    self.footerFrame = CreateFrame("Frame", self.name .. "_Footer", self.frame, "BackdropTemplate")
    self.footerFrame:SetSize(self.width - (self.borderWidth * 2), self.footerHeight)
    self.footerFrame:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", self.borderWidth, self.borderWidth)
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
    
    addon.log.debug("Footer created for window: %s", self.name)
    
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

function MainWindow:OpenCharacterList()
    if not self.characterListWindow then
        self.characterListWindow = addon.CharacterListWindow:new()
    end
    self.characterListWindow:Toggle()
end

function MainWindow:OpenSettings()
    addon.UI:Open("core.settings")
end

-- Role changes may show or hide these buttons after the window was created.
function MainWindow:SetAvailableActions(settings, guildMeeting)
    local function setShown(button, shown)
        if not button then
            return
        end
        if shown then
            button:Show()
        else
            button:Hide()
        end
    end
    setShown(self.settingsButton, settings)
    setShown(self.guildMeetingButton, guildMeeting)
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
    if self.characterListWindow then
        self.characterListWindow:Hide()
    end
    self:Hide()
    if self.tableEventsRegistered then
        addon.events:UnregisterAll("invite.table")
        self.frame:SetScript("OnUpdate", nil)
        self.tableEventsRegistered = false
    end
end

function MainWindow:Resume()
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
    -- Create content frame (placeholder for child elements)
    self.contentFrame = CreateFrame("Frame", self.name .. "_Content", self.frame)
    self.contentFrame:SetSize(
        self.width - (self.borderWidth * 2),
        self.height - self.headerHeight - self.footerHeight - (self.borderWidth * 2)
    )
    self.contentFrame:SetPoint("TOPLEFT", self.headerFrame, "BOTTOMLEFT", 0, 0)
    self.contentFrame:EnableMouse(false)
    
    addon.log.debug("Content frame created for window: %s", self.name)
    
    return self.contentFrame
end

-- ============================================================================
-- Drag and Drop
-- ============================================================================

function MainWindow:SetupDragAndDrop()
    self.headerFrame:SetScript("OnMouseDown", function(frame, button)
        if button == "LeftButton" then
            self.isDragging = true
            local mx, my = GetCursorPosition()
            local px, py = self.frame:GetLeft(), self.frame:GetTop()
            self.dragOffsetX = px - (mx / self.frame:GetEffectiveScale())
            self.dragOffsetY = py + (my / self.frame:GetEffectiveScale())
            self.frame:StartMoving()
            addon.log.debug("Drag started for window: %s", self.name)
        end
    end)
    
    self.headerFrame:SetScript("OnMouseUp", function(frame, button)
        if button == "LeftButton" and self.isDragging then
            self.isDragging = false
            self.frame:StopMovingOrSizing()
            
            -- Save position
            local x, y = GetFrameOffsets(self.frame)
            self:SavePosition(x, y)
            addon.log.debug("Drag ended, position saved: %.0f, %.0f", x, y)
        end
    end)
    
    self.headerFrame:SetScript("OnLeave", function(frame)
        if self.isDragging then
            self.isDragging = false
            self.frame:StopMovingOrSizing()
        end
    end)
end

-- ============================================================================
-- Minimize/Restore
-- ============================================================================

function MainWindow:ToggleMinimize()
    if self.isMinimized then
        self:Restore()
    else
        self:Minimize()
    end
end

function MainWindow:Minimize()
    if self.isMinimized then
        return
    end
    
    -- Save current height
    self.savedHeight = self.height
    
    -- Resize to header only
    self.frame:SetHeight(self.headerHeight + (self.borderWidth * 2))
    self.contentFrame:Hide()
    if self.footerFrame then
        self.footerFrame:Hide()
    end
    self.isMinimized = true
    
    -- Update button appearance
    if self.minimizeButton then
        self.minimizeButton.label:SetText("+")
    end
    
    -- Save state
    self:SaveState()
    addon.log.debug("Window minimized: %s", self.name)
end

function MainWindow:Restore()
    if not self.isMinimized then
        return
    end
    
    -- Restore height
    local height = self.savedHeight or self.defaultHeight
    self.frame:SetHeight(height)
    self.contentFrame:Show()
    if self.footerFrame then
        self.footerFrame:Show()
    end
    self.isMinimized = false
    
    -- Update button appearance
    if self.minimizeButton then
        self.minimizeButton.label:SetText("_")
    end
    
    -- Save state
    self:SaveState()
    addon.log.debug("Window restored: %s", self.name)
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
    if self.headerFrame then
        self.headerFrame:SetWidth(width - (self.borderWidth * 2))
    end
    if self.footerFrame then
        self.footerFrame:SetWidth(width - (self.borderWidth * 2))
    end
    if self.contentFrame then
        local contentWidth = width - (self.borderWidth * 2)
        local contentHeight = height - self.headerHeight - self.footerHeight - (self.borderWidth * 2)
        self.contentFrame:SetSize(contentWidth, contentHeight)
        if self.tableContainer then
            self.tableContainer:SetSize(contentWidth, contentHeight)
        end
    end
end

function MainWindow:SetPosition(x, y)
    self.x = x
    self.y = y
    if not self.frame then
        return
    end

    self.frame:ClearAllPoints()
    self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
end

-- ============================================================================
-- Visibility
-- ============================================================================

function MainWindow:Show()
    if not self.frame then
        return
    end
    self.frame:Show()
    addon.log.debug("Window shown: %s", self.name)
end

function MainWindow:Hide()
    if not self.frame then
        return
    end
    self.frame:Hide()
    addon.log.debug("Window hidden: %s", self.name)
end

function MainWindow:IsShown()
    return self.frame and self.frame:IsShown() or false
end

function MainWindow:Toggle()
    if self:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

-- ============================================================================
-- State Persistence
-- ============================================================================

function MainWindow:SavePosition(x, y)
    if (not x or not y) and self.frame then
        local frameX, frameY = GetFrameOffsets(self.frame)
        x, y = x or frameX, y or frameY
    end
    self.x = x or self.x
    self.y = y or self.y
    
    -- Save to config
    if addon.windowStateManager then
        addon.windowStateManager:SavePosition(self.name, self.x, self.y)
    end
end

function MainWindow:SaveState()
    if addon.windowStateManager then
        addon.windowStateManager:SaveState(self.name, {
            x = self.x,
            y = self.y,
            width = self.width,
            height = self.height,
            minimized = self.isMinimized,
        })
    end
end

function MainWindow:LoadState()
    if addon.windowStateManager then
        local state = addon.windowStateManager:LoadState(self.name)
        if state then
            self.x = state.x or self.x
            self.y = state.y or self.y
            self.width = state.width or self.width
            self.height = state.height or self.height
            self.isMinimized = false
            
            self:SetPosition(self.x, self.y)
            self:SetSize(self.width, self.height)
            
            if state.minimized then
                self:Minimize()
            end
            
            addon.log.debug("Window state loaded: %s", self.name)
            return true
        end
    end
    return false
end

-- ============================================================================
-- Initialization
-- ============================================================================

function MainWindow:Initialize()
    -- The font objects used by all child frames must carry the saved font before they are created
    if addon.FontManager then
        addon.FontManager:Apply()
    end
    
    self:CreateFrame()
    self:CreateHeader()
    self:CreateContentFrame()
    self:CreateFooter()
    self:CreateControlButtons()
    if addon.windowStateManager then
        addon.windowStateManager:Initialize()
    end
    self:LoadState()
    
    addon.log.debug("Main window initialized: %s", self.name)
end

-- ============================================================================
-- Export
-- ============================================================================

addon.MainWindow = MainWindow
addon.core.MainWindow = MainWindow

addon.log.debug("Main window module loaded")

return MainWindow
