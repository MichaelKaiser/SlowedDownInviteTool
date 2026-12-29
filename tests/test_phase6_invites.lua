-- SlowedDownInviteTool - Phase 6 Tests
-- Checkbox, PartyGroupAPI, InviteSystem, FeedbackDisplay

local helpers = require("tests.phase56_helpers")
local framework = require("tests.test_framework")

local addon = helpers.addon
local TestRunner = framework.TestRunner
local AssertEqual = framework.AssertEqual
local AssertNil = framework.AssertNil
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

local function Names(list)
    return table.concat(list, ",")
end

local function FailedNames(failed)
    local names = {}
    for _, entry in ipairs(failed) do
        table.insert(names, entry.name .. ":" .. entry.reason)
    end
    return table.concat(names, ",")
end

-- ============================================================================
-- Checkbox
-- ============================================================================

TestRunner:Describe("Checkbox", function(it, suite)
    suite.beforeEach = helpers.reset

    local Checkbox
    local function NewCheckbox()
        Checkbox = addon.Checkbox
        return Checkbox:new(CreateFrame("Frame"), 0, 0, 20)
    end

    it("is checked by default", function()
        local checkbox = NewCheckbox()

        AssertNotNil(checkbox.frame)
        AssertEqual(checkbox:GetState(), Checkbox.STATE_CHECKED)
        AssertTrue(checkbox:IsChecked())
        AssertTrue(checkbox.checkTexture:IsShown())
    end)

    it("toggles between checked and unchecked", function()
        local checkbox = NewCheckbox()

        checkbox:Toggle()
        AssertEqual(checkbox:GetState(), Checkbox.STATE_UNCHECKED)
        AssertFalse(checkbox.checkTexture:IsShown())

        checkbox:Toggle()
        AssertEqual(checkbox:GetState(), Checkbox.STATE_CHECKED)
    end)

    it("sets the state directly and rejects invalid states", function()
        local checkbox = NewCheckbox()

        AssertTrue(checkbox:SetState(Checkbox.STATE_CHECKED_NOCLICK))
        AssertEqual(checkbox:GetState(), Checkbox.STATE_CHECKED_NOCLICK)
        AssertFalse(checkbox:SetState(Checkbox.STATE_CHECKED_NOCLICK), "Unchanged state reports no change")
        AssertFalse(checkbox:SetState(7))
        AssertFalse(checkbox:SetState(nil))
        AssertEqual(checkbox:GetState(), Checkbox.STATE_CHECKED_NOCLICK)
    end)

    it("reflects SetChecked in IsChecked", function()
        local checkbox = NewCheckbox()

        checkbox:SetChecked(false)
        AssertFalse(checkbox:IsChecked())

        checkbox:SetChecked(true)
        AssertTrue(checkbox:IsChecked())
    end)

    it("fires the callback when clicked", function()
        local checkbox = NewCheckbox()
        local reported

        checkbox.onStateChanged = function(state) reported = state end
        checkbox.frame.scripts.OnClick()

        AssertEqual(reported, Checkbox.STATE_UNCHECKED)
        AssertFalse(checkbox:IsChecked())
    end)

    it("shows a green non-clickable check for members already in the group", function()
        local checkbox = NewCheckbox()
        local clicked = false
        checkbox.onStateChanged = function() clicked = true end

        checkbox:SetAlreadyInGroup()
        checkbox.frame.scripts.OnClick()
        checkbox:Toggle()

        AssertEqual(checkbox:GetState(), Checkbox.STATE_CHECKED_NOCLICK)
        AssertFalse(checkbox.enabled)
        AssertFalse(checkbox.frame.mouseEnabled, "Mouse input must be disabled")
        AssertFalse(clicked, "Click must be ignored")
        AssertFalse(checkbox:IsChecked(), "In-group members are not invite candidates")
        AssertTrue(checkbox.checkTexture:IsShown())
        AssertEqual(checkbox.checkTexture.vertexColor[2], 1.0)
        AssertEqual(checkbox.checkTexture.vertexColor[1], checkbox.alreadyInGroupColor[1])
    end)

    it("keeps the green border when the mouse leaves an in-group checkbox", function()
        local checkbox = NewCheckbox()
        checkbox:SetAlreadyInGroup()

        checkbox.frame.scripts.OnLeave()

        AssertEqual(checkbox.frame.borderColor[1], checkbox.alreadyInGroupColor[1])
        AssertEqual(checkbox.frame.borderColor[2], checkbox.alreadyInGroupColor[2])
    end)

    it("becomes clickable again when the member left the group", function()
        local checkbox = NewCheckbox()
        checkbox:SetAlreadyInGroup()

        checkbox:SetState(Checkbox.STATE_CHECKED)
        checkbox.frame.scripts.OnClick()

        AssertTrue(checkbox.enabled)
        AssertTrue(checkbox.frame.mouseEnabled)
        AssertEqual(checkbox:GetState(), Checkbox.STATE_UNCHECKED)
        AssertEqual(checkbox.frame.borderColor[1], checkbox.borderColor[1], "Border is reset to the normal color")
    end)
end)

