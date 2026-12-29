-- SlowedDownInviteTool - Character database tests
-- Versioned Discord ID -> character assignments, their synchronization through the addon channel,
-- the guild note tags and the dropdown suggestion.

local helpers = require("tests.phase56_helpers")
local framework = require("tests.test_framework")

local addon = helpers.addon
local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual
local AssertNil = framework.AssertNil
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

require("src.utils.json")
require("src.core.character_database")
require("src.utils.guild_api")
require("src.core.events")
require("src.core.comm")
require("src.core.tag_database")
require("src.core.character_sync")
require("src.core.character_data")
require("src.core.roles")
require("src.modules.guild.mapping_import")

local database = addon.CharacterDatabase
local sync = addon.CharacterSync
local comm = addon.Comm
local guild = addon.GuildManagement
local characterData = addon.CharacterData

local MICHA = "231797826022146048"
local OTHER = "331797826022146049"

-- ============================================================================
-- Simulated guild: every player owns a database, messages reach everybody (the sender included)
-- ============================================================================

local nodes = {}
local current = nil
local wire = {}
local timers = {}
local sentTypes = {}

-- Sync and channel are singletons, so the state of the simulated player is swapped in and out.
local NODE_FIELDS = {
    { sync, "offers" }, { sync, "expectedProvider" }, { sync, "received" },
    { comm, "outbox" }, { comm, "pumping" },
}

local function useNode(name)
    helpers.playerName = name
    if current == name then
        return
    end
    if current then
        local saved = nodes[current]
        saved.db = _G.SDIT_CharacterDB
        for _, field in ipairs(NODE_FIELDS) do
            saved[field[2]] = field[1][field[2]]
        end
    end
    current = name
    _G.SDIT_CharacterDB = nodes[name].db
    for _, field in ipairs(NODE_FIELDS) do
        field[1][field[2]] = nodes[name][field[2]]
    end
end

local function addNode(name)
    nodes[name] = { outbox = {}, pumping = false }
    useNode(name)
end

