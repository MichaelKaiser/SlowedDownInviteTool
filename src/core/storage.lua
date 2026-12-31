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

-- Layout of SDIT_CharacterDB:
--   schema = 2
--   guilds = { ["<guild>-<realm>"] = { version, entries, deleted } }
--   adoptedBy = key of the guild that took over the data of releases before schema 2
--   version, entries = that data; never changed, so an older release finds it after a rollback
local CHARACTER_DB_SCHEMA = 2

-- Key of the guild of the own character; nil without a guild or before its data is loaded.
function Storage:GuildKey()
    if not IsInGuild or not IsInGuild() or not GetGuildInfo then
        return nil
    end
    local name, _, _, realm = GetGuildInfo("player")
    if not name or name == "" then
        return nil
    end
    -- The client only names the realm of a guild from another realm
    if not realm or realm == "" then
        realm = GetRealmName and GetRealmName() or ""
    end
    return name .. "-" .. (realm:gsub("[%s%-]", ""))
end

-- Copies the well formed part of the assignments; broken entries stay in the source only.
local function CopyEntries(entries)
    local copy = {}
    for id, entry in pairs(type(entries) == "table" and entries or {}) do
        if type(entry) == "table" and type(entry.discordName) == "string" and type(entry.chars) == "table" then
            local chars = {}
            for name, assignment in pairs(entry.chars) do
                if type(assignment) == "table" and type(assignment.rev) == "number" then
                    chars[name] = { status = assignment.status, rev = assignment.rev }
                end
            end
            copy[id] = { discordName = entry.discordName, nameRev = entry.nameRev, chars = chars }
        end
    end
    return copy
end

-- Character assignments of the current guild; only CharacterDatabase works on this table.
-- Without a known guild the table is empty and not saved.
function Storage:CharacterStore()
    if type(SDIT_CharacterDB) ~= "table" then
        SDIT_CharacterDB = {}
    end
    local key = self:GuildKey()
    if not key then
        return { version = 0, entries = {}, deleted = {} }
    end

    local database = SDIT_CharacterDB
    database.schema = database.schema or CHARACTER_DB_SCHEMA
    if type(database.guilds) ~= "table" then
        database.guilds = {}
    end

    local store = database.guilds[key]
    if type(store) ~= "table" then
        store = {}
        if not database.adoptedBy then
            store.version = database.version
            store.entries = CopyEntries(database.entries)
        end
        database.guilds[key] = store
        -- Set last: an aborted adoption is repeated on the next access
        database.adoptedBy = database.adoptedBy or key
    end
    store.version = tonumber(store.version) or 0
    if type(store.entries) ~= "table" then
        store.entries = {}
    end
    if type(store.deleted) ~= "table" then
        store.deleted = {}
    end
    return store
end

-- Table of the current guild inside an account wide saved variable
local function GuildTable(root, key)
    if type(root.guilds) ~= "table" then
        root.guilds = {}
    end
    if type(root.guilds[key]) ~= "table" then
        root.guilds[key] = {}
    end
    return root.guilds[key]
end

-- Tag definitions and character tags of the current guild; only TagDatabase works on this table.
function Storage:TagStore()
    local key = self:GuildKey()
    local store = {}
    if key then
        if type(SDIT_TagDB) ~= "table" then
            SDIT_TagDB = {}
        end
        store = GuildTable(SDIT_TagDB, key)
    end
    store.tags = type(store.tags) == "table" and store.tags or {}
    store.chars = type(store.chars) == "table" and store.chars or {}
    store.links = type(store.links) == "table" and store.links or {}
    return store
end

-- One time data corrections that ran for the current guild; local, never shared.
function Storage:IsCorrected(name)
    local corrections = self:TagStore().corrections
    return type(corrections) == "table" and corrections[name] == true
end

function Storage:SetCorrected(name)
    local store = self:TagStore()
    store.corrections = type(store.corrections) == "table" and store.corrections or {}
    store.corrections[name] = true
end

-- Reported professions of guild members, by character; only Professions works on this table.
function Storage:ProfessionStore()
    local key = self:GuildKey()
    if not key then
        return {}
    end
    if type(SDIT_ProfessionDB) ~= "table" then
        SDIT_ProfessionDB = {}
    end
    return GuildTable(SDIT_ProfessionDB, key)
end

-- Waiting alerts of the character; only Alerts works on this table.
function Storage:AlertStore()
    if type(SDIT_Alerts) ~= "table" then
        SDIT_Alerts = {}
    end
    SDIT_Alerts.queue = type(SDIT_Alerts.queue) == "table" and SDIT_Alerts.queue or {}
    SDIT_Alerts.nextId = tonumber(SDIT_Alerts.nextId) or 1
    return SDIT_Alerts
end

-- Articles, read states, raised alerts and local drafts of the current guild; only
-- ArticleDatabase works on it.
function Storage:ArticleStore()
    local key = self:GuildKey()
    local store = {}
    if key then
        if type(SDIT_ArticleDB) ~= "table" then
            SDIT_ArticleDB = {}
        end
        store = GuildTable(SDIT_ArticleDB, key)
    end
    store.articles = type(store.articles) == "table" and store.articles or {}
    store.read = type(store.read) == "table" and store.read or {}
    store.alerted = type(store.alerted) == "table" and store.alerted or {}
    store.drafts = type(store.drafts) == "table" and store.drafts or {}
    return store
end

addon.Storage = Storage
addon.core.Storage = Storage
