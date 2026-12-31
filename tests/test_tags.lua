-- SlowedDownInviteTool - Tag rights and profession tests
-- Boots the whole addon for several simulated guild members who talk over the addon channel.

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual

local ADDON_NAME = "SlowedDownInviteTool"

helpers.InstallWoWMocks()
UIParent:SetSize(1000, 800)

local createFrame = CreateFrame
_G.CreateFrame = function(...)
    local frame = createFrame(...)
    function frame:CreateTexture() return createFrame("Texture", nil, self) end
    frame.CreateLine = frame.CreateTexture
    function frame:SetShown(shown)
        if shown then self:Show() else self:Hide() end
    end
    function frame:SetAttribute(name, value)
        self.attributes = self.attributes or {}
        self.attributes[name] = value
    end
    return frame
end

local SAVED = { "SDIT_Config", "SDIT_Data", "SDIT_WindowState", "SDIT_CharacterDB", "SDIT_TagDB",
    "SDIT_ProfessionDB" }
local ranks, skills, nodes, current, wire, timers, now

local function UseNode(name)
    if current == name then
        return
    end
    if current and nodes[current] then
        for _, variable in ipairs(SAVED) do
            nodes[current].saved[variable] = _G[variable]
        end
    end
    current = name
    for _, variable in ipairs(SAVED) do
        _G[variable] = nodes[name].saved[variable]
    end
end

_G.UnitName = function() return current and current:match("^%S+") end
_G.UnitGUID = function() return current and "guid-" .. current end
_G.GetRealmName = function() return "Realm" end
_G.IsInGuild = function() return true end
_G.GetGuildInfo = function() return "Guild", "Rank", ranks[current] end
_G.UnitIsGuildLeader = function() return ranks[current] == 0 end
_G.GuildControlGetNumRanks = function() return 4 end
_G.GuildControlGetRankName = function(number)
    return ({ "Master", "Officer", "Alt officer", "Member" })[number]
end
_G.GetNumGuildMembers = function()
    local count = 0
    for _ in pairs(ranks) do count = count + 1 end
    return count, count
