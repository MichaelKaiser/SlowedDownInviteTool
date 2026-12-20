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
require("src.core.guild_notes")
require("src.core.character_sync")

local database = addon.CharacterDatabase
local sync = addon.CharacterSync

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
local realGuildNotesSync = addon.GuildNotes.Sync

-- The sync module is a singleton, so the state of the simulated player is swapped in and out.
local SYNC_FIELDS = { "outbox", "pumping", "offers", "expectedProvider" }

local function useNode(name)
    helpers.playerName = name
    if current == name then
        return
    end
    if current then
        local saved = nodes[current]
        saved.db = _G.SDIT_CharacterDB
        for _, field in ipairs(SYNC_FIELDS) do
            saved[field] = sync[field]
        end
    end
    current = name
    _G.SDIT_CharacterDB = nodes[name].db
    for _, field in ipairs(SYNC_FIELDS) do
        sync[field] = nodes[name][field]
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
    _G.CanEditPublicNote, _G.CanEditOfficerNote = nil, nil
    addon.GuildNotes.Sync = function() return { updated = 0, skipped = 0 } end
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
        local result = sync:ImportMappings('{"' .. MICHA .. '":{"discordName":"Baturios | Micha","characters":["Baturios Flitzeflink"]}}')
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
        local _, reason = sync:ImportMappings("   ")
        AssertEqual(reason, "empty")
        _, reason = sync:ImportMappings("{broken")
        AssertEqual(reason, "invalid_json")
        AssertEqual(#database:GetRows(), 0)
    end)

    it("publishes status changes", function()
        ImportInto("Alice", { [MICHA] = { discordName = "Micha", characters = { "Baturios" } } })
        useNode("Bob")
        sync:RequestSync()
        deliver()

        useNode("Alice")
        local result = sync:ApplyStatusChanges({ { id = MICHA, char = "Baturios", status = "unconfirmed" } })
        AssertEqual(result.changed, 1)
        deliver()

        AssertEqual(Characters("Bob", MICHA), "Baturios:unconfirmed")
        AssertEqual(database:GetVersion(), 2)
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
-- Guild notes
-- ============================================================================

TestRunner:Describe("GuildNotes", function(it, suite)
    local originals = {}

    suite.beforeEach = function()
        reset()
        addNode("Alice")
        for _, name in ipairs({ "GetGuildRosterInfo", "GetNumGuildMembers", "CanEditPublicNote",
            "CanEditOfficerNote", "GuildRosterSetPublicNote", "GuildRosterSetOfficerNote" }) do
            originals[name] = _G[name]
        end
    end

    suite.afterEach = function()
        for name, value in pairs(originals) do
            _G[name] = value
        end
    end

    it("appends the tag to the end of a note", function()
        local AppendTag = addon.GuildNotes.AppendTag
        AssertEqual(AppendTag("", "[DC:Micha]"), "[DC:Micha]")
        AssertEqual(AppendTag("Tank", "[DC:Micha]"), "Tank [DC:Micha]")
        AssertEqual(AppendTag("Tank [DC:Micha]", "[DC:Micha]"), "Tank [DC:Micha]")
        AssertEqual(AppendTag("Tank [DC:Old]", "[DC:Micha]"), "Tank [DC:Micha]")
        local updated, reason = AppendTag("A note that is rather long", "[DC:Micha]")
        AssertNil(updated)
        AssertEqual(reason, "too_long")
    end)

    it("tags the notes of confirmed characters that the officer may edit", function()
        local roster = {
            { name = "Alice", note = "Tank", offnote = "" },
            { name = "Bob", note = "A note that is rather long", offnote = "Raid" },
            { name = "Carol", note = "", offnote = "" },
        }
        _G.GetNumGuildMembers = function() return #roster, #roster end
        _G.GetGuildRosterInfo = function(index)
            local member = roster[index]
            return member and (member.name .. "-TestRealm"), "Member", 1, 60, "Warrior", "Orgrimmar",
                member and member.note, member and member.offnote, true, 0, "WARRIOR", 0, 0, false
        end
        local written = {}
        _G.CanEditPublicNote = function() return true end
        _G.CanEditOfficerNote = function() return true end
        _G.GuildRosterSetPublicNote = function(index, text) written["public" .. index] = text end
        _G.GuildRosterSetOfficerNote = function(index, text) written["officer" .. index] = text end

        useNode("Alice")
        database:ImportMappings({
            [MICHA] = { discordName = "Micha", characters = { "Alice", "Bob" } },
        })
        database:AddUnconfirmed(OTHER, "Other", "Carol")

        local summary = realGuildNotesSync(addon.GuildNotes)

        AssertEqual(written.public1, "Tank [DC:Micha]")
        AssertEqual(written.officer1, "[DC:" .. MICHA .. "]")
        AssertNil(written.public2)
        AssertEqual(written.officer2, "Raid [DC:" .. MICHA .. "]")
        AssertNil(written.public3)
        AssertNil(written.officer3)
        AssertEqual(summary.updated, 3)
        AssertEqual(summary.skipped, 1)
    end)

    it("never calls the protected C_GuildInfo.SetNote and reports that notes cannot be edited", function()
        local previousGuildInfo = _G.C_GuildInfo
        local calls = 0
        _G.GuildRosterSetPublicNote, _G.GuildRosterSetOfficerNote = nil, nil
        _G.C_GuildInfo = { SetNote = function() calls = calls + 1 end }
        _G.GetNumGuildMembers = function() return 1, 1 end
        _G.GetGuildRosterInfo = function()
            return "Alice-TestRealm", "Member", 1, 60, "Warrior", "Orgrimmar", "", "", true, 0, "WARRIOR", 0, 0, false, false, 0, "Player-1"
        end
        _G.CanEditPublicNote = function() return true end
        _G.CanEditOfficerNote = function() return true end

        useNode("Alice")
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "Alice" } } })
        local summary = realGuildNotesSync(addon.GuildNotes)
        _G.C_GuildInfo = previousGuildInfo

        AssertEqual(calls, 0)
        AssertTrue(summary.unsupported)
        AssertEqual(summary.updated, 0)
    end)

    it("leaves notes alone without edit permission", function()
        _G.GetNumGuildMembers = function() return 1, 1 end
        _G.GetGuildRosterInfo = function()
            return "Alice-TestRealm", "Member", 1, 60, "Warrior", "Orgrimmar", "", "", true, 0, "WARRIOR", 0, 0, false
        end
        local calls = 0
        _G.CanEditPublicNote = function() return false end
        _G.CanEditOfficerNote = function() return false end
        _G.GuildRosterSetPublicNote = function() calls = calls + 1 end
        _G.GuildRosterSetOfficerNote = function() calls = calls + 1 end

        useNode("Alice")
        database:ImportMappings({ [MICHA] = { discordName = "Micha", characters = { "Alice" } } })
        local summary = realGuildNotesSync(addon.GuildNotes)

        AssertEqual(calls, 0)
        AssertEqual(summary.updated, 0)
        AssertEqual(summary.skipped, 2)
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

TestRunner:Run()
