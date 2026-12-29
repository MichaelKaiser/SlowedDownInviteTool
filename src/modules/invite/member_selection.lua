-- SlowedDownInviteTool - Member Selection Manager
-- Manages dynamic character selection with guild integration

local addonName, addon = ...

-- ============================================================================
-- Member Selection Manager Class
-- ============================================================================

local MemberSelectionManager = {}
MemberSelectionManager.__index = MemberSelectionManager

function MemberSelectionManager:new(groupAPI)
    local self = setmetatable({}, MemberSelectionManager)
    
    -- Guild / group API references
    self.guildAPI = addon.GuildMemberAPI:new()
    self.groupAPI = groupAPI or (addon.PartyGroupAPI and addon.PartyGroupAPI:new())
    
    -- Tracking
    self.memberSelections = {}  -- {memberData → selectedCharName}
    self.selectedCharacters = {}  -- Set of selected character names
    self.dropdownComponents = {}  -- Map of CharacterRow → Dropdown
    self.clearedMembers = {}  -- Members whose dropdown was emptied on purpose; they get no suggestion
    self.suspendAutoSelect = false
    
    -- Callbacks
    self.onSelectionChanged = nil
    
    return self
end

-- ============================================================================
-- Selection Tracking
-- ============================================================================

function MemberSelectionManager:SetMemberSelection(memberData, selectedCharName)
    if not memberData then
        return false
    end
    
    -- Remove from previous selection set if exists
    local previousSelection = self.memberSelections[memberData]
    if previousSelection then
        self.selectedCharacters[previousSelection] = nil
    end
    
    -- Add new selection
    if selectedCharName then
        self.memberSelections[memberData] = selectedCharName
        self.selectedCharacters[selectedCharName] = memberData
    else
        self.memberSelections[memberData] = nil
    end
    
    if self.onSelectionChanged then
        self.onSelectionChanged(memberData, selectedCharName)
    end
    
    addon.log.debug("Member selection updated: %s → %s", 
        self:_GetMemberIdentifier(memberData), 
        selectedCharName or "(cleared)")
    
    return true
end

function MemberSelectionManager:GetMemberSelection(memberData)
    if not memberData then
        return nil
    end
    
    return self.memberSelections[memberData]
end

function MemberSelectionManager:ClearMemberSelection(memberData)
    return self:SetMemberSelection(memberData, nil)
end

function MemberSelectionManager:ClearAllSelections()
    self.memberSelections = {}
    self.selectedCharacters = {}
    self.clearedMembers = {}
    
    addon.log.debug("All member selections cleared")
end

-- ============================================================================
-- Character Conflict Detection
-- ============================================================================

function MemberSelectionManager:IsCharacterAlreadySelected(characterName)
    if not characterName then
        return false
    end
    
    return self.selectedCharacters[characterName] ~= nil
end

function MemberSelectionManager:FindConflict(memberData, characterName)
    -- Check if this character is selected by another member
    local existingMember = self.selectedCharacters[characterName]
    
    if existingMember and existingMember ~= memberData then
        return existingMember  -- Return conflicting member
    end
    
    return nil
end

function MemberSelectionManager:ResolveConflict(conflictingMember, newMember, characterName)
    -- Move selection from conflicting member to new member
    self:SetMemberSelection(conflictingMember, nil)
    self:SetMemberSelection(newMember, characterName)
    
    addon.log.debug("Conflict resolved: character transferred from one member to another")
    
    return true
end

-- ============================================================================
-- Dropdown Option Generation
-- ============================================================================

