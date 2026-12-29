-- SlowedDownInviteTool - Invite System Manager
-- Handles bulk invitations with feedback and status tracking

local addonName, addon = ...

-- ============================================================================
-- Invite System Manager Class
-- ============================================================================

local InviteSystem = {}
InviteSystem.__index = InviteSystem

function InviteSystem:new(partyGroupAPI, memberSelection)
    local self = setmetatable({}, InviteSystem)
    
    -- APIs (instances; pass shared ones to keep selections/group state in sync with the UI)
    self.partyGroupAPI = partyGroupAPI or addon.PartyGroupAPI:new()
    self.memberSelection = memberSelection or addon.MemberSelectionManager:new(self.partyGroupAPI)
    
    -- Tracking
    self.inviteQueue = {}  -- Queue of pending invites
    self.inviteResults = {
        success = {},
        failed = {}
    }
    self.isInviting = false
    self.lastInviteTime = 0
    
    -- Configuration
    self.inviteDelay = 1.0  -- Seconds between invites (WoW rate limiting)
    self.maxBatchSize = 40  -- Max invites per batch
    
    -- Callbacks
    self.onInviteStart = nil
    self.onInviteComplete = nil
    self.onInviteResult = nil
    self.onInviteFeedback = nil
    
    -- Feedback system
    self.feedbackMessages = {}
    
    addon.log.debug("Invite System initialized")
    
    return self
end

-- ============================================================================
-- Invite Queue Management
-- ============================================================================

function InviteSystem:QueueInvite(characterName, memberData)
    if not characterName or characterName == "" then
        addon.log.warn("Cannot queue empty character name")
        return false
    end
    
    -- Check if already queued
    for _, queued in ipairs(self.inviteQueue) do
        if queued.characterName == characterName then
            addon.log.warn("Character already queued: %s", addon.GuildMemberAPI.ColorName(characterName))
            return false
        end
    end
    
    table.insert(self.inviteQueue, {
        characterName = characterName,
        memberData = memberData,
        status = "pending"
    })
    
    addon.log.debug("Queued invite for %s", characterName)
    
    return true
end

function InviteSystem:QueueMultiple(characterNames)
    if not characterNames or #characterNames == 0 then
        addon.log.warn("No characters to queue")
        return false
    end
    
    local queuedCount = 0
    
    for _, charName in ipairs(characterNames) do
        if self:QueueInvite(charName) then
            queuedCount = queuedCount + 1
        end
    end
    
    addon.log.debug("Queued %d invites", queuedCount)
    
    return queuedCount
end

function InviteSystem:ClearQueue()
    self.inviteQueue = {}
    addon.log.debug("Invite queue cleared")
    return true
end

function InviteSystem:GetQueueSize()
    return #self.inviteQueue
end

-- ============================================================================
-- Validation
-- ============================================================================

