-- SlowedDownInviteTool - Guild article tests
-- Boots the whole addon for several simulated guild members who talk over the addon channel.

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual

local ADDON_NAME = "SlowedDownInviteTool"

-- Loaded without LibStub, so the library returns itself
_G.LibStub = nil
local LibDeflate = dofile("libs/LibDeflate/LibDeflate.lua")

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
    local createFontString = frame.CreateFontString
    function frame:CreateFontString(...)
        local text = createFontString(self, ...)
        function text:SetShown(shown)
            if shown then self:Show() else self:Hide() end
        end
        return text
    end
    return frame
end

local SAVED = { "SDIT_Config", "SDIT_Data", "SDIT_WindowState", "SDIT_CharacterDB", "SDIT_TagDB",
    "SDIT_ProfessionDB", "SDIT_ArticleDB", "SDIT_Alerts" }
local ranks, nodes, current, wire, timers, now, inCombat, results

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
_G.InCombatLockdown = function() return inCombat end
_G.IsInInstance = function() return false end
_G.GetTime = function() return now end
_G.GetServerTime = function() return os.time() + math.floor(now) end
_G.C_GuildInfo = {
    IsGuildOfficer = function() return ranks[current] <= 1 end,
    GuildRoster = function() end,
}
_G.C_Timer = {
    After = function(delay, callback)
        timers[#timers + 1] = { at = now + delay, owner = current, callback = callback }
    end,
}
_G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(_, message)
        Assert(#message <= 255, "message too long: " .. #message)
        local result = table.remove(results, 1)
        if result and result ~= 0 then
            return result
        end
        wire[#wire + 1] = { message = message, from = current }
        return 0
    end,
}

-- Delivers messages and fires timers until the guild is quiet. Timers far ahead, like alerts
-- with a time, wait until the clock was set forward.
local TIMER_HORIZON = 1000

local function NextTimer()
    local nextIndex
    for index, timer in ipairs(timers) do
        if timer.at <= now + TIMER_HORIZON and (not nextIndex or timer.at < timers[nextIndex].at) then
            nextIndex = index
        end
    end
    return nextIndex
end

local function Run()
    local steps = 0
    while #wire > 0 or NextTimer() do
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
            local timer = table.remove(timers, NextTimer())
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

local function Reset()
    ranks = { Boss = 0, Olga = 1, Timmy = 3, Mia = 3 }
    nodes, current, wire, timers, now, inCombat, results = {}, nil, {}, {}, 100, false, {}
    for _, variable in ipairs(SAVED) do
        _G[variable] = nil
    end
    helpers.InstallLibStub({ LibDeflate = LibDeflate })
end

local function Publish(addon, fields)
    local published, id = addon.ArticleData:Publish(fields)
    Assert(published, tostring(id))
    Run()
    return id
end

local function Titles(addon)
    local titles = {}
    for _, entry in ipairs(addon.ArticleData:GetList()) do
        titles[#titles + 1] = entry.title .. (entry.draft and "[draft]" or "") .. (entry.unread and "*" or "")
    end
    return table.concat(titles, ",")
end

local function Tag(boss, name, rights, characters)
    UseNode("Boss")
    local perms = {}
    for _, right in ipairs(rights) do perms[right] = true end
    local saved, id = boss.TagData:SaveTag({ name = name, description = name, perms = perms, ranks = {} })
    Assert(saved, tostring(id))
    for _, character in ipairs(characters) do
        local tags = boss.TagData:GetCharacterTags(character)
        tags[id] = true
        Assert(boss.TagData:SetCharacterTags(character, tags))
    end
    Run()
    return id
end

-- Long enough for several messages
local LONG_BODY = "# News\n\n" .. (function()
    local words = {}
    for index = 1, 500 do
        words[index] = "w" .. (index * 7919 % 10007)
    end
    return table.concat(words, " ")
end)()

TestRunner:Describe("Articles - rights and synchronization", function(it, suite)
    suite.beforeEach = Reset

    it("lets only tagged players write and delete, and shares the changes", function()
        local boss, timmy, mia = Login("Boss"), Login("Timmy"), Login("Mia")
        UseNode("Timmy")
        AssertEqual(select(2, timmy.ArticleData:Publish({ title = "a", body = "b" })), "forbidden")

        UseNode("Boss")
        Tag(boss, "Reporter", { "guild.articles" }, { "Timmy" })

        UseNode("Timmy")
        local first = Publish(timmy, { title = "First | with pipe", body = LONG_BODY })
        now = now + 10
        local second = Publish(timmy, { title = "Second", body = "text" })

        UseNode("Mia")
        AssertEqual(Titles(mia), "Second*,First | with pipe*")
        AssertEqual(mia.ArticleData:Get(first).body, LONG_BODY)
        mia.ArticleData:MarkRead(first)
        AssertEqual(Titles(mia), "Second*,First | with pipe")
        Assert(not SDIT_ArticleDB.guilds["Guild-Realm"].articles[first].data:find("w7919", 1, true),
            "stored uncompressed")

        UseNode("Timmy")
        AssertEqual(Titles(timmy), "Second,First | with pipe")
        AssertEqual(select(2, timmy.ArticleData:Delete(first)), "forbidden")

        UseNode("Boss")
        Assert(boss.ArticleData:Delete(first))
        Run()
        UseNode("Mia")
        AssertEqual(Titles(mia), "Second*")
        AssertEqual(mia.ArticleData:Get(second).author, "Timmy")
    end)

    it("brings players up to date after a login, also through other members", function()
        Login("Timmy")
        Logout("Timmy")
        local boss = Login("Boss")
        local id = Publish(boss, { title = "Old", body = LONG_BODY })
        local gone = Publish(boss, { title = "Gone", body = "x" })

        -- Mia gets both, Timmy was offline
        Login("Mia")
        UseNode("Boss")
        Assert(boss.ArticleData:Delete(gone))
        Run()
        Logout("Boss")

        local timmy = Login("Timmy")
        AssertEqual(Titles(timmy), "Old*")
        AssertEqual(timmy.ArticleData:Get(id).body, LONG_BODY)
    end)

    it("removes a deleted article from a returning player and does not bring it back", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        local id = Publish(boss, { title = "Short lived", body = "x" })
        Logout("Mia")
        UseNode("Boss")
        Assert(boss.ArticleData:Delete(id))
        Run()

        mia = Login("Mia")
        AssertEqual(Titles(mia), "")
        UseNode("Boss")
        AssertEqual(Titles(boss), "")
    end)

    it("shows articles with read tags only to their holders, the author and the guild master", function()
        local boss, olga, mia = Login("Boss"), Login("Olga"), Login("Mia")
        UseNode("Boss")
        Tag(boss, "Reporter", { "guild.articles" }, { "Mia" })
        local secret = Tag(boss, "Secret", {}, { "Olga" })
        local other = Tag(boss, "Other", {}, {})

        UseNode("Mia")
        local own = Publish(mia, { title = "Own", body = "x", tags = { [other] = true } })
        UseNode("Boss")
        now = now + 10
        Publish(boss, { title = "Plans", body = "x", tags = { [secret] = true }, teaser = true })

        UseNode("Boss")
        AssertEqual(Titles(boss), "Plans,Own*")
        UseNode("Olga")
        AssertEqual(Titles(olga), "Plans*")
        AssertEqual(olga.ArticleData:Get(own), nil)
        AssertEqual(#olga.ArticleData:GetTeasers(true), 1)
        UseNode("Mia")
        AssertEqual(Titles(mia), "Own")
        AssertEqual(#mia.ArticleData:GetTeasers(false), 0)
    end)

    it("deletes expired articles on every client without any right", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        AssertEqual(select(2, boss.ArticleData:Publish({ title = "a", body = "b", expires = "01.01.2000" })),
            "expired")
        AssertEqual(select(2, boss.ArticleData:Publish({ title = "a", body = "b", expires = "31.02.2999" })),
            "invalid_date")
        local id = Publish(boss, { title = "Today", body = "b", expires = os.date("%d.%m.%Y") })
        UseNode("Mia")
        AssertEqual(Titles(mia), "Today*")

        now = now + 2 * 86400
        AssertEqual(Titles(mia), "")
        AssertEqual(SDIT_ArticleDB.guilds["Guild-Realm"].articles[id].data, nil)
        UseNode("Boss")
        AssertEqual(Titles(boss), "")
        AssertEqual(boss.ArticleDatabase:GetDigest(), (function()
            UseNode("Mia")
            return mia.ArticleDatabase:GetDigest()
        end)())
    end)

    it("keeps drafts local until they are published", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        local saved, id = boss.ArticleData:SaveDraft({ title = "Draft", body = "" })
        Assert(saved)
        Run()
        AssertEqual(Titles(boss), "Draft[draft]")
        UseNode("Mia")
        AssertEqual(Titles(mia), "")

        UseNode("Boss")
        AssertEqual(Publish(boss, { id = id, title = "Done", body = "x" }), id)
        AssertEqual(Titles(boss), "Done")
        UseNode("Mia")
        AssertEqual(Titles(mia), "Done*")
        mia.ArticleData:MarkRead(id)

        UseNode("Boss")
        now = now + 10
        Publish(boss, { id = id, title = "Fixed typo", body = "x" })
        UseNode("Mia")
        AssertEqual(Titles(mia), "Fixed typo")
        UseNode("Boss")
        now = now + 10
        Publish(boss, { id = id, title = "Big news", body = "x", markUnread = true })
        UseNode("Mia")
        AssertEqual(Titles(mia), "Big news*")
    end)

    it("repeats throttled messages instead of losing chunks", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        results = { 0, 3, 11 }
        local id = Publish(boss, { title = "Long", body = LONG_BODY })
        UseNode("Mia")
        AssertEqual(mia.ArticleData:Get(id).body, LONG_BODY)
    end)
end)

TestRunner:Describe("Articles - user interface", function(it, suite)
    suite.beforeEach = Reset

    local function OpenTab(addon)
        Assert(addon.UI:Open("core.settings", "Show", "news"))
        return addon.settingsWindow.tabs.news.controller
    end

    local function Row(tab, title)
        for _, row in ipairs(tab.list.rows) do
            if row.frame:IsShown() and row.entry.title == title then
                return row
            end
        end
        error("no headline " .. title)
    end

    it("writes, saves, publishes, reads, edits and deletes through the tab", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Mia")
        local reader = OpenTab(mia)
        AssertEqual(reader.newButton:IsShown(), false)

        UseNode("Boss")
        local tab = OpenTab(boss)
        tab.newButton:Click()
        tab.form.titleInput:SetText("Raid")
        tab.form.bodyInput:SetText("||Day||Time||\n||---||---||\n||Mon||20:00||")
        tab.form.saveButton:Click()
        AssertEqual(Titles(boss), "Raid[draft]")
        Run()

        UseNode("Boss")
        tab.form.publishButton:Click()
        AssertEqual(tab.mode, "view")
        AssertEqual(Titles(boss), "Raid")
        Run()
        UseNode("Mia")
        AssertEqual(Titles(mia), "Raid*")
        Row(reader, "Raid").frame:Click()
        AssertEqual(reader.mode, "view")
        AssertEqual(Titles(mia), "Raid")
        AssertEqual(reader.editButton:IsShown(), false)
        AssertEqual(reader.deleteButton:IsShown(), false)
        AssertEqual(mia.ArticleData:Get(reader.selectedId).body, "|Day|Time|\n|---|---|\n|Mon|20:00|")

        UseNode("Boss")
        tab.editButton:Click()
        AssertEqual(tab.form.titleInput:GetText(), "Raid")
        tab.form.titleInput:SetText("Raid moved")
        -- Leaving the form keeps the changes as a draft
        tab.newButton:Click()
        AssertEqual(Titles(boss), "Raid[draft]")
        Row(tab, "Raid").frame:Click()
        tab.editButton:Click()
        AssertEqual(tab.form.titleInput:GetText(), "Raid moved")
        tab.form.discardButton:Click()
        AssertEqual(tab.mode, "form", "discarding asks first")
        tab.form.discardButton:Click()
        AssertEqual(tab.mode, "view")
        AssertEqual(Titles(boss), "Raid")

        tab.deleteButton:Click()
        AssertEqual(Titles(boss), "Raid", "deleting asks first")
        tab.deleteButton:Click()
        AssertEqual(Titles(boss), "")
        Run()
        UseNode("Mia")
        AssertEqual(Titles(mia), "")
        AssertEqual(reader.mode, "none")
    end)

    it("opens the Daily after the login until the teased article was read", function()
        local boss = Login("Boss")
        UseNode("Boss")
        local id = Publish(boss, { title = "Extra", body = "x", teaser = true })

        inCombat = true
        local mia = Login("Mia")
        local daily = mia.NewsUI.Daily
        AssertEqual(daily:IsShown(), false)
        inCombat = false
        nodes.Mia.Fire("PLAYER_REGEN_ENABLED")
        AssertEqual(daily:IsShown(), true)

        -- The link sits in the teaser text, right after the dots
        local link
        for _, text in ipairs(daily.strings) do
            link = link or text:GetText():match("^x%.%.%. |c%x+|H(.-)|h%[read on%]|h|r$")
        end
        Assert(link, "no link after the teaser")
        daily.content:GetScript("OnHyperlinkClick")(daily.content, link)
        AssertEqual(daily:IsShown(), false)
        local tab = mia.settingsWindow.tabs.news.controller
        AssertEqual(mia.settingsWindow.activeTab, "news")
        AssertEqual(tab.selectedId, id)
        AssertEqual(mia.ArticleData:IsUnread(id), false)

        mia = Login("Mia")
        AssertEqual(mia.NewsUI.Daily:IsShown(), false)
        SlashCmdList.SDIT("daily")
        AssertEqual(mia.NewsUI.Daily:IsShown(), true)
    end)
end)

-- "symbol:text" of the waiting alerts of a character
local function Waiting(name, addon)
    UseNode(name)
    local alerts = {}
    for _, alert in ipairs(addon.Alerts:GetAll()) do
        alerts[#alerts + 1] = alert.icon .. ":" .. alert.text
    end
    return table.concat(alerts, ",")
end

local function AlertIn(seconds)
    local at = GetServerTime() + seconds
    return { alertDate = os.date("%Y-%m-%d", at), alertTime = os.date("%H:%M", at) }
end

local function Article(fields, alert)
    local input = { title = "News", body = "x", alert = true, alertIcon = "warning", alertText = "Look" }
    for _, source in ipairs({ fields or {}, alert or {} }) do
        for key, value in pairs(source) do
            input[key] = value
        end
    end
    return input
end

TestRunner:Describe("Articles - alerts", function(it, suite)
    suite.beforeEach = Reset

    it("alerts readers at once and only once, but not the author", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        Publish(boss, Article({ alertText = "Raid | tonight" }))
        AssertEqual(Waiting("Boss", boss), "")
        AssertEqual(Waiting("Mia", mia), "warning:Raid || tonight")

        mia.Alerts:Remove(mia.Alerts:GetCurrent().id)
        mia = Login("Mia")
        AssertEqual(Waiting("Mia", mia), "")

        -- A second character of the same account stays quiet
        nodes.Olga = { saved = { SDIT_ArticleDB = nodes.Mia.saved.SDIT_ArticleDB } }
        local olga = Login("Olga")
        AssertEqual(olga.ArticleData:IsUnread(olga.ArticleData:GetList()[1].id), true)
        AssertEqual(Waiting("Olga", olga), "")
    end)

    it("raises an alert with a time when it is due, or at the next login", function()
        local boss, mia, timmy = Login("Boss"), Login("Mia"), Login("Timmy")
        UseNode("Boss")
        Publish(boss, Article({ alertIcon = "stop" }, AlertIn(3600)))
        AssertEqual(Waiting("Mia", mia), "")
        AssertEqual(Waiting("Boss", boss), "")

        Logout("Timmy")
        now = now + 3700
        Run()
        AssertEqual(Waiting("Mia", mia), "stop:Look")
        AssertEqual(Waiting("Boss", boss), "stop:Look", "the author is reminded as well")

        timmy = Login("Timmy")
        AssertEqual(Waiting("Timmy", timmy), "stop:Look")
    end)

    it("follows changes of the alert and drops it with its article", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        local id = Publish(boss, Article())
        now = now + 10
        Publish(boss, Article({ id = id, body = "typo fixed" }))
        AssertEqual(Waiting("Mia", mia), "warning:Look")

        UseNode("Boss")
        now = now + 10
        Publish(boss, Article({ id = id, alertIcon = "info", alertText = "Moved" }))
        AssertEqual(Waiting("Mia", mia), "info:Moved")

        UseNode("Boss")
        Assert(boss.ArticleData:Delete(id))
        Run()
        AssertEqual(Waiting("Mia", mia), "")

        -- Expired before the next login: no alert
        Logout("Mia")
        UseNode("Boss")
        Publish(boss, Article({ expires = os.date("%Y-%m-%d", GetServerTime()) }))
        now = now + 2 * 86400
        mia = Login("Mia")
        AssertEqual(Waiting("Mia", mia), "")
    end)

    it("alerts only those who may see the article", function()
        local boss, mia = Login("Boss"), Login("Mia")
        UseNode("Boss")
        local secret = Tag(boss, "Secret", {}, {})
        UseNode("Boss")
        Publish(boss, Article({ tags = { [secret] = true } }))
        AssertEqual(Waiting("Mia", mia), "")

        UseNode("Boss")
        Assert(boss.TagData:SetCharacterTags("Mia", { [secret] = true }))
        Run()
        AssertEqual(Waiting("Mia", mia), "warning:Look")
    end)

    it("checks the alert before publishing", function()
        local boss = Login("Boss")
        UseNode("Boss")
        local function Reason(fields, alert)
            return select(2, boss.ArticleData:Publish(Article(fields, alert)))
        end
        AssertEqual(Reason({ alertText = " " }), "invalid_alert_text")
        AssertEqual(Reason({ alertText = string.rep("a", 101) }), "invalid_alert_text")
        AssertEqual(Reason({ alertTime = "20:00" }), "invalid_alert_time")
        AssertEqual(Reason({ alertDate = "2999-01-01", alertTime = "24:00" }), "invalid_alert_time")
        AssertEqual(Reason({}, AlertIn(-3600)), "alert_past")
        AssertEqual(Reason({ expires = os.date("%Y-%m-%d", GetServerTime()) }, AlertIn(3 * 86400)),
            "alert_after_expiry")

        -- A passed time stays valid while the article is edited
        local times = AlertIn(3600)
        local id = Publish(boss, Article({}, times))
        now = now + 7200
        Publish(boss, Article({ id = id, body = "later" }, times))
    end)

    it("edits the alert in the form and keeps it in drafts", function()
        local boss = Login("Boss")
        UseNode("Boss")
        Assert(boss.UI:Open("core.settings", "Show", "news"))
        local tab = boss.settingsWindow.tabs.news.controller
        tab.newButton:Click()
        local form = tab.form
        AssertEqual(form.alertRows:IsShown(), false)
        local fullHeight = form.bodyBox:GetHeight()

        form.alert.checkbox.frame:Click()
        AssertEqual(form.alertRows:IsShown(), true)
        Assert(form.bodyBox:GetHeight() < fullHeight)
        form.titleInput:SetText("Raid")
        form.bodyInput:SetText("x")
        form.iconButtons.question:Click()
        form.alertTextInput:SetText("Ready?")
        local times = AlertIn(3600)
        form.alertDateInput:SetText(times.alertDate)
        form.alertTimeInput:SetText(times.alertTime)
        form.saveButton:Click()

        tab.newButton:Click()
        AssertEqual(form.alertTextInput:GetText(), "")
        tab.list.rows[1].frame:Click()
        AssertEqual(form.alertTextInput:GetText(), "Ready?")
        AssertEqual(form.alertIcon, "question")

        form.publishButton:Click()
        AssertEqual(tab.mode, "view")
        tab.editButton:Click()
        AssertEqual(form.alert.checkbox:IsChecked(), true)
        AssertEqual(form.alertIcon, "question")
        AssertEqual(form.alertDateInput:GetText(), times.alertDate)
        AssertEqual(form.alertTimeInput:GetText(), times.alertTime)
        AssertEqual(form:IsDirty(), false)
    end)
end)

TestRunner:Describe("Articles - Markdown", function(it, suite)
    suite.beforeEach = Reset

    it("reads tables, lists and emphasis and cuts the teaser after 30 words", function()
        local markdown = Login("Boss").Markdown
        local blocks = markdown.Parse("## Plan\n| A | B |\n|:--|--:|\n| 1 | a\\|b |\n\n- one\n  more\n2. two\n---")
        AssertEqual(blocks[1].level, 2)
        AssertEqual(blocks[2].type, "table")
        AssertEqual(blocks[2].aligns[2], "RIGHT")
        AssertEqual(blocks[2].rows[1][2], "a|b")
        AssertEqual(blocks[3].text, "one more")
        AssertEqual(blocks[4].marker, "2.")
        AssertEqual(blocks[5].type, "rule")

        local colors = { bold = "ff000001", italic = "ff000002" }
        AssertEqual(markdown.Inline("**b** *i* a_b_c \\*x* |Hfoo [l](u)", colors),
            "|cff000001b|r |cff000002i|r a_b_c *x* ||Hfoo l (u)")

        local words = {}
        for index = 1, 40 do words[index] = "w" .. index end
        local teaser = markdown.Teaser("**" .. words[1] .. "** " .. table.concat(words, " ", 2), 30)
        AssertEqual(teaser, table.concat(words, " ", 1, 30))
    end)
end)

TestRunner:Run()