end
_G.GetGuildRosterInfo = function(index)
    local names = {}
    for name in pairs(ranks) do names[#names + 1] = name end
    table.sort(names)
    local name = names[index]
    if name then
        return name .. "-Realm", "Rank", ranks[name], 60, "Mage", "Zone", "", "", true, 0, "MAGE",
            0, 0, false, false, 0, "guid-" .. name
    end
end
_G.GetNumGroupMembers = function() return 0 end
_G.IsInRaid = function() return false end
_G.IsInGroup = function() return false end
_G.GetZoneText = function() return "Zone" end
_G.GetRealZoneText = _G.GetZoneText
_G.GetTime = function() return now end
_G.GetServerTime = function() return 1000000 + math.floor(now) end
_G.C_GuildInfo = {
    IsGuildOfficer = function() return ranks[current] <= 1 end,
    GuildRoster = function() end,
}
_G.GetNumSkillLines = function() return #(skills[current] or {}) end
_G.GetSkillLineInfo = function(index)
    local line = skills[current][index]
    return line[1], line[2] == nil, true, line[2], 0, 0, line[3]
end
_G.C_Timer = {
    After = function(delay, callback)
        timers[#timers + 1] = { at = now + delay, owner = current, callback = callback }
    end,
}
_G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(_, message)
        Assert(#message <= 255, "message too long: " .. #message)
        wire[#wire + 1] = { message = message, from = current }
        return true
    end,
}

-- Delivers messages and fires timers until the guild is quiet.
local function Run()
    local steps = 0
    while #wire > 0 or #timers > 0 do
        steps = steps + 1
        Assert(steps < 3000, "message loop")
        if #wire > 0 then
            local packet = table.remove(wire, 1)
            for name, node in pairs(nodes) do
                if node.online then
                    UseNode(name)
                    node.addon.Comm:Dispatch("SDIT", packet.message, "GUILD", packet.from .. "-Realm")
                end
            end
        else
            local nextIndex = 1
            for index, timer in ipairs(timers) do
                if timer.at < timers[nextIndex].at then
                    nextIndex = index
                end
            end
            local timer = table.remove(timers, nextIndex)
            now = math.max(now, timer.at)
            if nodes[timer.owner] and nodes[timer.owner].online then
                UseNode(timer.owner)
                timer.callback()
            end
        end
    end
end

-- Logs a character in; a second login keeps its saved variables.
local function Login(name)
    local previous = nodes[name]
    if current == name then
        for _, variable in ipairs(SAVED) do
            previous.saved[variable] = _G[variable]
        end
        current = nil
    end
    local addon = {}
    nodes[name] = { addon = addon, saved = previous and previous.saved or {}, online = true }
    UseNode(name)

    local firstFrame = #helpers.createdFrames + 1
    helpers.loggedIn = false
    _G.SlashCmdList = {}
    local function Fire(event, ...)
        local last = #helpers.createdFrames
        for index = firstFrame, last do
            local frame = helpers.createdFrames[index]
            if frame.events[event] then
                frame:Fire(event, ...)
            end
        end
    end
    helpers.CapturePrint(function()
        for line in io.lines(ADDON_NAME .. ".toc") do
            local path = line:match("^([^#].-%.lua)%s*$")
            if path then
                assert(loadfile((path:gsub("\\", "/"))))(ADDON_NAME, addon)
            end
        end
        Fire("ADDON_LOADED", ADDON_NAME)
        helpers.loggedIn = true
        Fire("PLAYER_LOGIN")
    end)
    nodes[name].Fire = Fire
    Run()
    UseNode(name)
    return addon
end

local function Logout(name)
    nodes[name].online = false
end

-- A client that learns of its rights after the login is asked to activate the modules
local function AcceptModules(addon)
    local dialog = addon.ModuleAccess.dialog
    Assert(dialog and dialog:IsShown(), "no module offer")
    dialog.activateButton:Click()
end

local function Reset()
    ranks = { Boss = 0, Olga = 1, Timmy = 3, Mia = 3 }
    skills, nodes, current, wire, timers, now = {}, {}, nil, {}, {}, 100
    for _, variable in ipairs(SAVED) do
        _G[variable] = nil
    end
    helpers.InstallLibStub({})
end

local function TagId(addon, name)
    for _, tag in ipairs(addon.TagData:GetTags()) do
        if tag.name == name then
            return tag.id
        end
    end
end

local function Save(addon, name, rights, rankList)
    local perms, rankSet = {}, {}
    for _, right in ipairs(rights) do perms[right] = true end
    for _, rank in ipairs(rankList or {}) do rankSet[rank] = true end
    local saved, id = addon.TagData:SaveTag({ name = name, description = name, perms = perms, ranks = rankSet })
    Assert(saved, tostring(id))
    return id
end

TestRunner:Describe("Tags - rights", function(it, suite)
    suite.beforeEach = Reset

    it("keeps the former rights through the default officer tag until the guild master changes it", function()
        local olga = Login("Olga")
        AssertEqual(olga.Roles:Can("guild.manage"), true)
        AssertEqual(olga.Roles:Can("guild.professions"), true)
        AssertEqual(olga.Roles:Can("guild.meeting"), false)
        AssertEqual(olga.Roles:Can("guild.tags"), false)
        AssertEqual(olga.Roles:Can("tags.manage"), false)
        AssertEqual(olga.Modules:IsActive("tags"), false)

        local timmy = Login("Timmy")
        Assert(timmy.UI:Open("core.settings"))
        AssertEqual(table.concat(timmy.settingsWindow.order, ","), "invite,news")

        local boss = Login("Boss")
        for _, right in ipairs({ "guild.manage", "guild.meeting", "guild.tags", "tags.manage" }) do
            AssertEqual(boss.Roles:Can(right), true, right)
        end
        AssertEqual(boss.Modules:IsActive("tags"), true)

        Assert(boss.TagData:DeleteTag("officer"))
        Run()
        UseNode("Olga")
        AssertEqual(olga.Roles:Can("guild.manage"), false)
        AssertEqual(olga.Modules:IsActive("guild"), false)
    end)

    it("grants rights by guild rank and by hand, and shares both with the guild", function()
        local boss, olga, timmy = Login("Boss"), Login("Olga"), Login("Timmy")

        UseNode("Boss")
        Save(boss, "Helper", { "guild.meeting" }, { 3 })
        Save(boss, "Tagger", { "guild.tags" })
        Assert(boss.TagData:SetCharacterTags("Olga", { [TagId(boss, "Tagger")] = true }))
        Run()

        UseNode("Timmy")
        AssertEqual(timmy.Roles:Can("guild.meeting"), true)
        AssertEqual(timmy.Roles:Can("guild.tags"), false)
        local saved, reason = timmy.TagData:SetCharacterTags("Timmy", { [TagId(timmy, "Tagger")] = true })
        AssertEqual(saved, false)
        AssertEqual(reason, "forbidden")
        AssertEqual(select(2, timmy.TagData:SaveTag({ name = "Mine" })), "forbidden")

        -- A rank rule follows the rank
        ranks.Timmy = 2
        nodes.Timmy.Fire("GUILD_ROSTER_UPDATE")
        AssertEqual(timmy.Roles:Can("guild.meeting"), false)

        UseNode("Olga")
        AssertEqual(olga.Roles:Can("guild.tags"), true)
        Assert(olga.TagData:SetCharacterTags("Timmy", { [TagId(olga, "Helper")] = true }))
        Run()

        UseNode("Timmy")
        AssertEqual(timmy.Roles:Can("guild.meeting"), true)
        UseNode("Boss")
        AssertEqual(boss.Roles:CanSender("Timmy-Realm", "guild.meeting"), true)
        AssertEqual(boss.Roles:CanSender("Mia-Realm", "guild.tags"), false)
    end)

    it("brings players up to date after a login, also through other members", function()
        Login("Timmy")
        Logout("Timmy")

        -- The guild master works alone and logs off
        local boss = Login("Boss")
        Save(boss, "Helper", { "guild.meeting" })
        Run()
        Logout("Boss")

        local mia = Login("Mia")
        AssertEqual(TagId(mia, "Helper"), nil)

        -- Mia knows nothing; the guild master passes the tag on when he returns
        Login("Boss")
        UseNode("Mia")
        Assert(TagId(mia, "Helper"), "change of an offline time not received")

        Logout("Boss")
        local timmy = Login("Timmy")
        Assert(TagId(timmy, "Helper"), "tag not passed on by another member")
    end)

    it("returns records a player holds beyond those of the provider", function()
        local mia = Login("Mia")
        -- Only Mia has this older change; the guild master holds a newer one
        mia.TagDatabase:ApplyRecords({ "C,Timmy," .. GetServerTime() - 100 .. ",officer" })
        Logout("Mia")
        local boss = Login("Boss")
        Save(boss, "Helper", { "guild.meeting" })
        Run()

        Login("Mia")
        UseNode("Boss")
        AssertEqual(boss.TagData:GetCharacterTags("Timmy").officer, true)
        UseNode("Mia")
        Assert(TagId(mia, "Helper"))
    end)

    it("rejects oversized tags and records from the future", function()
        local boss = Login("Boss")
        AssertEqual(select(2, boss.TagData:SaveTag({ name = string.rep("x", 31) })), "invalid_name")
        AssertEqual(select(2, boss.TagData:SaveTag({ name = "officer" })), "duplicate_name")
        AssertEqual(select(2, boss.TagData:SaveTag({ name = "Long", description = string.rep(",", 80) })),
            "too_long")
        AssertEqual(boss.TagDatabase:ApplyRecords({ "T,abc,9999999999,0,Evil,,guild.manage,3" }), 0)
    end)
end)

TestRunner:Describe("Professions", function(it, suite)
    suite.beforeEach = Reset

    it("reports to the players with the right, also when they log in later", function()
        skills.Timmy = { { "Professions" }, { "Alchemy", 150, 225 }, { "Secondary Skills" }, { "Cooking", 40, 75 } }
        local mia = Login("Mia")
        Login("Timmy")
        local olga = Login("Olga")

        local rows = olga.Professions:GetRows()
        AssertEqual(#rows, 2)
        AssertEqual(rows[1].name, "Timmy")
        AssertEqual(rows[1].key, "alchemy")
        AssertEqual(rows[1].skill, 150)
        AssertEqual(rows[2].key, "cooking")

        UseNode("Mia")
        AssertEqual(#mia.Professions:GetRows(), 0)
        AssertEqual(next(mia.Storage:ProfessionStore()), nil)
    end)
end)

TestRunner:Describe("Manage Main/Twinks", function(it, suite)
    suite.beforeEach = Reset

    -- Olga may manage mains; Timmy is a main, Mia and Nils are twinks
    local function Setup()
        ranks.Timmy, ranks.Mia, ranks.Nils = 2, 3, 3
        local boss = Login("Boss")
        local alts = Save(boss, "Alts", { "guild.alts" })
        Assert(boss.TagData:SetCharacterTags("Olga", { [alts] = true }))
        Assert(boss.TagData:SetCharacterTags("Timmy", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Mia", { twink = true }))
        Assert(boss.TagData:SetCharacterTags("Nils", { twink = true }))
        Run()
        local olga = Login("Olga")
        AcceptModules(olga)
        Assert(olga.UI:Open("core.settings"))
        olga.settingsWindow.tabs.alts.button:Click()
        return boss, olga, olga.settingsWindow.tabs.alts.controller
    end

    -- "name" or "+name"/"-name" of the visible rows
    local function Rows(tab)
        local rows = {}
        for _, row in ipairs(tab.list.rows) do
            if row.frame:IsShown() and row.entry.member then
                local sign = row.toggle:IsShown() and row.toggle:GetText() or ""
                rows[#rows + 1] = sign .. row.entry.member.name .. ":" .. row.entry.kind
            end
        end
        return table.concat(rows, " ")
    end

    local function Row(tab, name)
        for _, row in ipairs(tab.list.rows) do
            if row.frame:IsShown() and row.entry.member and row.entry.member.name == name then
                return row
            end
        end
    end

    local function Assign(tab, twink, main)
        local dropdown = Row(tab, twink).dropdown
        for index, option in ipairs(dropdown.options) do
            if option.name == main then
                dropdown:SetSelected(index, main)
            end
        end
    end

    it("groups twinks below their main, assigned through the dropdown and shared", function()
        local boss, olga, tab = Setup()
        AssertEqual(Rows(tab), "Timmy:main Mia:unassigned Nils:unassigned Boss:untagged Olga:untagged")
        AssertEqual(#Row(tab, "Mia").dropdown.options, 1)
        AssertEqual(Row(tab, "Mia").dropdown.selectedValue, nil)

        Assign(tab, "Mia", "Timmy")
        Assign(tab, "Nils", "Timmy")
        AssertEqual(Rows(tab), "-Timmy:main Mia:twink Nils:twink Boss:untagged Olga:untagged")

        Row(tab, "Timmy").toggle:Click()
        AssertEqual(Rows(tab), "+Timmy:main Boss:untagged Olga:untagged")
        Row(tab, "Timmy").toggle:Click()

        Row(tab, "Nils").unassign:Click()
        AssertEqual(Rows(tab), "-Timmy:main Mia:twink Nils:unassigned Boss:untagged Olga:untagged")
        AssertEqual(Row(tab, "Nils").dropdown.selectedValue, nil)

        Run()
        UseNode("Boss")
        AssertEqual(boss.TagData:GetMain("Mia"), "Timmy")
        AssertEqual(boss.TagData:GetMain("Nils"), nil)
    end)

    it("makes a twink the main, moves the other twinks and requests the swapped ranks", function()
        local boss, olga, tab = Setup()
        Assign(tab, "Mia", "Timmy")
        Assign(tab, "Nils", "Timmy")

        Row(tab, "Mia").makeMain:Click()
        local dialog = tab.dialog
        AssertEqual(dialog.applyButton.attributes.type, "macro")
        AssertEqual(dialog.applyButton.attributes.macrotext, "/gpromote Mia\n/gdemote Timmy")

        ranks.Mia, ranks.Timmy = 2, 3
        dialog.applyButton:GetScript("PostClick")(dialog.applyButton)
        nodes.Olga.Fire("GUILD_ROSTER_UPDATE")

        AssertEqual(dialog.frame:IsShown(), false)
        AssertEqual(tab.status.text, olga.L.ALTS_CHANGED)
        AssertEqual(Rows(tab), "-Mia:main Nils:twink Timmy:twink Boss:untagged Olga:untagged")
        Run()
        UseNode("Boss")
        AssertEqual(boss.TagData:GetAltRole("Mia"), "main")
        AssertEqual(boss.TagData:GetAltRole("Timmy"), "twink")
        AssertEqual(boss.TagData:GetMain("Timmy"), "Mia")
        AssertEqual(boss.TagData:GetMain("Nils"), "Mia")
    end)

    it("names the ranks that were not set", function()
        local _, olga, tab = Setup()
        Assign(tab, "Mia", "Timmy")
        Row(tab, "Mia").makeMain:Click()
        tab.dialog.applyButton:GetScript("PostClick")(tab.dialog.applyButton)
        Run()
        AssertEqual(tab.status.text,
            olga.L.ALTS_RANKS_FAILED:format("Mia → Alt officer, Timmy → Member"))
    end)

    it("needs the right and keeps the tags Main and Twink", function()
        local boss = Login("Boss")
        AssertEqual(select(2, boss.TagData:DeleteTag("main")), "protected")
        AssertEqual(select(2, boss.TagData:SaveTag({ id = "twink", name = "Alt" })), "protected")

        -- A tag "Main" the guild already had takes the place of the built in one
        boss.TagDatabase:ApplyRecords({ "T,t000001," .. GetServerTime() .. ",0,Main,,,3" })
        local count = 0
        for _, tag in ipairs(boss.TagData:GetTags()) do
            count = count + (tag.name == "Main" and 1 or 0)
        end
        AssertEqual(count, 1)
        AssertEqual(boss.TagData:GetAltRole("Timmy", 3), "main")

        local olga = Login("Olga")
        AssertEqual(olga.Modules:IsActive("alts"), false)
        AssertEqual(select(2, olga.TagData:AssignTwink("Mia", "Timmy")), "forbidden")
        AssertEqual(select(2, olga.TagData:MakeMain("Mia")), "forbidden")
    end)
end)

TestRunner:Describe("First and last names", function(it, suite)
    suite.beforeEach = Reset

    it("shows names in their class color in the lists", function()
        _G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
        ranks.Timmy = 3
        local boss = Login("Boss")
        Assert(boss.UI:Open("core.settings"))
        local window = boss.settingsWindow
        window.tabs.chartags.button:Click()
        local rows = window.tabs.chartags.controller.list.rows
        window.tabs.alts.button:Click()
        local altRows = window.tabs.alts.controller.list.rows
        _G.RAID_CLASS_COLORS = nil

        AssertEqual(rows[4].name.text, "|cff40c7ebTimmy|r")
        local found
        for _, row in ipairs(altRows) do
            found = found or row.name.text == "|cff40c7ebTimmy|r"
        end
        Assert(found, "class color missing on the main/twink tab")
    end)

    it("treats the full name as the own character, although UnitName only gives the first", function()
        ranks["Gilda Meister"], ranks["Anna Berg"] = 0, 1
        skills["Anna Berg"] = { { "Alchemy", 150, 225 } }
        local boss = Login("Gilda Meister")
        local tagger = Save(boss, "Tagger", { "guild.tags" })
        Assert(boss.TagData:SetCharacterTags("Anna Berg", { [tagger] = true }))
        Assert(boss.CharacterData:Import({ ["231797826022146048"] = { discordName = "A", characters = { "Anna Berg" } } }))
        Run()

        -- An earlier version has stored the own professions under the first name as well
        nodes["Anna Berg"] = { saved = { SDIT_ProfessionDB = { guilds = { ["Guild-Realm"] = {
            Anna = { professions = { alchemy = { skill = 1, max = 75 } }, updated = 1 },
        } } } } }
        local anna = Login("Anna Berg")

        AssertEqual(anna.Roles:Can("guild.tags"), true)
        AssertEqual(#anna.CharacterData:GetRows(), 1)
        local rows = anna.Professions:GetRows()
        AssertEqual(#rows, 1)
        AssertEqual(rows[1].name, "Anna Berg")
        AssertEqual(rows[1].skill, 150)
    end)
end)

TestRunner:Describe("Tags - settings tabs", function(it, suite)    suite.beforeEach = Reset

    it("lets the guild master define a tag and give it to a character", function()
        local boss = Login("Boss")
        Assert(boss.UI:Open("core.settings"))
        local window = boss.settingsWindow

        window.tabs.tags.button:Click()
        local editor = window.tabs.tags.controller
        editor.nameInput:SetText("Raid lead")
        editor.rightChecks[1].checkbox:SetChecked(true)
        editor.rankChecks[2].checkbox:SetChecked(true)
        Assert(editor:Save(), editor.status.text)
        local tag = boss.TagData:GetTag(editor.selectedId)
        AssertEqual(tag.perms["guild.meeting"], true)
        AssertEqual(tag.ranks[1], true)

        window.tabs.chartags.button:Click()
        local members = window.tabs.chartags.controller
        local row = members.list.rows[4]
        AssertEqual(row.name.text, "Timmy")
        row.frame:Click()
        local dialog = members.dialog
        for _, option in ipairs(dialog.options) do
            if option.id == tag.id then
                option.checkbox:SetChecked(true)
            end
        end
        Assert(dialog:Apply())
        AssertEqual(boss.TagData:GetCharacterTags("Timmy")[tag.id], true)
        AssertEqual(row.tags.text, "Raid lead")
        -- The rank rule of the new tag already applies to Olga, not to Timmy
        AssertEqual(members.list.rows[3].tags.text, "Officer*, Raid lead*")

        window.tabs.professions.button:Click()
        AssertEqual(window.tabs.professions.controller.empty.shown, true)

        window.tabs.tags.button:Click()
        AssertEqual(editor:Delete(), false)
        Assert(editor:Delete())
        AssertEqual(boss.TagData:GetTag(tag.id), nil)
    end)

    it("shows only the tabs a player has the right for", function()
        local olga = Login("Olga")
        Assert(olga.UI:Open("core.settings"))
        local tabs = olga.settingsWindow.tabs
        AssertEqual(tabs.characters.button:IsShown(), true)
        AssertEqual(tabs.professions.button:IsShown(), true)
        AssertEqual(tabs.chartags, nil)
        AssertEqual(tabs.tags, nil)
        AssertEqual(tabs.import, nil)
        AssertEqual(tabs.versions.button:IsShown(), true)
    end)

    it("shows the versions only with their own right", function()
        local boss = Login("Boss")
        local alts = Save(boss, "Alts", { "guild.alts" })
        Assert(boss.TagData:SetCharacterTags("Timmy", { [alts] = true }))
        Run()
        local timmy = Login("Timmy")
        AcceptModules(timmy)
        Assert(timmy.UI:Open("core.settings"))
        AssertEqual(table.concat(timmy.settingsWindow.order, ","), "invite,news,alts")

        UseNode("Boss")
        Save(boss, "Watcher", { "guild.versions" }, { 3 })
        Run()
        UseNode("Timmy")
        AssertEqual(table.concat(timmy.settingsWindow.order, ","), "invite,versions,news,alts")
    end)

    it("fits a tag with every right and the longest texts into one message", function()
        local boss = Login("Boss")
        local rights = {}
        for _, right in ipairs(boss.Roles:GetRights()) do
            rights[#rights + 1] = right.id
        end
        ranks.Mia = 2
        local saved, reason = boss.TagData:SaveTag({
            name = string.rep("n", 30), description = string.rep("d", 80),
            perms = (function()
                local set = {}
                for _, id in ipairs(rights) do set[id] = true end
                return set
            end)(),
            ranks = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true,
                [6] = true, [7] = true, [8] = true, [9] = true },
        })
        Assert(saved, tostring(reason))
        Run()
        local mia = Login("Mia")
        AssertEqual(mia.Roles:Can("guild.versions"), true)
        AssertEqual(mia.Roles:Can("guild.manage"), true)
    end)
end)

TestRunner:Describe("Discord accounts and mains/twinks", function(it, suite)
    suite.beforeEach = Reset

    local ANNA, BERT = "231797826022146048", "331797826022146049"

    local function Import(addon, id, discordName, ...)
        Assert(addon.CharacterData:Import({ [id] = { discordName = discordName, characters = { ... } } }))
    end

    local function Ids(addon, name)
        local ids = {}
        for _, row in ipairs(addon.CharacterData:GetRows()) do
            if row.char == name then
                ids[#ids + 1] = row.id .. ":" .. row.status
            end
        end
        return table.concat(ids, ",")
    end

    local function Printed(callback)
        return table.concat((helpers.CapturePrint(callback)), "\n")
    end

    it("makes the first character of a new Discord ID the main and the others its twinks", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        Import(boss, ANNA, "Anna", "Timmy", "Mia")
        Run()

        UseNode("Mia")
        AssertEqual(mia.TagData:GetAltRole("Timmy"), "main")
        AssertEqual(mia.TagData:GetAltRole("Mia"), "twink")
        AssertEqual(mia.TagData:GetMain("Mia"), "Timmy")
    end)

    it("assigns a character with a known Discord ID to the tagged main", function()
        local boss = Login("Boss")
        Assert(boss.TagData:SetCharacterTags("Olga", { main = true }))
        Import(boss, ANNA, "Anna", "Olga")
        Import(boss, ANNA, "Anna", "Mia")

        AssertEqual(boss.TagData:GetMain("Mia"), "Olga")
        AssertEqual(boss.TagData:GetAltRole("Mia"), "twink")
    end)

    it("shares the Discord ID along a main/twink assignment, also from a manager of alts only", function()
        ranks.Timmy, ranks.Nils = 3, 3
        local boss = Login("Boss")
        local alts = Save(boss, "Alts", { "guild.alts" })
        Assert(boss.TagData:SetCharacterTags("Olga", { [alts] = true }))
        Assert(boss.TagData:SetCharacterTags("Timmy", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Mia", { twink = true }))
        Assert(boss.TagData:SetCharacterTags("Nils", { twink = true }))
        Import(boss, ANNA, "Anna", "Mia")
        Run()
        local mia = Login("Mia")
        ranks.Olga = 3
        local olga = Login("Olga")
        AssertEqual(olga.Roles:Can("guild.manage"), false)

        Assert(olga.TagData:AssignTwink("Mia", "Timmy"))
        Assert(olga.TagData:AssignTwink("Nils", "Timmy"))
        Run()

        UseNode("Mia")
        AssertEqual(Ids(mia, "Timmy"), ANNA .. ":confirmed")
        AssertEqual(Ids(mia, "Nils"), ANNA .. ":confirmed")
    end)

    it("changes nothing and warns when two mains get the same Discord ID", function()
        local boss = Login("Boss")
        Assert(boss.TagData:SetCharacterTags("Timmy", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Mia", { main = true }))
        Import(boss, ANNA, "Anna | A", "Timmy")

        local output = Printed(function() Import(boss, ANNA, "Anna | A", "Mia", "Olga") end)

        Assert(output:find("Several mains", 1, true) or output:find("Mehrere Mains", 1, true), output)
        Assert(output:find("Anna || A", 1, true), output)
        AssertEqual(boss.TagData:GetMain("Olga"), nil)
        AssertEqual(boss.TagData:GetAltRole("Olga"), nil)
    end)

    it("changes nothing and warns when a main and its twink have different Discord IDs", function()
        local boss = Login("Boss")
        Assert(boss.TagData:SetCharacterTags("Timmy", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Mia", { twink = true }))
        Import(boss, ANNA, "Anna", "Timmy")
        Import(boss, BERT, "Bert", "Mia")

        local output = Printed(function() Assert(boss.TagData:AssignTwink("Mia", "Timmy")) end)

        Assert(output:find("Anna", 1, true) and output:find("Bert", 1, true), output)
        AssertEqual(Ids(boss, "Timmy"), ANNA .. ":confirmed")
        AssertEqual(Ids(boss, "Mia"), BERT .. ":confirmed")
    end)

    it("keeps a removed assignment until the character is assigned again", function()
        local boss = Login("Boss")
        Import(boss, ANNA, "Anna", "Timmy", "Mia")
        Assert(boss.TagData:AssignTwink("Mia", nil))

        Import(boss, ANNA, "Anna", "Olga")
        AssertEqual(boss.TagData:GetMain("Olga"), "Timmy")
        AssertEqual(boss.TagData:GetMain("Mia"), nil)
    end)

    it("lets an invite suggestion change tags only with a management right", function()
        local boss = Login("Boss")
        Import(boss, ANNA, "Anna", "Olga")
        Run()
        local timmy = Login("Timmy")
        Assert(timmy.CharacterData:Suggest(ANNA, "Anna", "Mia"))
        AssertEqual(timmy.TagData:GetMain("Mia"), nil)
        AssertEqual(timmy.TagData:GetAltRole("Olga"), nil)
        Run()

        local olga = Login("Olga")
        Assert(olga.CharacterData:Suggest(ANNA, "Anna", "Timmy"))
        AssertEqual(olga.TagData:GetMain("Timmy"), "Olga")
        AssertEqual(olga.TagData:GetMain("Mia"), "Olga")
    end)

    it("deletes assignments and keeps them deleted against older data and the automation", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        Import(boss, ANNA, "Anna", "Timmy", "Mia")
        Run()
        local old = boss.CharacterDatabase:GetRecordsSince(0)

        Assert(boss.CharacterData:Remove(ANNA, "Mia"))
        AssertEqual(boss.TagData:GetMain("Mia"), nil)
        Import(boss, ANNA, "Anna", "Olga")
        Run()

        UseNode("Mia")
        AssertEqual(Ids(mia, "Mia"), "")
        AssertEqual(mia.TagData:GetMain("Mia"), nil)
        mia.CharacterDatabase:ApplyRecords(old)
        AssertEqual(Ids(mia, "Mia"), "")
    end)

    it("frees a twink for another main when it is removed from the wrong one", function()
        local boss = Login("Boss")
        Assert(boss.TagData:SetCharacterTags("Timmy", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Olga", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Mia", { twink = true }))
        Import(boss, ANNA, "Anna", "Timmy")
        Import(boss, BERT, "Bert", "Olga")

        Assert(boss.TagData:AssignTwink("Mia", "Timmy"))
        Assert(boss.TagData:AssignTwink("Mia", nil))
        AssertEqual(Ids(boss, "Mia"), "")
        AssertEqual(Ids(boss, "Timmy"), ANNA .. ":confirmed")

        Assert(boss.TagData:AssignTwink("Mia", "Olga"))
        AssertEqual(Ids(boss, "Mia"), BERT .. ":confirmed")
        AssertEqual(boss.TagData:GetMain("Mia"), "Olga")
    end)

    it("applies the main's Discord ID once the contradicting one of its twink is deleted", function()
        local boss = Login("Boss")
        Assert(boss.TagData:SetCharacterTags("Timmy", { main = true }))
        Assert(boss.TagData:SetCharacterTags("Mia", { twink = true }))
        Import(boss, ANNA, "Anna", "Timmy")
        Import(boss, BERT, "Bert", "Mia")
        Assert(boss.TagData:AssignTwink("Mia", "Timmy"))

        Assert(boss.CharacterData:Remove(BERT, "Mia"))
        AssertEqual(boss.TagData:GetMain("Mia"), "Timmy")
        AssertEqual(Ids(boss, "Mia"), ANNA .. ":confirmed")
    end)

    it("deletes from the management tab after a confirmation and only with the right", function()
        local boss = Login("Boss")
        Import(boss, ANNA, "Anna", "Timmy")
        Run()
        local timmy = Login("Timmy")
        AssertEqual(select(2, timmy.CharacterData:Remove(ANNA, "Timmy")), "forbidden")

        boss = Login("Boss")
        local popup
        _G.StaticPopupDialogs = {}
        _G.StaticPopup_Show = function(name, _, _, data) popup = { StaticPopupDialogs[name], data } end
        Assert(boss.UI:Open("core.settings"))
        boss.settingsWindow.tabs.characters.button:Click()
        local tab = boss.settingsWindow.tabs.characters.controller
        tab.characterRows[1].delete:Click()
        AssertEqual(#boss.CharacterData:GetRows(), 1, "deleted without confirmation")
        popup[1].OnAccept(nil, popup[2])
        _G.StaticPopupDialogs, _G.StaticPopup_Show = nil, nil

        AssertEqual(#boss.CharacterData:GetRows(), 0)
        AssertEqual(tab.characterRows[1].frame:IsShown(), false)
    end)

    it("corrects older data once, by the guild master and after the login", function()
        local boss = Login("Boss")
        boss.TagDatabase:SetAltRole("Timmy", "main")
        boss.TagDatabase:SetAltRole("Mia", "twink")
        boss.TagDatabase:SetMain("Mia", "Timmy")
        boss.CharacterDatabase:ImportMappings({ [ANNA] = { discordName = "Anna", characters = { "Mia" } } })
        boss.CharacterDatabase:ImportMappings({ [BERT] = { discordName = "Bert", characters = { "Olga", "Boss" } } })
        AssertEqual(Ids(boss, "Timmy"), "")

        local olga = Login("Olga")
        AssertEqual(olga.Storage:IsCorrected("accountLinks"), false)

        local output = Printed(function() Login("Boss") end)
        UseNode("Boss")
        boss = nodes.Boss.addon
        Assert(output:find("%d Discord") or output:find("data correction", 1, true)
            or output:find("Datenkorrektur", 1, true), output)
        AssertEqual(boss.Storage:IsCorrected("accountLinks"), true)
        AssertEqual(Ids(boss, "Timmy"), ANNA .. ":confirmed")
        AssertEqual(boss.TagData:GetMain("Olga"), "Boss")

        -- A later login leaves the data alone
        boss.CharacterDatabase:ImportMappings({ [BERT] = { discordName = "Bert", characters = { "Nils" } } })
        ranks.Nils = 3
        boss = Login("Boss")
        AssertEqual(boss.TagData:GetMain("Nils"), nil)
    end)
end)

TestRunner:Describe("Module offers", function(it, suite)
    suite.beforeEach = Reset

    -- The guild master tags a character; the right "guild.alts" or "guild.tags" comes with it
    local function Grant(boss, name, rights)
        UseNode("Boss")
        local tags = {}
        for index, right in ipairs(rights) do
            tags[Save(boss, "Grant" .. index, { right })] = true
        end
        Assert(boss.TagData:SetCharacterTags(name, tags))
        Run()
    end

    local function Offered(addon)
        local dialog = addon.ModuleAccess.dialog
        if not dialog or not dialog:IsShown() then
            return ""
        end
        return table.concat(dialog.ids, ",")
    end

    it("asks instead of starting modules when a right arrives, all preselected", function()
        local timmy = Login("Timmy")
        AssertEqual(timmy.Modules:IsEnabled("alts"), false)
        AssertEqual(timmy.Modules:IsEnabled("guild"), false)
        AssertEqual(Offered(timmy), "")

        local boss = Login("Boss")
        Grant(boss, "Timmy", { "guild.alts", "guild.tags" })

        UseNode("Timmy")
        AssertEqual(timmy.Modules:IsActive("alts"), false)
        AssertEqual(Offered(timmy), "guild,alts")
        local dialog = timmy.ModuleAccess.dialog
        AssertEqual(dialog.rows[1].checkbox:IsChecked(), true)
        AssertEqual(dialog.rows[2].checkbox:IsChecked(), true)

        dialog.activateButton:Click()
        AssertEqual(dialog:IsShown(), false)
        AssertEqual(timmy.Modules:IsActive("guild"), true)
        AssertEqual(timmy.Modules:IsActive("alts"), true)
    end)

    it("activates only the checked modules and does not ask again", function()
        Login("Timmy")
        Logout("Timmy")
        local boss = Login("Boss")
        Grant(boss, "Timmy", { "guild.alts", "guild.tags" })

        -- Received at the login, as after an update
        local timmy = Login("Timmy")
        AssertEqual(Offered(timmy), "guild,alts")
        timmy.ModuleAccess.dialog.rows[1].checkbox.frame:Click()
        timmy.ModuleAccess.dialog.activateButton:Click()
        AssertEqual(timmy.Modules:IsActive("guild"), false)
        AssertEqual(timmy.Modules:IsActive("alts"), true)

        timmy = Login("Timmy")
        AssertEqual(Offered(timmy), "")
        AssertEqual(timmy.Modules:IsActive("guild"), false)
        AssertEqual(timmy.Modules:IsActive("alts"), true)
    end)

    it("repeats an unanswered offer and asks again after a right was lost and regained", function()
        local boss = Login("Boss")
        Login("Timmy")
        Grant(boss, "Timmy", { "guild.alts" })
        local timmy = Login("Timmy")
        AssertEqual(Offered(timmy), "alts", "offer lost without an answer")
        timmy.ModuleAccess.dialog.declineButton:Click()
        AssertEqual(timmy.Modules:IsActive("alts"), false)

        UseNode("Boss")
        Assert(boss.TagData:SetCharacterTags("Timmy", {}))
        Run()
        UseNode("Timmy")
        AssertEqual(Offered(timmy), "")
        UseNode("Boss")
        Assert(boss.TagData:SetCharacterTags("Timmy", { [TagId(boss, "Grant1")] = true }))
        Run()
        UseNode("Timmy")
        AssertEqual(Offered(timmy), "alts")

        -- Switched on in the options instead
        timmy.Modules:SetEnabled("alts", true)
        AssertEqual(Offered(timmy), "")
        AssertEqual(timmy.Modules:IsActive("alts"), true)
    end)

    it("does not ask players who had the access all along", function()
        local olga, boss = Login("Olga"), Login("Boss")
        AssertEqual(Offered(olga), "")
        AssertEqual(olga.Modules:IsActive("guild"), true)
        AssertEqual(Offered(boss), "")
        AssertEqual(boss.Modules:IsActive("tags"), true)
    end)
end)

TestRunner:Run()