function InviteSystem:ValidateInvites()
    if #self.inviteQueue == 0 then
        addon.log.warn("No invites to validate")
        return false, "empty_queue"
    end
    
    self.partyGroupAPI:RefreshGroupStatus()
    
    local validated = {}
    local invalid = {}
    local freeSlots = self.partyGroupAPI:GetFreeSlots()
    
    for _, invite in ipairs(self.inviteQueue) do
        local charName = invite.characterName
        
        -- Check if already in group
        if self.partyGroupAPI:IsCharacterInGroup(charName) then
            table.insert(invalid, {
                name = charName,
                reason = "already_in_group"
            })
        -- Check if group has space left for this invite
        elseif freeSlots <= 0 then
            table.insert(invalid, {
                name = charName,
                reason = "group_full"
            })
        else
            freeSlots = freeSlots - 1
            table.insert(validated, invite)
        end
    end
    
    addon.log.debug("Validation: %d valid, %d invalid", #validated, #invalid)
    
    return validated, invalid
end

-- ============================================================================
-- Invite Execution
-- ============================================================================

function InviteSystem:ExecuteInvites()
    self.inviteResults = {
        success = {},
        failed = {}
    }
    
    -- Validate first
    local validated, invalid = self:ValidateInvites()
    
    if not validated then
        addon.log.warn("No invites to execute")
        return false, invalid
    end
    
    if #validated == 0 then
        addon.log.warn("No valid invites to execute")
        self:_GenerateFeedback(self.inviteResults, invalid)
        return false, "validation_failed", invalid
    end
    
    -- Process validated invites
    self.isInviting = true
    
    if self.onInviteStart then
        self.onInviteStart(#validated)
    end
    
    -- Try to bulk invite
    local characters = {}
    for _, invite in ipairs(validated) do
        table.insert(characters, invite.characterName)
    end
    
    -- Use PartyGroupAPI for bulk invite
    local results = self.partyGroupAPI:InviteMultiple(characters)
    
    self.inviteResults = results
    self.isInviting = false
    
    self:_ShareCharacterAssignments(validated, results)
    
    -- Generate feedback
    self:_GenerateFeedback(results, invalid)
    
    if self.onInviteComplete then
        self.onInviteComplete(results, invalid)
    end
    
    addon.log.debug("Invite execution complete: %d success, %d failed", 
        #results.success, #results.failed)
    
    return true, results, invalid
end

function InviteSystem:ExecuteInvitesWithDelay()
    -- Execute invites with delay between each one (respects WoW rate limiting)
    if #self.inviteQueue == 0 then
        addon.log.warn("No invites queued")
        return false
    end
    
    -- For now, just execute immediately
    -- TODO: Implement timer-based delayed execution
    return self:ExecuteInvites()
end

-- ============================================================================
-- Character Assignments
-- ============================================================================

-- Members that signed up with their Discord identity only get a character picked by the inviter.
-- That Discord ID / character combination is shared as unconfirmed assignment.
function InviteSystem:_ShareCharacterAssignments(invites, results)
    if not addon.CharacterData or not results or not results.success then
        return 0
    end
    
    local invited = {}
    for _, characterName in ipairs(results.success) do
        invited[characterName] = true
    end
    
    local shared = 0
    for _, invite in ipairs(invites) do
        local member = invite.memberData
        local discord = member and member.discord
        local hasCharacter = member and member.char and member.char ~= ""
        -- Without a pick the invite falls back to the Discord name, which is no character
        local isPicked = member and self.memberSelection:GetMemberSelection(member) == invite.characterName
        if invited[invite.characterName] and discord and not hasCharacter and isPicked
            and addon.CharacterData:Suggest(discord.id, discord.name, invite.characterName) then
            shared = shared + 1
        end
    end
    
    return shared
end

-- ============================================================================
-- Feedback System
-- ============================================================================

function InviteSystem:_GenerateFeedback(results, invalidInvites)
    self.feedbackMessages = {}
    
    -- Success messages
    if results.success and #results.success > 0 then
        for _, charName in ipairs(results.success) do
            table.insert(self.feedbackMessages, {
                type = "success",
                message = string.format("✓ %s eingeladen", addon.GuildMemberAPI.ColorName(charName))
            })
        end
    end
    
    -- Failed messages
    if results.failed and #results.failed > 0 then
        for _, failure in ipairs(results.failed) do
            local reason = self:_GetFailureReason(failure.reason)
            table.insert(self.feedbackMessages, {
                type = "error",
                message = string.format("✗ %s: %s", addon.GuildMemberAPI.ColorName(failure.name), reason)
            })
        end
    end
    
    -- Invalid messages (didn't pass validation)
    if invalidInvites and #invalidInvites > 0 then
        for _, invalid in ipairs(invalidInvites) do
            local reason = self:_GetFailureReason(invalid.reason)
            table.insert(self.feedbackMessages, {
                type = "warning",
                message = string.format("⚠ %s: %s", addon.GuildMemberAPI.ColorName(invalid.name), reason)
            })
        end
    end
    
    if self.onInviteFeedback then
        self.onInviteFeedback(self.feedbackMessages)
    end
end

function InviteSystem:_GetFailureReason(errorCode)
    local reasons = {
        empty_name = "Leerer Name",
        already_in_group = "Bereits in Gruppe",
        already_invited = "Bereits eingeladen",
        group_full = "Gruppe voll",
        unknown_error = "Unbekannter Fehler",
        validation_failed = "Validierung fehlgeschlagen"
    }
    
    return reasons[errorCode] or "Unbekannter Fehler"
end

function InviteSystem:GetFeedbackMessages()
    return self.feedbackMessages
end

-- ============================================================================
-- Invite System Status
-- ============================================================================

function InviteSystem:IsInviting()
    return self.isInviting
end

function InviteSystem:GetLastResults()
    return self.inviteResults
end

function InviteSystem:GetSuccessCount()
    return self.inviteResults.success and #self.inviteResults.success or 0
end

function InviteSystem:GetFailedCount()
    return self.inviteResults.failed and #self.inviteResults.failed or 0
end

-- ============================================================================
-- Integration with Checked Members
-- ============================================================================

function InviteSystem:QueueCheckedMembers(tableContainer)
    if not tableContainer then
        addon.log.warn("Invalid table container")
        return false
    end
    
    -- Get checked members from table
    local checkedMembers = tableContainer:GetCheckedMembers()
    
    if not checkedMembers or #checkedMembers == 0 then
        addon.log.warn("No checked members to invite")
        return false, "no_checked_members"
    end
    
    -- Clear previous queue
    self:ClearQueue()
    
    -- Queue each checked member
    local queuedCount = 0
    
    for _, memberData in ipairs(checkedMembers) do
        local characterName = self.memberSelection:ResolveFinalCharacterName(memberData)
        
        if characterName then
            if self:QueueInvite(characterName, memberData) then
                queuedCount = queuedCount + 1
            end
        end
    end
    
    addon.log.debug("Queued %d checked members", queuedCount)
    
    return queuedCount > 0, queuedCount
end

-- ============================================================================
-- Status Summary
-- ============================================================================

function InviteSystem:GetStatusSummary()
    return {
        queued = self:GetQueueSize(),
        isInviting = self:IsInviting(),
        lastSuccess = self:GetSuccessCount(),
        lastFailed = self:GetFailedCount(),
        totalFeedback = #self.feedbackMessages
    }
end

-- ============================================================================
-- Export
-- ============================================================================

addon.InviteSystem = InviteSystem
addon.core.InviteSystem = InviteSystem

addon.log.debug("Invite System loaded")

return InviteSystem
