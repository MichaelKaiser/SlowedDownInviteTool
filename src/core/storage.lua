-- SlowedDownInviteTool - Saved Data Access
-- Modules reach saved variables only through the core. The tables are always initialized and
-- must not be requested before ADDON_LOADED.

local addonName, addon = ...

local Storage = {}

function Storage:EventData()
    if not SDIT_Data then
        SDIT_Data = {}
    end

    SDIT_Data.eventName = SDIT_Data.eventName or ""
    SDIT_Data.instance = SDIT_Data.instance or ""
    SDIT_Data.members = SDIT_Data.members or {}
    SDIT_Data.selectedMembers = SDIT_Data.selectedMembers or {}

    return SDIT_Data
end

-- Account wide character assignments; only CharacterDatabase works on this table.
function Storage:CharacterStore()
    if type(SDIT_CharacterDB) ~= "table" then
        SDIT_CharacterDB = {}
    end
    local store = SDIT_CharacterDB
    store.version = tonumber(store.version) or 0
    if type(store.entries) ~= "table" then
        store.entries = {}
    end
    return store
end

addon.Storage = Storage
addon.core.Storage = Storage