-- Delivers all messages first; timers (answer windows, send gaps) fire once the channel is quiet.
local function deliver()
    local steps = 0
    while #wire > 0 or #timers > 0 do
        steps = steps + 1
        Assert(steps < 2000, "message loop")
        if #wire > 0 then
            local packet = table.remove(wire, 1)
            local names = {}
            for name in pairs(nodes) do
                names[#names + 1] = name
            end
            table.sort(names)
            for _, name in ipairs(names) do
                useNode(name)
                sync:HandleMessage("SDIT", packet.message, packet.channel, packet.from .. "-Realm")
            end
        else
            table.remove(timers, 1)()
        end
    end
end

local function reset()
    helpers.reset()
    nodes, current, wire, timers, sentTypes = {}, nil, {}, {}, {}
    _G.SDIT_CharacterDB = nil
    -- The acting player is an officer; the others see Alice as one in the roster (rank 1)
    _G.C_GuildInfo.IsGuildOfficer = function() return true end
    helpers.setGuildRoster({ { name = "Alice", online = true } })
    _G.C_Timer = {
        After = function(_, callback)
            local owner = current
            timers[#timers + 1] = function()
                useNode(owner)
                callback()
            end
        end,
    }
    _G.C_ChatInfo = {
        RegisterAddonMessagePrefix = function() return true end,
        SendAddonMessage = function(prefix, message, channel)
            Assert(#message <= 255, "message too long: " .. #message)
            wire[#wire + 1] = { prefix = prefix, message = message, channel = channel, from = helpers.playerName }
            sentTypes[#sentTypes + 1] = message:match("^(DB%a)")
            return true
        end,
    }
end

local function CountSent(messageType)
    local count = 0
    for _, sent in ipairs(sentTypes) do
        if sent == messageType then
            count = count + 1
        end
    end
    return count
end

local function ImportInto(name, mappings)
    useNode(name)
    return database:ImportMappings(mappings)
end

local function Characters(name, discordId)
    useNode(name)
    local names = {}
    for _, entry in ipairs(database:GetCharacters(discordId)) do
        names[#names + 1] = entry.char .. ":" .. entry.status
    end
    return table.concat(names, ",")
end

-- ============================================================================
-- Database
-- ============================================================================

TestRunner:Describe("CharacterDatabase", function(it, suite)
    suite.beforeEach = function()
        reset()
        addNode("Alice")
    end

    it("imports assignments as confirmed and raises the version once", function()
        local result = database:ImportMappings({
            [MICHA] = { discordName = "Baturios | Micha", characters = { "Baturios Flitzeflink", "Zweitchar" } },
        })

        AssertEqual(result.added, 2)
        AssertEqual(database:GetVersion(), 1)
        AssertEqual(Characters("Alice", MICHA), "Baturios Flitzeflink:confirmed,Zweitchar:confirmed")
        AssertEqual(#database:GetRecordsSince(0), 2)
        AssertEqual(#database:GetRecordsSince(1), 0)
    end)

    it("leaves the version alone when an import changes nothing and updates renamed Discord accounts", function()
        local mapping = { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } }
        database:ImportMappings(mapping)

        local again = database:ImportMappings(mapping)
        AssertEqual(again.unchanged, 1)
        AssertEqual(database:GetVersion(), 1)

        mapping[MICHA].discordName = "Micha neu"
        local renamed = database:ImportMappings(mapping)
        AssertEqual(renamed.updated, 1)
        AssertEqual(database:GetVersion(), 2)
        AssertEqual(database:GetRows()[1].discordName, "Micha neu")
    end)

    it("confirms an unconfirmed assignment through an import", function()
        database:AddUnconfirmed(MICHA, "Micha", "Baturios")
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "baturios" } } })

        AssertEqual(Characters("Alice", MICHA), "Baturios:confirmed")
    end)

    it("skips invalid entries and rejects values that are no mapping", function()
        local result = database:ImportMappings({
            ["123"] = { discordName = "Short id", characters = { "A" } },
            [MICHA] = { discordName = "Micha" },
            [OTHER] = { discordName = "Other", characters = { "Valid" } },
        })

        AssertEqual(result.added, 1)
        AssertEqual(#result.errors, 2)
        AssertNil(database:ImportMappings("text"))
    end)

    it("shares only unknown combinations as unconfirmed", function()
        local record = database:AddUnconfirmed(MICHA, "Micha", "Baturios")

        AssertEqual(record.status, "unconfirmed")
        AssertEqual(record.rev, 1)
        AssertEqual(database:GetVersion(), 1)
        AssertNil(database:AddUnconfirmed(MICHA, "Micha", "BATURIOS"))
        AssertNil(database:AddUnconfirmed("invalid", "Micha", "Other"))
        AssertEqual(database:GetVersion(), 1)
    end)

    it("writes status changes with a single new version", function()
        database:AddUnconfirmed(MICHA, "Micha", "Baturios")
        database:AddUnconfirmed(MICHA, "Micha", "Zweitchar")

        local changed = database:SetStatuses({
            { id = MICHA, char = "Baturios", status = "confirmed" },
            { id = MICHA, char = "Zweitchar", status = "unconfirmed" },
            { id = MICHA, char = "Unknown", status = "confirmed" },
        })

        AssertEqual(changed, 1)
        AssertEqual(database:GetVersion(), 3)
        AssertEqual(#database:GetRecordsSince(2), 1)
        AssertEqual(database:SetStatuses({ { id = MICHA, char = "Baturios", status = "confirmed" } }), 0)
        AssertEqual(database:GetVersion(), 3)
    end)

    it("merges received records by version and never lets a suggestion override an assignment", function()
        database:ApplyRecords({ { id = MICHA, name = "Micha", char = "Baturios", status = "unconfirmed", rev = 2 } })
        database:ApplyRecords({ { id = MICHA, name = "Micha", char = "Baturios", status = "confirmed", rev = 2 } })
        AssertEqual(Characters("Alice", MICHA), "Baturios:confirmed")

        database:ApplyRecords({ { id = MICHA, name = "Micha", char = "Baturios", status = "unconfirmed", rev = 1 } })
        AssertEqual(Characters("Alice", MICHA), "Baturios:confirmed")

        database:ApplyRecords({ { id = MICHA, name = "Micha", char = "Baturios", status = "unconfirmed", rev = 3 } })
        AssertEqual(Characters("Alice", MICHA), "Baturios:unconfirmed")

        database:ApplyRecords({ { id = MICHA, name = "Micha", char = "Baturios", status = "confirmed", rev = 9 } }, true)
        AssertEqual(Characters("Alice", MICHA), "Baturios:unconfirmed")
        AssertEqual(database:GetVersion(), 0)
    end)
end)

-- ============================================================================
-- Synchronization
-- ============================================================================

TestRunner:Describe("CharacterSync", function(it, suite)
    suite.beforeEach = function()
        reset()
        addNode("Alice")
        addNode("Bob")
        addNode("Carol")
    end

    it("catches up on login with the changes of the newest database", function()
        ImportInto("Alice", {
            [MICHA] = { discordName = "Micha", characters = { "Baturios" } },
            [OTHER] = { discordName = "Other", characters = { "Zweitchar" } },
        })
        ImportInto("Bob", { [OTHER] = { discordName = "Other", characters = { "Zweitchar" } } })

        useNode("Carol")
        AssertTrue(sync:RequestSync())
        deliver()

        useNode("Carol")
        AssertEqual(database:GetVersion(), 1)
        AssertEqual(Characters("Carol", MICHA), "Baturios:confirmed")
        AssertEqual(Characters("Carol", OTHER), "Zweitchar:confirmed")
    end)

    it("stays quiet when nobody has a newer database", function()
        ImportInto("Alice", { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } })
        ImportInto("Bob", { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } })

        useNode("Bob")
        sync:RequestSync()
        deliver()

        AssertEqual(CountSent("DBQ"), 1)
        AssertEqual(CountSent("DBV"), 0)
        AssertEqual(CountSent("DBR"), 0)
    end)

    it("transfers a large difference in several messages", function()
        local mapping = {}
        for index = 1, 60 do
            mapping["1000000000000" .. string.format("%05d", index)] = {
                discordName = "Player " .. index,
                characters = { "Character" .. index },
            }
        end
        ImportInto("Alice", mapping)

        useNode("Bob")
        sync:RequestSync()
        deliver()

        useNode("Bob")
        AssertEqual(#database:GetRows(), 60)
        AssertEqual(database:GetVersion(), 1)
        Assert(CountSent("DBD") > 1, "expected several data messages")
    end)

    it("tells everybody about an import and lets them fetch the changes", function()
        useNode("Alice")
        local text = '{"' .. MICHA .. '":{"discordName":"Baturios | Micha","characters":["Baturios Flitzeflink"]}}'
        AssertEqual(select(2, guild.ImportMappings(text)), "forbidden", "officers may not import")

        local isLeader = _G.UnitIsGuildLeader
        _G.UnitIsGuildLeader = function() return helpers.playerName == "Alice" end
        local result = guild.ImportMappings(text)
        _G.UnitIsGuildLeader = isLeader
        AssertEqual(result.added, 1)
        deliver()

        AssertEqual(CountSent("DBU"), 1)
        for _, name in ipairs({ "Bob", "Carol" }) do
            AssertEqual(Characters(name, MICHA), "Baturios Flitzeflink:confirmed")
            AssertEqual(database:GetRows()[1].discordName, "Baturios | Micha")
            AssertEqual(database:GetVersion(), 1)
        end
    end)

    it("reports unusable import text", function()
        useNode("Alice")
        local _, reason = guild.ImportMappings("   ")
        AssertEqual(reason, "empty")
        _, reason = guild.ImportMappings("{broken")
        AssertEqual(reason, "invalid_json")
        AssertEqual(#database:GetRows(), 0)
    end)

    it("publishes status changes", function()
        ImportInto("Alice", { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } })
        useNode("Bob")
        sync:RequestSync()
        deliver()

        useNode("Alice")
        local changed = characterData:SetStatuses({ { id = MICHA, char = "Baturios", status = "unconfirmed" } })
        AssertEqual(changed, 1)
        deliver()

        AssertEqual(Characters("Bob", MICHA), "Baturios:unconfirmed")
        AssertEqual(database:GetVersion(), 2)
    end)

    it("refuses imports and status changes of players without officer rank", function()
        ImportInto("Alice", { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } })
        useNode("Alice")
        _G.C_GuildInfo.IsGuildOfficer = function() return false end

        local result, reason = characterData:Import({ [OTHER] = { discordName = "Other", characters = { "Twink" } } })
        AssertFalse(result)
        AssertEqual(reason, "forbidden")
        local changed
        changed, reason = characterData:SetStatuses({ { id = MICHA, char = "Baturios", status = "unconfirmed" } })
        AssertFalse(changed)
        AssertEqual(reason, "forbidden")
        result, reason = guild.ImportMappings('{"' .. OTHER .. '":{"discordName":"Other","characters":["Twink"]}}')
        AssertNil(result)
        AssertEqual(reason, "forbidden")

        AssertEqual(Characters("Alice", MICHA), "Baturios:confirmed")
        AssertEqual(Characters("Alice", OTHER), "")
        AssertEqual(#sentTypes, 0)
    end)

    it("ignores update announcements of senders without officer rank", function()
        useNode("Bob")
        AssertFalse(sync:HandleMessage("SDIT", "DBU:7", "GUILD", "Mallory-Realm"), "unknown sender")

        helpers.setGuildRoster({ { name = "Alice", online = true }, { name = "Mallory", rankIndex = 3, online = true } })
        AssertFalse(sync:HandleMessage("SDIT", "DBU:7", "GUILD", "Mallory-Realm"))
        AssertEqual(CountSent("DBR"), 0)
        AssertTrue(sync:HandleMessage("SDIT", "DBU:7", "GUILD", "Alice-Realm"))
        AssertEqual(CountSent("DBR"), 1)
    end)

    it("keeps the old version while a data chunk is missing", function()
        useNode("Bob")
        sync.expectedProvider = "Alice"
        local function Chunk(index, char)
            return sync:HandleMessage("SDIT",
                "DBD:Bob:" .. index .. "/2:5:" .. MICHA .. ",Micha," .. char .. ",C,5", "GUILD", "Alice-Realm")
        end

        AssertTrue(Chunk(2, "Zweitchar"))
        AssertEqual(database:GetVersion(), 0)
        AssertTrue(Chunk(2, "Zweitchar"))
        AssertEqual(database:GetVersion(), 0)
        AssertTrue(Chunk(1, "Baturios"))
        AssertEqual(database:GetVersion(), 5)
    end)

    it("shares an assignment found while inviting as unconfirmed, unless it is already known", function()
        useNode("Alice")
        AssertTrue(sync:ShareAssignment(MICHA, "Baturios | Micha, \"the: one\"", "Baturios Flitzeflink"))
        deliver()

        for _, name in ipairs({ "Bob", "Carol" }) do
            AssertEqual(Characters(name, MICHA), "Baturios Flitzeflink:unconfirmed")
            AssertEqual(database:GetRows()[1].discordName, "Baturios | Micha, \"the: one\"")
            AssertEqual(database:GetVersion(), 1)
        end

        useNode("Alice")
        AssertFalse(sync:ShareAssignment(MICHA, "Baturios | Micha", "Baturios Flitzeflink"))
        deliver()
        AssertEqual(CountSent("DBA"), 1)
    end)

    it("fetches the missing changes when a suggestion skips versions", function()
        ImportInto("Alice", { [OTHER] = { discordName = "Other", characters = { "Zweitchar" } } })
        useNode("Alice")
        sync:ShareAssignment(MICHA, "Micha", "Baturios")
        deliver()

        AssertEqual(Characters("Carol", OTHER), "Zweitchar:confirmed")
        AssertEqual(Characters("Carol", MICHA), "Baturios:unconfirmed")
        AssertEqual(database:GetVersion(), 2)
    end)

    it("does not let a suggestion replace a confirmed assignment", function()
        ImportInto("Bob", { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } })

        useNode("Bob")
        AssertTrue(sync:HandleMessage("SDIT", "DBA:2:" .. MICHA .. ",Micha,Baturios,U,2", "GUILD", "Alice-Realm"))
        AssertEqual(Characters("Bob", MICHA), "Baturios:confirmed")
    end)

    it("accepts bulk data only from the player that was asked for it", function()
        useNode("Bob")
        local record = MICHA .. ",Micha,Baturios,C,5"

        AssertFalse(sync:HandleMessage("SDIT", "DBD:Bob:1/1:5:" .. record, "GUILD", "Mallory-Realm"))
        AssertEqual(#database:GetRows(), 0)

        sync.expectedProvider = "Alice"
        AssertFalse(sync:HandleMessage("SDIT", "DBD:Bob:1/1:5:" .. record, "GUILD", "Mallory-Realm"))
        AssertTrue(sync:HandleMessage("SDIT", "DBD:Bob:1/1:5:" .. record, "GUILD", "Alice-Realm"))
        AssertEqual(database:GetVersion(), 5)
        AssertEqual(Characters("Bob", MICHA), "Baturios:confirmed")
    end)

    it("ignores messages of other channels and its own echo", function()
        useNode("Alice")
        AssertFalse(sync:HandleMessage("SDIT", "DBU:7", "WHISPER", "Bob-Realm"))
        AssertFalse(sync:HandleMessage("SDIT", "DBU:7", "GUILD", "Alice-Realm"))
        AssertFalse(sync:HandleMessage("OTHER", "DBU:7", "GUILD", "Bob-Realm"))
        AssertEqual(CountSent("DBR"), 0)
    end)
end)

-- ============================================================================
-- Dropdown suggestion and invites
-- ============================================================================

TestRunner:Describe("Character suggestions", function(it, suite)
    suite.beforeEach = function()
        reset()
        addNode("Officer")
        helpers.setGuildRoster({
            { name = "Alice", level = 60, online = true },
            { name = "Bob", level = 55, online = true },
            { name = "Carol", level = 60, online = false },
            { name = "Dave", level = 42, online = true },
        })
    end

    local function NewDropdown(manager, memberData)
        local dropdown = addon.Dropdown:new(CreateFrame("Frame"), {})
        dropdown:CreateFrame()
        manager:RegisterDropdown(memberData, dropdown)
        return dropdown
    end

    it("preselects the confirmed online character of the Discord ID", function()
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "Carol", "Dave" } } })
        database:AddUnconfirmed(MICHA, "Micha", "Alice")
        local manager = addon.MemberSelectionManager:new()
        local member = { discord = { name = "Micha", id = MICHA } }

        local dropdown = NewDropdown(manager, member)

        AssertEqual(manager:GetMemberSelection(member), "Dave")
        AssertEqual(dropdown.buttonText:GetText(), "Dave (42)")
    end)

    it("takes unconfirmed characters into account and never suggests a character twice", function()
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "Dave" } } })
        database:AddUnconfirmed(MICHA, "Micha", "Alice")
        local manager = addon.MemberSelectionManager:new()
        local first = { discord = { name = "Micha", id = MICHA } }
        local second = { discord = { name = "Micha 2", id = MICHA } }

        NewDropdown(manager, first)
        NewDropdown(manager, second)

        AssertEqual(manager:GetMemberSelection(first), "Dave")
        AssertEqual(manager:GetMemberSelection(second), "Alice")
    end)

    it("makes no suggestion without a match among the online characters", function()
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "Carol" } } })
        local manager = addon.MemberSelectionManager:new()
        local member = { discord = { name = "Micha", id = MICHA } }
        local noId = { discord = { name = "Other" } }

        NewDropdown(manager, member)
        NewDropdown(manager, noId)

        AssertNil(manager:GetMemberSelection(member))
        AssertNil(manager:GetMemberSelection(noId))
    end)

    it("suggests a character as soon as it comes online and respects an emptied dropdown", function()
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "Carol" } } })
        local manager = addon.MemberSelectionManager:new()
        local member = { discord = { name = "Micha", id = MICHA } }
        local dropdown = NewDropdown(manager, member)
        AssertNil(manager:GetMemberSelection(member))

        helpers.roster[3].online = true
        manager.guildAPI:UpdateOnlineStatus(true)
        AssertEqual(manager:RefreshAutoSelections(), 1)
        AssertEqual(manager:GetMemberSelection(member), "Carol")

        dropdown:CreateMenu()
        dropdown.menuItems[1].frame.scripts.OnClick()
        AssertNil(manager:GetMemberSelection(member))
        manager:UpdateDropdownOptions(member)
        AssertEqual(manager:RefreshAutoSelections(), 0)
        AssertNil(manager:GetMemberSelection(member))
    end)

    it("shares the character picked for a Discord only member when inviting", function()
        local manager = addon.MemberSelectionManager:new()
        local system = addon.InviteSystem:new(nil, manager)
        local discordOnly = { discord = { name = "Micha", id = MICHA }, role = "DD", status = "active" }
        local withCharacter = { char = "Bob", discord = { name = "Other", id = OTHER }, role = "DD", status = "active" }
        local unpicked = { discord = { name = "Unpicked", id = "431797826022146050" }, role = "DD", status = "active" }
        manager:SetMemberSelection(discordOnly, "Alice")

        system:QueueInvite("Alice", discordOnly)
        system:QueueInvite("Bob", withCharacter)
        system:QueueInvite("Unpicked", unpicked)
        AssertTrue(system:ExecuteInvites())
        deliver()

        AssertEqual(Characters("Officer", MICHA), "Alice:unconfirmed")
        AssertEqual(#database:GetRows(), 1)
        AssertEqual(CountSent("DBA"), 1)

        -- The combination is known now, so inviting again shares nothing
        helpers.setGroup({}, false)
        system:ClearQueue()
        system:QueueInvite("Alice", discordOnly)
        system:ExecuteInvites()
        AssertEqual(CountSent("DBA"), 1)
    end)
end)

