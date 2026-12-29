-- SlowedDownInviteTool - Import Manager
-- Orchestrates JSON import and table population

local addonName, addon = ...

-- ============================================================================
-- Import Manager Class
-- ============================================================================

local ImportManager = {}
ImportManager.__index = ImportManager

function ImportManager:new()
    local self = setmetatable({}, ImportManager)
    
    -- Components
    self.importDialog = nil
    self.tableContainer = nil
    self.dataManager = addon.DataManager
    self.memberSelection = addon.MemberSelectionManager
    
    -- State
    self.lastImportedData = nil
    self.lastEventName = nil
    self.lastEventInstance = nil
    
    -- Callbacks
    self.onImportStart = nil
    self.onImportComplete = nil
    self.onImportError = nil
    
    addon.log.debug("ImportManager initialized")
    
    return self
end

-- ============================================================================
-- Setup
-- ============================================================================

function ImportManager:SetImportDialog(dialog)
    if not dialog then
        addon.log.warn("ImportManager: Invalid dialog")
        return false
    end
    
    self.importDialog = dialog
    
    -- Setup callbacks
    self.importDialog.onImportSuccess = function(data)
        self:OnImportSuccess(data)
    end
    
    self.importDialog.onImportCancel = function()
        self:OnImportCancel()
    end
    
    addon.log.debug("ImportManager: Dialog registered")
    
    return true
end

function ImportManager:SetTableContainer(container)
    if not container then
        addon.log.warn("ImportManager: Invalid table container")
        return false
    end
    
    self.tableContainer = container
    
    addon.log.debug("ImportManager: Table container registered")
    
    return true
end

-- ============================================================================
-- Import Workflow
-- ============================================================================

function ImportManager:OnImportSuccess(data)
    if not data then
        addon.log.error("ImportManager: No data imported")
        return false
    end
    
    if self.onImportStart then
        self.onImportStart()
    end
    
    -- Extract event info
    local eventName = data.event and data.event.name or "Unknown Event"
    local eventInstance = data.event and data.event.instance or "Unknown Instance"
    local members = data.members or {}
    
    self.lastEventName = eventName
    self.lastEventInstance = eventInstance
    self.lastImportedData = data
    
    addon.log.info("Import started: %s (%s) with %d members", 
        eventName, eventInstance, #members)
    
    -- Load members into data manager
    if not self:LoadMembersIntoTable(members) then
        if self.onImportError then
            self.onImportError("Failed to load members into table")
        end
        return false
    end
    
    -- Keep the imported group across reloads
    if addon.data and addon.data.LoadEventData then
        addon.data:LoadEventData(eventName, eventInstance, members)
    end
    
    if self.onImportComplete then
        self.onImportComplete(eventName, eventInstance, #members)
    end
    
    addon.log.debug("ImportManager: Import completed successfully")
    
    return true
end

-- Rebuilds the table from the data saved by the last successful import.
function ImportManager:RestoreSavedData()
    if not addon.data or not addon.data.GetEventData then
        return false
    end
    
    local saved = addon.data:GetEventData()
    if #saved.members == 0 then
        return false
    end
    
    self.lastEventName = saved.eventName
    self.lastEventInstance = saved.instance
    self.lastImportedData = {
        event = { name = saved.eventName, instance = saved.instance },
        members = saved.members,
    }
    
    local loaded = self:LoadMembersIntoTable(saved.members)
    
    addon.log.debug("ImportManager: Restored saved import: %s", tostring(loaded))
    
    return loaded
end

function ImportManager:OnImportCancel()
    addon.log.debug("ImportManager: Import cancelled by user")
end

-- ============================================================================
-- Data Loading
-- ============================================================================

function ImportManager:LoadMembersIntoTable(members)
    if not self.tableContainer then
        addon.log.error("ImportManager: No table container set")
        return false
    end
    
    if not members then
        addon.log.warn("ImportManager: No members to load")
        return false
    end
    
    -- Clear existing data
    self.tableContainer:Clear()
    if self.memberSelection then
        self.memberSelection:ClearAllSelections()
    end
    
    -- A valid export may contain no members at all
    if #members == 0 then
        addon.log.warn("ImportManager: Imported event has no members")
        return true
    end
    
    -- Load each member
    local loadedCount = 0
    
    for _, memberData in ipairs(members) do
        -- Validate member data has required fields
        if memberData.role and memberData.status then
            -- Add to table
            if self.tableContainer:AddMember(memberData) then
                loadedCount = loadedCount + 1
            end
        else
            addon.log.warn("ImportManager: Member missing role/status: %s", 
                self:_GetMemberIdentifier(memberData))
        end
    end
    
    addon.log.info("ImportManager: Loaded %d / %d members", loadedCount, #members)
    
    return loadedCount > 0
end

function ImportManager:_GetMemberIdentifier(memberData)
    if not memberData then return "Unknown" end
    
    if memberData.char and memberData.char ~= "" then
        return memberData.char
    elseif memberData.discord and memberData.discord.name then
        return memberData.discord.name
    end
    
    return "Unknown"
end

-- ============================================================================
-- Data Access
-- ============================================================================

function ImportManager:GetLastImportedData()
    return self.lastImportedData
end

function ImportManager:GetLastEventName()
    return self.lastEventName
end

function ImportManager:GetLastEventInstance()
    return self.lastEventInstance
end

function ImportManager:GetLoadedMemberCount()
    if not self.tableContainer then
        return 0
    end
    
    return self.tableContainer:GetMemberCount()
end

-- ============================================================================
-- Import Dialog Management
-- ============================================================================

function ImportManager:OpenImportDialog()
    if not self.importDialog then
        addon.log.error("ImportManager: Import dialog not set")
        return false
    end
    
    self.importDialog:Open()
    
    return true
end

function ImportManager:CloseImportDialog()
    if not self.importDialog then
        return false
    end
    
    self.importDialog:Close()
    
    return true
end

function ImportManager:IsImportDialogOpen()
    return self.importDialog and self.importDialog:IsOpen() or false
end

-- ============================================================================
-- Status Summary
-- ============================================================================

function ImportManager:GetStatusSummary()
    return {
        lastEventName = self.lastEventName,
        lastEventInstance = self.lastEventInstance,
        loadedMembers = self:GetLoadedMemberCount(),
        dialogOpen = self:IsImportDialogOpen()
    }
end

-- ============================================================================
-- Reset
-- ============================================================================

function ImportManager:Reset()
    self.lastImportedData = nil
    self.lastEventName = nil
    self.lastEventInstance = nil
    
    if self.tableContainer then
        self.tableContainer:Clear()
    end
    
    if self.memberSelection then
        self.memberSelection:ClearAllSelections()
    end
    
    if addon.data and addon.data.ClearEventData then
        addon.data:ClearEventData()
    end
    
    addon.log.debug("ImportManager: Reset complete")
end

-- ============================================================================
-- Export
-- ============================================================================

addon.ImportManager = ImportManager
addon.core.ImportManager = ImportManager

addon.log.debug("Import manager loaded")

return ImportManager