-- ============================================================================
-- PartyGroupAPI
-- ============================================================================

TestRunner:Describe("PartyGroupAPI", function(it, suite)
    suite.beforeEach = helpers.reset

    it("starts outside of any group", function()
        local api = addon.PartyGroupAPI:new()

        AssertFalse(api:IsInRaid())
        AssertFalse(api:IsInParty())
        AssertEqual(api:GetGroupSize(), 0)
        AssertEqual(api:GetMaxGroupSize(), 10)
        AssertTrue(api:CanAddMore())
        AssertFalse(api:IsCharacterInGroup("TestChar"))
    end)

    it("detects party members", function()
        helpers.setGroup({ "Alice", "Bob" }, false)
        local api = addon.PartyGroupAPI:new()

        AssertTrue(api:IsInParty())
        AssertEqual(api:GetGroupSize(), 3)
        AssertTrue(api:IsCharacterInGroup("Alice"))
        AssertTrue(api:IsCharacterInGroup("Bob"))
        AssertTrue(api:IsCharacterInGroup("TestPlayer"))
        AssertFalse(api:IsCharacterInGroup("Carol"))
        AssertEqual(#api:GetGroupMembers(), 3)
    end)

    it("recognizes two-part character names regardless of case", function()
        helpers.setGroup({ "Al Tsahir" }, false)
        local api = addon.PartyGroupAPI:new()

        AssertTrue(api:IsCharacterInGroup("Al Tsahir"))
        AssertTrue(api:IsCharacterInGroup("al tsahir"))
        AssertFalse(api:IsCharacterInGroup("Al"))
        AssertFalse(api:IsCharacterInGroup("Tsahir"))
    end)

    it("knows guild members of the party by their full name", function()
        helpers.setGroup({ "Al" }, false)
        local previous = { _G.UnitGUID, _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo }
        _G.UnitGUID = function(unit) return unit == "party1" and "guid-al" or nil end
        _G.IsInGuild = function() return true end
        _G.GetNumGuildMembers = function() return 1 end
        _G.GetGuildRosterInfo = function()
            return "Al Tsahir-Realm", "Rank", 1, 60, "Mage", "Zone", "", "", true, 0, "MAGE",
                0, 0, false, false, 0, "guid-al"
        end

        local api = addon.PartyGroupAPI:new()
        _G.UnitGUID, _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo = unpack(previous, 1, 4)

        AssertTrue(api:IsCharacterInGroup("Al Tsahir"))
    end)

    it("detects raid members and strips realm names", function()
        helpers.setGroup({ "Alice", "Bob" }, true)
        local api = addon.PartyGroupAPI:new()

        AssertTrue(api:IsInRaid())
        AssertFalse(api:IsInParty())
        AssertEqual(api:GetGroupSize(), 3)
        AssertTrue(api:IsCharacterInGroup("Alice"))
        AssertNotNil(api:GetCharacterInGroup("Bob"))
    end)

    it("uses the instance size as raid limit when inside an instance", function()
        helpers.setGroup({ "Alice" }, true)
        helpers.instanceMaxPlayers = 40

        AssertEqual(addon.PartyGroupAPI:new():GetMaxGroupSize(), 40)
    end)

    it("derives the raid limit from the member count outside of instances", function()
        local others = {}
        for i = 1, 14 do
            others[i] = "Member" .. i
        end
        helpers.setGroup(others, true)

        local api = addon.PartyGroupAPI:new()

        AssertEqual(api:GetMaxGroupSize(), 20)
        AssertTrue(api:CanAddMore())
    end)

    it("invites a player and remembers the pending invite", function()
        local api = addon.PartyGroupAPI:new()

        local success, reason = api:InvitePlayer("Alice")

        AssertTrue(success)
        AssertNil(reason)
        AssertEqual(Names(helpers.invited), "Alice")
        AssertTrue(api:IsCharacterInvited("Alice"))
    end)

    it("invites into a raid", function()
        helpers.setGroup({ "Alice" }, true)
        local api = addon.PartyGroupAPI:new()

        AssertTrue(api:InvitePlayer("Bob"))
        AssertEqual(Names(helpers.invited), "Bob")
    end)

    it("refuses empty names, members in the group and duplicate invites", function()
        helpers.setGroup({ "Alice" }, false)
        local api = addon.PartyGroupAPI:new()

        local success, reason = api:InvitePlayer("")
        AssertFalse(success)
        AssertEqual(reason, "empty_name")

        success, reason = api:InvitePlayer("Alice")
        AssertFalse(success)
        AssertEqual(reason, "already_in_group")

        AssertTrue(api:InvitePlayer("Bob"))
        success, reason = api:InvitePlayer("Bob")
        AssertFalse(success)
        AssertEqual(reason, "already_invited")
        AssertEqual(#helpers.invited, 1)
    end)

    it("allows inviting again after the invite expired", function()
        local api = addon.PartyGroupAPI:new()
        api:InvitePlayer("Alice")

        helpers.now = helpers.now + 61

        AssertFalse(api:IsCharacterInvited("Alice"))
        AssertTrue(api:InvitePlayer("Alice"))
    end)

    it("forgets pending invites once the player joined", function()
        local api = addon.PartyGroupAPI:new()
        api:InvitePlayer("Alice")

        helpers.setGroup({ "Alice" }, false)
        api:RefreshGroupStatus()

        AssertFalse(api:IsCharacterInvited("Alice"))
        AssertTrue(api:IsCharacterInGroup("Alice"))
    end)

    it("refuses invites when the group is full", function()
        helpers.setGroup({ "A", "B", "C", "D", "E", "F", "G", "H", "I" }, true)
        helpers.instanceMaxPlayers = 10
        local api = addon.PartyGroupAPI:new()

        AssertFalse(api:CanAddMore())
        local success, reason = api:InvitePlayer("Alice")

        AssertFalse(success)
        AssertEqual(reason, "group_full")
        AssertEqual(#helpers.invited, 0)
    end)

    it("counts pending invites against the free slots", function()
        helpers.setGroup({ "A", "B", "C", "D", "E", "F", "G", "H" }, true)
        helpers.instanceMaxPlayers = 10
        local api = addon.PartyGroupAPI:new()

        AssertEqual(api:GetFreeSlots(), 1)
        AssertTrue(api:InvitePlayer("Alice"))
        AssertEqual(api:GetFreeSlots(), 0)
        local success, reason = api:InvitePlayer("Bob")

        AssertFalse(success)
        AssertEqual(reason, "group_full")
    end)

    it("invites multiple players and reports failures", function()
        helpers.setGroup({ "Alice" }, false)
        local api = addon.PartyGroupAPI:new()

        local results = api:InviteMultiple({ "Alice", "Bob", "Carol" })

        AssertEqual(Names(results.success), "Bob,Carol")
        AssertEqual(FailedNames(results.failed), "Alice:already_in_group")
        AssertEqual(#api:InviteMultiple({}).success, 0)
    end)

    it("converts a party to a raid", function()
        helpers.setGroup({ "Alice" }, false)
        local api = addon.PartyGroupAPI:new()

        AssertTrue(api:ConvertToRaid())

        AssertEqual(helpers.convertedToRaid, 1)
        AssertTrue(api:IsInRaid())
        AssertFalse(api:ConvertToRaid(), "Already a raid")
        AssertFalse(api:ConvertToParty(), "A raid cannot be turned into a party")
    end)

    it("falls back to the legacy invite function without C_PartyInfo", function()
        local original = _G.C_PartyInfo
        local legacyInvites = {}
        _G.C_PartyInfo = nil
        _G.InviteUnit = function(name) table.insert(legacyInvites, name) end

        local api = addon.PartyGroupAPI:new()
        local success = api:InvitePlayer("Alice")

        _G.C_PartyInfo = original
        _G.InviteUnit = nil
        AssertTrue(success)
        AssertEqual(Names(legacyInvites), "Alice")
    end)

    it("reports group changes to the callback on refresh", function()
        local api = addon.PartyGroupAPI:new()
        local reported

        api.onGroupStatusChanged = function(isRaid, size) reported = { isRaid, size } end
        AssertTrue(api:RefreshGroupStatus())
        AssertNil(reported, "Nothing changed")

        helpers.setGroup({ "Alice", "Bob" }, true)
        api:RefreshGroupStatus()

        AssertEqual(reported[1], true)
        AssertEqual(reported[2], 3)
    end)

    it("calculates the available slots", function()
        helpers.setGroup({ "Alice" }, false)
        local api = addon.PartyGroupAPI:new()

        AssertEqual(api:GetAvailableSlots(), 8)
        AssertTrue(api:CanInviteMore(8))
        AssertFalse(api:CanInviteMore(9))
    end)

    it("only accepts raid difficulties of 10, 20 and 40", function()
        helpers.setGroup({ "Alice" }, true)
        local api = addon.PartyGroupAPI:new()

        AssertTrue(api:SetRaidDifficulty(20))
        AssertFalse(api:SetRaidDifficulty(25))
        AssertFalse(api:SetRaidDifficulty(nil))
    end)
end)

-- ============================================================================
-- InviteSystem
-- ============================================================================

TestRunner:Describe("InviteSystem", function(it, suite)
    suite.beforeEach = helpers.reset

    it("initializes with its own dependencies", function()
        local system = addon.InviteSystem:new()

        AssertNotNil(system.partyGroupAPI)
        AssertNotNil(system.memberSelection.ResolveFinalCharacterName)
        AssertNotNil(system.memberSelection.memberSelections, "Needs a manager instance, not the class")
        AssertFalse(system:IsInviting())
    end)

    it("queues characters and rejects duplicates and empty names", function()
        local system = addon.InviteSystem:new()

        AssertTrue(system:QueueInvite("TestChar1"))
        AssertTrue(system:QueueInvite("TestChar2"))
        AssertFalse(system:QueueInvite("TestChar1"))
        AssertFalse(system:QueueInvite(""))
        AssertEqual(system:GetQueueSize(), 2)
    end)

    it("queues multiple characters", function()
        local system = addon.InviteSystem:new()

        AssertEqual(system:QueueMultiple({ "A", "B", "A" }), 2)
        AssertFalse(system:QueueMultiple({}))
    end)

    it("clears the queue", function()
        local system = addon.InviteSystem:new()
        system:QueueMultiple({ "A", "B" })

        system:ClearQueue()

        AssertEqual(system:GetQueueSize(), 0)
    end)

    it("summarizes its status", function()
        local system = addon.InviteSystem:new()
        system:QueueInvite("TestChar1")

        local summary = system:GetStatusSummary()

        AssertEqual(summary.queued, 1)
        AssertFalse(summary.isInviting)
        AssertEqual(summary.lastSuccess, 0)
        AssertEqual(summary.lastFailed, 0)
    end)

    it("starts without feedback messages", function()
        AssertEqual(#addon.InviteSystem:new():GetFeedbackMessages(), 0)
    end)

    it("refuses to execute an empty queue", function()
        local system = addon.InviteSystem:new()

        local success, reason = system:ExecuteInvites()

        AssertFalse(success)
        AssertEqual(reason, "empty_queue")
    end)

    it("executes the queue, reports results and generates feedback", function()
        local system = addon.InviteSystem:new()
        local started, completed
        system.onInviteStart = function(count) started = count end
        system.onInviteComplete = function(results) completed = results end
        system:QueueMultiple({ "Alice", "Bob" })

        local success, results, invalid = system:ExecuteInvites()

        AssertTrue(success)
        AssertEqual(Names(results.success), "Alice,Bob")
        AssertEqual(#invalid, 0)
        AssertEqual(Names(helpers.invited), "Alice,Bob")
        AssertEqual(started, 2)
        AssertEqual(completed, results)
        AssertEqual(system:GetSuccessCount(), 2)
        AssertEqual(system:GetFailedCount(), 0)
        AssertFalse(system:IsInviting())

        local feedback = system:GetFeedbackMessages()
        AssertEqual(#feedback, 2)
        AssertEqual(feedback[1].type, "success")
    end)

    it("skips members that are already in the group and reports them", function()
        helpers.setGroup({ "Alice" }, false)
        local system = addon.InviteSystem:new()
        system:QueueMultiple({ "Alice", "Bob" })

        local success, results, invalid = system:ExecuteInvites()

        AssertTrue(success)
        AssertEqual(Names(helpers.invited), "Bob")
        AssertEqual(invalid[1].name, "Alice")
        AssertEqual(invalid[1].reason, "already_in_group")
        local feedback = system:GetFeedbackMessages()
        AssertEqual(feedback[#feedback].type, "warning")
    end)

    it("fails with feedback when nobody can be invited", function()
        helpers.setGroup({ "Alice" }, false)
        local system = addon.InviteSystem:new()
        system:QueueInvite("Alice")

        local success, reason, invalid = system:ExecuteInvites()

        AssertFalse(success)
        AssertEqual(reason, "validation_failed")
        AssertEqual(#invalid, 1)
        AssertEqual(#helpers.invited, 0)
        AssertEqual(#system:GetFeedbackMessages(), 1)
    end)

    it("does not invite more players than there are free slots", function()
        helpers.setGroup({ "A", "B", "C", "D", "E", "F", "G", "H" }, true)
        helpers.instanceMaxPlayers = 10
        local system = addon.InviteSystem:new()
        system:QueueMultiple({ "Alice", "Bob", "Carol" })

        local success, results, invalid = system:ExecuteInvites()

        AssertTrue(success)
        AssertEqual(Names(helpers.invited), "Alice")
        AssertEqual(#invalid, 2)
        AssertEqual(invalid[1].reason, "group_full")
    end)

    it("reports API failures as error feedback", function()
        local system = addon.InviteSystem:new()
        system:QueueInvite("Alice")
        system.partyGroupAPI.invitedMembers.Alice = helpers.now

        local success, results = system:ExecuteInvites()

        AssertTrue(success)
        AssertEqual(FailedNames(results.failed), "Alice:already_invited")
        AssertEqual(system:GetFeedbackMessages()[1].type, "error")
    end)

    it("notifies the feedback callback", function()
        local system = addon.InviteSystem:new()
        local received
        system.onInviteFeedback = function(messages) received = messages end
        system:QueueInvite("Alice")

        system:ExecuteInvites()

        AssertEqual(#received, 1)
    end)

    it("returns false when there are no checked members", function()
        local system = addon.InviteSystem:new()
        local container = { GetCheckedMembers = function() return {} end }

        local success, reason = system:QueueCheckedMembers(container)

        AssertFalse(success)
        AssertEqual(reason, "no_checked_members")
        AssertFalse(system:QueueCheckedMembers(nil))
    end)

    it("queues checked members using the resolved character name", function()
        local system = addon.InviteSystem:new()
        local selected = { char = "Wrong", discord = { name = "Disc1" } }
        local withChar = { char = "Bob", discord = { name = "Disc2" } }
        local discordOnly = { discord = { name = "Disc3" } }
        local unresolvable = {}
        system.memberSelection:SetMemberSelection(selected, "Alice")
        local container = {
            GetCheckedMembers = function() return { selected, withChar, discordOnly, unresolvable } end,
        }

        local success, count = system:QueueCheckedMembers(container)

        AssertTrue(success)
        AssertEqual(count, 3)
        AssertEqual(system.inviteQueue[1].characterName, "Alice")
        AssertEqual(system.inviteQueue[2].characterName, "Bob")
        AssertEqual(system.inviteQueue[3].characterName, "Disc3")
    end)

    it("shares the passed-in APIs", function()
        local groupAPI = addon.PartyGroupAPI:new()
        local manager = addon.MemberSelectionManager:new(groupAPI)
        local system = addon.InviteSystem:new(groupAPI, manager)

        AssertEqual(system.partyGroupAPI, groupAPI)
        AssertEqual(system.memberSelection, manager)
    end)
end)

-- ============================================================================
-- Main window raid conversion prompt
-- ============================================================================

TestRunner:Describe("Invite list raid conversion", function(it, suite)
    local MainWindow = require("src.modules.invite.main_window")
    local oldDialogs, oldShow, oldTimer, oldEvents, oldYes, oldNo
    local shown, timer, listeners

    suite.beforeEach = function()
        helpers.reset()
        oldDialogs, oldShow, oldTimer, oldEvents = _G.StaticPopupDialogs, _G.StaticPopup_Show, _G.C_Timer, addon.events
        oldYes, oldNo = _G.YES, _G.NO
        _G.YES, _G.NO = "Yes", "No"
        _G.StaticPopupDialogs = {}
        shown, timer, listeners = nil, nil, {}
        _G.StaticPopup_Show = function(name, _, _, data)
            shown = { dialog = StaticPopupDialogs[name], data = data }
            return shown
        end
        _G.C_Timer = { After = function(_, callback) timer = callback end }
        addon.events = { Register = function(_, _, name, callback) listeners[name] = callback end }
    end
    suite.afterEach = function()
        _G.StaticPopupDialogs, _G.StaticPopup_Show, _G.C_Timer, addon.events = oldDialogs, oldShow, oldTimer, oldEvents
        _G.YES, _G.NO = oldYes, oldNo
    end

    local function NewWindow(count)
        local members = {}
        for i = 1, count do
            members[i] = { char = "Player" .. i }
        end
        local api = addon.PartyGroupAPI:new()
        local selection = { ResolveFinalCharacterName = function(_, member) return member.char end }
        local window = MainWindow:new()
        window.inviteSystem = addon.InviteSystem:new(api, selection)
        window.tableContainer = {
            GetMemberCount = function() return count end,
            GetCheckedMembers = function() return members end,
            RefreshMemberStatuses = function() end,
        }
        window.frame = CreateFrame("Frame")
        window:RegisterTableEventListeners()
        return window
    end

    it("prompts based on all displayed members and invites on decline", function()
        helpers.setGroup({ "Other" }, false)
        local window = NewWindow(6)
        window.tableContainer.GetCheckedMembers = function() return { { char = "Player1" } } end

        AssertTrue(window:OnInviteClick())
        AssertNotNil(shown)
        AssertEqual(#helpers.invited, 0)
        AssertFalse(window:OnInviteClick())
        shown.dialog.OnCancel(nil, shown.data)
        AssertEqual(Names(helpers.invited), "Player1")
        AssertEqual(helpers.convertedToRaid, 0)
    end)

    it("waits for the raid roster before sending the queued invitations", function()
        helpers.setGroup({ "Other" }, false)
        local window = NewWindow(6)
        window:OnInviteClick()
        shown.dialog.OnAccept(nil, shown.data)

        AssertEqual(helpers.convertedToRaid, 1)
        AssertEqual(#helpers.invited, 0)
        AssertFalse(window:OnInviteClick())
        helpers.setGroup({ "Other" }, true)
        listeners.GROUP_CHANGED()
        AssertEqual(#helpers.invited, 6)
        timer()
        AssertEqual(#helpers.invited, 6)
    end)

    it("does not send invitations when conversion is not confirmed", function()
        helpers.setGroup({ "Other" }, false)
        local window = NewWindow(6)
        window:OnInviteClick()
        shown.dialog.OnAccept(nil, shown.data)
        timer()

        AssertEqual(#helpers.invited, 0)
        AssertNil(window.pendingRaidConversion)
        AssertTrue(window:OnInviteClick())
    end)

    it("invites without converting if the group becomes a raid while the prompt is open", function()
        helpers.setGroup({ "Other" }, false)
        local window = NewWindow(6)
        window:OnInviteClick()
        helpers.setGroup({ "Other" }, true)
        shown.dialog.OnAccept(nil, shown.data)

        AssertEqual(helpers.convertedToRaid, 0)
        AssertEqual(#helpers.invited, 6)
    end)

    it("does not prompt for five members or an existing raid", function()
        helpers.setGroup({ "Other" }, false)
        NewWindow(5):OnInviteClick()
        AssertNil(shown)
        AssertEqual(#helpers.invited, 5)

        helpers.reset()
        helpers.setGroup({ "Other" }, true)
        NewWindow(6):OnInviteClick()
        AssertNil(shown)
        AssertEqual(#helpers.invited, 6)
    end)

    it("invites while solo and asks on the next click after a member joins", function()
        local window = NewWindow(6)
        window:OnInviteClick()
        AssertNil(shown)
        AssertTrue(#helpers.invited > 0)

        helpers.setGroup({ "Other" }, false)
        window:OnInviteClick()
        AssertNotNil(shown)
    end)

    it("reports an unavailable conversion API without inviting", function()
        helpers.setGroup({ "Other" }, false)
        local window = NewWindow(6)
        window:OnInviteClick()
        local original = _G.C_PartyInfo.ConvertToRaid
        _G.C_PartyInfo.ConvertToRaid = nil
        shown.dialog.OnAccept(nil, shown.data)
        _G.C_PartyInfo.ConvertToRaid = original

        AssertNil(window.pendingRaidConversion)
        AssertEqual(#helpers.invited, 0)
    end)

    it("does not invite if the confirmation cannot be displayed", function()
        helpers.setGroup({ "Other" }, false)
        local window = NewWindow(6)
        _G.StaticPopup_Show = function() return nil end

        AssertFalse(window:OnInviteClick())
        AssertNil(window.pendingRaidPrompt)
        AssertEqual(#helpers.invited, 0)
    end)
end)

-- ============================================================================
-- FeedbackDisplay
-- ============================================================================

TestRunner:Describe("FeedbackDisplay", function(it, suite)
    suite.beforeEach = helpers.reset

    local function NewDisplay()
        return addon.FeedbackDisplay:new(CreateFrame("Frame"))
    end

    it("creates a container", function()
        AssertNotNil(NewDisplay().container)
    end)

    it("adds messages", function()
        local display = NewDisplay()

        AssertTrue(display:AddMessage("success", "Test message"))
        AssertFalse(display:AddMessage("success", ""))
        AssertEqual(display:GetMessageCount(), 1)
        AssertEqual(display:GetMessages()[1].text, "Test message")
    end)

    it("falls back to the warning style for unknown types", function()
        local display = NewDisplay()

        display:AddMessage("bogus", "Something")

        AssertEqual(display:GetMessages()[1].type, "warning")
    end)

    it("displays a feedback list and replaces older messages", function()
        local display = NewDisplay()
        display:AddMessage("success", "old")

        display:DisplayFeedback({
            { type = "success", message = "✓ Character1 invited" },
            { type = "error", message = "✗ Character2: Group full" },
        })

        AssertEqual(display:GetMessageCount(), 2)
        AssertEqual(display:GetMessages()[1].text, "✓ Character1 invited")
        AssertFalse(display:DisplayFeedback(nil))
    end)

    it("displays a summary matching the result", function()
        local display = NewDisplay()

        display:DisplaySummary(5, 0, 5)
        AssertEqual(display:GetMessages()[1].type, "success")

        display:DisplaySummary(0, 3, 3)
        AssertEqual(display:GetMessages()[1].type, "error")

        display:DisplaySummary(5, 2, 7)
        AssertEqual(display:GetMessageCount(), 1)
        AssertEqual(display:GetMessages()[1].type, "warning")
    end)

    it("respects the maximum number of messages", function()
        local display = NewDisplay()
        display:SetMaxMessages(3)

        for i = 1, 5 do
            display:AddMessage("success", "Message " .. i)
        end

        AssertEqual(display:GetMessageCount(), 3)
        AssertEqual(display:GetMessages()[1].text, "Message 3", "Oldest messages are dropped first")
    end)

    it("removes messages after they expired", function()
        local display = NewDisplay()
        display:AddMessage("success", "Message")
        local frame = display:GetMessages()[1].frame

        helpers.now = helpers.now + 6
        frame.scripts.OnUpdate(frame, 0.1)

        AssertEqual(display:GetMessageCount(), 0)
        AssertFalse(frame.shown)
    end)

    it("clears all messages", function()
        local display = NewDisplay()
        display:AddMessage("success", "One")
        display:AddMessage("error", "Two")

        display:ClearMessages()

        AssertEqual(display:GetMessageCount(), 0)
    end)

    it("shows and hides its container", function()
        local display = NewDisplay()

        display:Hide()
        AssertFalse(display:IsVisible())
        display:Show()
        AssertTrue(display:IsVisible())
    end)
end)

TestRunner:Run()