-- ============================================================================
-- One database per guild
-- ============================================================================

local function Legacy()
    return {
        version = 3,
        entries = {
            [MICHA] = {
                discordName = "Micha", nameRev = 1,
                chars = { Baturios = { status = "confirmed", rev = 3 } },
            },
            broken = "not an entry",
        },
    }
end

TestRunner:Describe("Character database per guild", function(it, suite)
    suite.beforeEach = function()
        reset()
        addNode("Alice")
        sync:OnGuildChanged()
        _G.SDIT_CharacterDB = Legacy()
    end

    it("gives the former account wide data to the first guild and keeps the source", function()
        AssertEqual(database:GetVersion(), 3)
        AssertEqual(database:GetCharacters(MICHA)[1].char, "Baturios")
        AssertEqual(#database:GetRows(), 1)
        AssertEqual(_G.SDIT_CharacterDB.adoptedBy, "Test Guild-")

        database:SetStatuses({ { id = MICHA, char = "Baturios", status = "unconfirmed" } })

        AssertEqual(_G.SDIT_CharacterDB.version, 3)
        AssertEqual(_G.SDIT_CharacterDB.entries[MICHA].chars.Baturios.status, "confirmed")
        AssertEqual(_G.SDIT_CharacterDB.entries.broken, "not an entry")
    end)

    it("keeps the guilds apart and adopts the former data only once", function()
        database:SetStatuses({ { id = MICHA, char = "Baturios", status = "unconfirmed" } })

        helpers.guildName = "Other Guild"
        AssertEqual(database:GetVersion(), 0)
        AssertEqual(#database:GetRows(), 0)
        database:ImportMappings({ [OTHER] = { discordName = "Other", characters = { "Zweitchar" } } })

        helpers.guildName = "Test Guild"
        AssertEqual(#database:GetRows(), 1)
        AssertEqual(database:GetCharacters(MICHA)[1].status, "unconfirmed")
    end)

    it("neither shows nor stores assignments while the guild is unknown", function()
        helpers.guildName = nil

        AssertEqual(#database:GetRows(), 0)
        AssertNil(database:AddUnconfirmed(OTHER, "Other", "Zweitchar"))
        local requested, reason = sync:RequestSync()
        AssertFalse(requested)
        AssertEqual(reason, "guild_unknown")
        AssertNil(_G.SDIT_CharacterDB.guilds)
        AssertNil(_G.SDIT_CharacterDB.adoptedBy)
    end)

    it("asks for the database once a late loaded guild is known", function()
        helpers.guildName = nil
        sync:OnGuildChanged()
        sync.loginSyncDue = true
        sync.expectedProvider = "Bob"

        helpers.guildName = "Test Guild"
        sync:OnGuildChanged()

        AssertNil(sync.expectedProvider)
        AssertEqual(CountSent("DBQ"), 1)
        sync:OnGuildChanged()
        AssertEqual(CountSent("DBQ"), 1)
        sync.loginSyncDue = nil
    end)
end)

TestRunner:Run()