function MemberSelectionManager:GenerateDropdownOptions(memberData, excludeAlreadySelected)
    excludeAlreadySelected = excludeAlreadySelected ~= false
    
    if not memberData then
        return {}
    end
    
    -- Get online guild members that are not already in the group
    local onlineMembers = self.guildAPI:GetOnlineMembers()
    
    if self.groupAPI then
        self.groupAPI:_UpdateGroupStatus()
    end
    
    local options = {}
    
    for _, member in ipairs(onlineMembers) do
        -- Skip if already selected by another member (conflict detection)
        local shouldSkip = false
        
        if self.groupAPI and self.groupAPI:IsCharacterInGroup(member.name) then
            shouldSkip = true
        end
        
        if not shouldSkip and excludeAlreadySelected and self:IsCharacterAlreadySelected(member.name) then
            local alreadyBy = self.selectedCharacters[member.name]
            -- Only skip if it's not the current member
            if alreadyBy ~= memberData then
                shouldSkip = true
            end
        end
        
        if not shouldSkip then
            local displayText = string.format("%s (%d)", member.name, member.level or 0)
            local classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[member.class]
            if classColor and classColor.r and classColor.g and classColor.b then
                displayText = string.format("|cff%02x%02x%02x%s|r",
                    math.floor(classColor.r * 255 + 0.5),
                    math.floor(classColor.g * 255 + 0.5),
                    math.floor(classColor.b * 255 + 0.5),
                    displayText)
            end
            
            table.insert(options, {
                name = member.name,
                displayName = displayText,
                class = member.class,
                level = member.level,
                zone = member.zone,
            })
        end
    end
    
    -- Alphabetical, ignoring case
    table.sort(options, function(a, b)
        local nameA, nameB = a.name:lower(), b.name:lower()
        if nameA ~= nameB then
            return nameA < nameB
        end
        return a.name < b.name
    end)
    
    addon.log.debug("Generated %d dropdown options for member", #options)
    
    return options
end

function MemberSelectionManager:UpdateDropdownOptions(memberData)
    if not memberData then
        return false
    end
    
    -- Refresh guild data
    self.guildAPI:UpdateOnlineStatus(true)
    
    -- Get associated dropdown
    local dropdown = self.dropdownComponents[memberData]
    
    if not dropdown then
        addon.log.warn("No dropdown found for member")
        return false
    end
    
    -- Generate new options
    local options = self:GenerateDropdownOptions(memberData)
    
    -- Update dropdown
    dropdown:SetOptions(options)
    
    -- Restore previous selection if still valid; keep showing it while the character is offline
    local previousSelection = self:GetMemberSelection(memberData)
    if previousSelection and not dropdown:SetSelectedByName(previousSelection) then
        dropdown.buttonText:SetText(addon.GuildMemberAPI.ColorName(previousSelection))
    end
    
    self:TryAutoSelect(memberData, options)
    
    addon.log.debug("Dropdown options updated for member")
    
    return true
end

function MemberSelectionManager:UpdateAllDropdowns()
    local count = 0
    
    for memberData, dropdown in pairs(self.dropdownComponents) do
        if self:UpdateDropdownOptions(memberData) then
            count = count + 1
        end
    end
    
    addon.log.debug("Updated %d dropdowns", count)
    
    return count
end

-- ============================================================================
-- Dropdown Registration
-- ============================================================================

function MemberSelectionManager:RegisterDropdown(memberData, dropdown)
    if not memberData or not dropdown then
        return false
    end
    
    self.dropdownComponents[memberData] = dropdown
    
    -- Generate initial options
    local options = self:GenerateDropdownOptions(memberData)
    dropdown:SetOptions(options)
    
    -- Set selection callback
    dropdown.onSelectionChanged = function(selectedIndex, selectedValue)
        if selectedIndex then
            self.clearedMembers[memberData] = nil
            self:SetMemberSelection(memberData, selectedValue.name)
        else
            self.clearedMembers[memberData] = true
            self:ClearMemberSelection(memberData)
        end
    end
    
    self:TryAutoSelect(memberData, options)
    
    addon.log.debug("Dropdown registered for member")
    
    return true
end

-- ============================================================================
-- Suggested Characters (character database)
-- ============================================================================

-- Preselects the character the database assigns to the member's Discord ID, if that character
-- is among the options (online and not yet taken). Confirmed assignments are preferred.
function MemberSelectionManager:TryAutoSelect(memberData, options)
    local database = addon.CharacterData
    local discordId = memberData and memberData.discord and memberData.discord.id
    local dropdown = memberData and self.dropdownComponents[memberData]
    
    if not database or not dropdown or not discordId or discordId == "" or self.suspendAutoSelect
        or self:GetMemberSelection(memberData) or self.clearedMembers[memberData] then
        return false
    end
    
    options = options or dropdown:GetOptions()
    for _, candidate in ipairs(database:GetCharacters(discordId)) do
        local candidateName = candidate.char:lower()
        for _, option in ipairs(options) do
            if option.name:lower() == candidateName and not self:IsCharacterAlreadySelected(option.name) then
                return dropdown:SetSelectedByName(option.name)
            end
        end
    end
    
    return false
end

-- Looks again for suggestions of all members without a selection, e.g. after the guild roster
-- or the database changed.
function MemberSelectionManager:RefreshAutoSelections()
    local database = addon.CharacterData
    if not database or self.suspendAutoSelect then
        return 0
    end
    
    local selected = 0
    for memberData, dropdown in pairs(self.dropdownComponents) do
        local discordId = memberData.discord and memberData.discord.id
        if not self.memberSelections[memberData] and not self.clearedMembers[memberData]
            and not dropdown.isOpen and discordId and #database:GetCharacters(discordId) > 0 then
            local options = self:GenerateDropdownOptions(memberData)
            dropdown:SetOptions(options)
            if self:TryAutoSelect(memberData, options) then
                selected = selected + 1
            end
        end
    end
    
    return selected
end

function MemberSelectionManager:UnregisterDropdown(memberData)
    if not memberData then
        return false
    end
    
    self.dropdownComponents[memberData] = nil
    self:ClearMemberSelection(memberData)
    
    addon.log.debug("Dropdown unregistered for member")
    
    return true
end

-- ============================================================================
-- Query Functions
-- ============================================================================

function MemberSelectionManager:GetSelectedMembers()
    local selected = {}
    
    for memberData, characterName in pairs(self.memberSelections) do
        table.insert(selected, {
            memberData = memberData,
            characterName = characterName,
        })
    end
    
    return selected
end

function MemberSelectionManager:GetSelectionCount()
    local count = 0
    
    for _ in pairs(self.memberSelections) do
        count = count + 1
    end
    
    return count
end

function MemberSelectionManager:GetUnselectedMembers(memberList)
    local unselected = {}
    
    for _, memberData in ipairs(memberList or {}) do
        if not self.memberSelections[memberData] then
            table.insert(unselected, memberData)
        end
    end
    
    return unselected
end

-- ============================================================================
-- Character Resolution
-- ============================================================================

function MemberSelectionManager:ResolveCharacterZone(memberData)
    -- Priority: selected character → char name → online member
    
    local selectedChar = self:GetMemberSelection(memberData)
    local characterName = selectedChar
    if not characterName and memberData.char and memberData.char ~= "" then
        characterName = memberData.char
    elseif not characterName and memberData.discord and memberData.discord.name then
        characterName = memberData.discord.name
    end

    if not characterName then
        return nil
    end
    
    self.guildAPI:UpdateOnlineStatus()
    local shortName = characterName:match("^([^%-]+)") or characterName
    local status = self.guildAPI.onlineStatus[shortName]
    local zone = status and status.isOnline and status.zone or nil
    if zone and zone ~= "" and zone ~= "Unknown" then
        return zone
    end

    local groupMember = self.groupAPI and self.groupAPI:GetCharacterInGroup(shortName)
    if groupMember and groupMember.zone and groupMember.zone ~= "" then
        return groupMember.zone
    end

    return nil
end

function MemberSelectionManager:ResolveCharacterLevel(memberData)
    local selectedChar = self:GetMemberSelection(memberData)
    if selectedChar then
        return self.guildAPI:GetCharacterLevel(selectedChar)
    end
    
    local charName = memberData.char
    if charName and charName ~= "" then
        return self.guildAPI:GetCharacterLevel(charName)
    end
    
    return 0
end

function MemberSelectionManager:ResolveFinalCharacterName(memberData)
    -- Priority: selected character → char name → discord name
    
    local selectedChar = self:GetMemberSelection(memberData)
    if selectedChar then
        return selectedChar
    end
    
    if memberData.char and memberData.char ~= "" then
        return memberData.char
    end
    
    if memberData.discord and memberData.discord.name then
        return memberData.discord.name
    end
    
    return nil
end

-- ============================================================================
-- Helper Functions
-- ============================================================================

function MemberSelectionManager:_GetMemberIdentifier(memberData)
    if not memberData then
        return "Unknown"
    end
    
    if memberData.char and memberData.char ~= "" then
        return memberData.char
    elseif memberData.discord and memberData.discord.name then
        return memberData.discord.name
    else
        return "Unknown"
    end
end

-- ============================================================================
-- Persistence (ready for Phase 5.5)
-- ============================================================================

function MemberSelectionManager:SaveSelections(eventName)
    local serialized = {}
    
    for i, selection in ipairs(self:GetSelectedMembers()) do
        table.insert(serialized, {
            memberIdentifier = self:_GetMemberIdentifier(selection.memberData),
            characterName = selection.characterName,
        })
    end
    
    addon.log.debug("Member selections saved: %d selections", #serialized)
    
    return serialized
end

function MemberSelectionManager:RestoreSelections(savedSelections, memberList)
    if not savedSelections or not memberList then
        return 0
    end
    
    local restored = 0
    
    for _, saved in ipairs(savedSelections) do
        -- Find matching member in list
        for _, memberData in ipairs(memberList) do
            if self:_GetMemberIdentifier(memberData) == saved.memberIdentifier then
                self:SetMemberSelection(memberData, saved.characterName)
                restored = restored + 1
                break
            end
        end
    end
    
    addon.log.debug("Member selections restored: %d selections", restored)
    
    return restored
end

-- ============================================================================
-- Export
-- ============================================================================

addon.MemberSelectionManager = MemberSelectionManager
addon.core.MemberSelectionManager = MemberSelectionManager

addon.log.debug("Member selection manager loaded")

return MemberSelectionManager
