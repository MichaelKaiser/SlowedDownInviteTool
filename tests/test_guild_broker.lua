local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")
local equal, truth = framework.AssertEqual, framework.AssertTrue

helpers.InstallWoWMocks()
UIParent:SetSize(1000, 800)
local createFrame = CreateFrame
_G.CreateFrame = function(...)
    local frame = createFrame(...)
    local createText = frame.CreateFontString
    function frame:CreateFontString(...)
        local text = createText(self, ...)
        function text:SetFont(path, size) self.fontPath, self.fontSize = path, size; return true end
        function text:SetWordWrap(value) self.wordWrap = value end
        function text:SetNonSpaceWrap(value) self.nonSpaceWrap = value end
        function text:GetStringWidth() return #self.text * (self.fontSize or 12) / 2 end
        function text:GetStringHeight()
            return (self.fontSize or 12) * math.max(1, math.ceil(self:GetStringWidth() / math.max(self.width, 1)))
        end
        return text
    end
    function frame:CreateTexture()
        local texture = createFrame("Texture", nil, self)
        function texture:SetTexture(path) self.texture = path end
        function texture:SetVertexColor(...) self.vertexColor = { ... } end
        function texture:SetAllPoints(target) self.allPoints = target end
        return texture
    end
    function frame:SetHighlightTexture(path)
        self.highlightTexture = self:CreateTexture()
        self.highlightTexture:SetTexture(path)
    end
    function frame:GetHighlightTexture() return self.highlightTexture end
    function frame:SetVerticalScroll(value) self.scrollValue = value end
    function frame:GetVerticalScroll() return self.scrollValue or 0 end
    function frame:IsMouseOver() return false end
    function frame:GetCenter() return 500, 700 end
    return frame
end

local addon = helpers.Load("src.core.events", "src.core.settings_manager", "src.core.config_ui",
    "src.core.character_database", "src.core.comm", "src.core.tag_database", "src.core.tag_data",
    "src.utils.guild_api", "src.core.roles", "src.core.ui_registry",
    "src.ui.fonts", "src.ui.styles", "src.core.character_data", "src.modules.broker.guild_broker")
local broker = addon.GuildBroker
local roster, inGuild, officer, requested, whispered, invited, opened, settingsOpened

local function Reset()
    _G.SDIT_Config, _G.SDIT_CharacterDB, _G.SDIT_TagDB = nil, nil, nil
    roster = {
        { "Zoe Last-Realm", "Member", 2, 9, "Mage", "Stormwind", "Hello", "", true, 0, "MAGE" },
        { "Ada First-Realm", "Officer", 1, 60, "Warrior", "Durotar", "Note", "", true, 0, "WARRIOR" },
        { "Offline", "Member", 2, 40, "Mage", "Elsewhere", "", "", false, 0, "MAGE" },
    }
    inGuild, officer, requested, whispered, invited, opened, settingsOpened = true, false, 0, nil, nil, false, false
    _G.IsInGuild = function() return inGuild end
    _G.GetGuildInfo = function() return inGuild and "Test Guild", nil, 2 end
    _G.GetNumGuildMembers = function() return #roster, 2 end
    _G.GetGuildRosterInfo = function(i) return unpack(roster[i]) end
    _G.C_GuildInfo = {
        GuildRoster = function() requested = requested + 1 end,
        GetMOTD = function() return "Welcome!" end,
        IsGuildOfficer = function() return officer end,
    }
    _G.ChatFrameUtil = { SendTell = function(name) whispered = name end }
    _G.ChatFrame_SendTell = nil
    _G.C_PartyInfo = { InviteUnit = function(name) invited = name end }
    _G.GuildInfo = function() error("GuildInfo must not be called") end
    _G.RAID_CLASS_COLORS = { MAGE = { r = .1, g = .2, b = .3 }, WARRIOR = { r = .4, g = .5, b = .6 } }
    addon.UI:Register("invite", "invite.window", { open = function() opened = true end })
    addon.UI.entries["core.settings"].open = function() settingsOpened = true end
    helpers.InstallLibStub({ ["LibDataBroker-1.1"] = {
        NewDataObject = function(_, _, object) return object end,
    } })
    broker.object, broker.frame, broker.rows = nil, nil, {}
    broker.sortKey, broker.ascending = "name", true
    addon.CharacterDatabase:ImportMappings({
        ["12345678901234567"] = { discordName = "Ada Discord", characters = { "Ada First" } },
    })
    truth(broker:Init())
end

framework.TestRunner:Describe("Guild broker", function(it, suite)
    suite.beforeEach = Reset

    it("publishes live totals and online rows with full names and Discord assignments", function()
        equal(broker.object.text, "Test Guild 2/3")
        equal(#broker.rows, 2)
        equal(broker.rows[1].name, "Ada First")
        equal(broker.rows[1].discord, "Ada Discord")
        equal(broker.rows[2].name, "Zoe Last")
        equal(broker.rows[2].discord, "")
        truth(requested > 0)
        inGuild = false
        broker.eventFrame:Fire("PLAYER_GUILD_UPDATE", "player")
        equal(broker.object.text, "No guild 0/0")
        equal(#broker.rows, 0)
    end)

    it("sorts numeric and text columns in both directions", function()
        broker:SortBy("level")
        equal(broker.rows[1].level, 9)
        broker:SortBy("level")
        equal(broker.rows[1].level, 60)
        broker:SortBy("rank")
        equal(broker.rows[1].rank, "Officer")
        broker:SortBy("rank")
        equal(broker.rows[1].rank, "Member")
        for _, key in ipairs({ "name", "main", "zone", "note", "discord" }) do
            broker:SortBy(key)
            truth(broker.rows[1][key]:lower() <= broker.rows[2][key]:lower())
            broker:SortBy(key)
            truth(broker.rows[1][key]:lower() >= broker.rows[2][key]:lower())
        end
    end)

    it("shows AFK clocks in an unsortable leading column and updates reused rows", function()
        roster[1][10] = 1
        roster[2][10] = 2
        broker:Update()
        broker.object.OnEnter(CreateFrame("Frame"))
        local frame = broker.frame
        equal(frame.rowWidgets[1].afkIcon:IsShown(), false)
        truth(frame.rowWidgets[2].afkIcon:IsShown())
        equal(frame.rowWidgets[2].afkIcon.texture, "Interface\\FriendsFrame\\StatusIcon-Away")
        equal(frame.rowWidgets[2].afkIcon.points[1][4], 0)
        truth(frame.rowWidgets[2].cells[1].points[1][4] > 0)
        equal(frame.headers[1].text.text, addon.L.BROKER_NAME)
        equal(frame.headers[1].points[1][4], 10 + frame.rowWidgets[2].cells[1].points[1][4])
        equal(#frame.headers, 7)

        frame.headers[2]:Click("LeftButton")
        equal(broker.rows[1].name, "Zoe Last")
        truth(frame.rowWidgets[1].afkIcon:IsShown())
        equal(frame.rowWidgets[2].afkIcon:IsShown(), false)
        roster[1][10], roster[2][10] = 0, 1
        broker.eventFrame:Fire("GUILD_ROSTER_UPDATE")
        equal(frame.rowWidgets[1].afkIcon:IsShown(), false)
        truth(frame.rowWidgets[2].afkIcon:IsShown())
        roster[2][10] = nil
        broker.eventFrame:Fire("GUILD_ROSTER_UPDATE")
        equal(frame.rowWidgets[2].afkIcon:IsShown(), false)
    end)

    it("sorts the rank column by rank number, keeping missing ranks last", function()
        roster[1][2], roster[1][3] = "Adept", 2
        roster[2][2], roster[2][3] = "Zulu", 0
        roster[#roster + 1] = {
            "Ben Same", "Zulu", 0, 40, "Mage", "Zone", "", "", true, 0, "MAGE",
        }
        roster[#roster + 1] = {
            "Missing Rank", "Unknown", nil, 40, "Mage", "Zone", "", "", true, 0, "MAGE",
        }
        broker:Update()
        broker.object.OnEnter(CreateFrame("Frame"))
        broker.frame.headers[3]:Click("LeftButton")
        equal(broker.rows[1].name, "Ada First")
        equal(broker.rows[2].name, "Ben Same")
        equal(broker.rows[3].name, "Zoe Last")
        equal(broker.rows[4].name, "Missing Rank")
        equal(broker.frame.rowWidgets[1].cells[3].text, "Zulu")
        broker.frame.headers[3]:Click("LeftButton")
        equal(broker.rows[1].name, "Zoe Last")
        equal(broker.rows[2].name, "Ada First")
        equal(broker.rows[3].name, "Ben Same")
        equal(broker.rows[4].name, "Missing Rank")
    end)

    it("renders interactive rows, class colors, actions and officer controls", function()
        local owner = CreateFrame("Frame")
        broker.object.OnEnter(owner)
        local frame = broker.frame
        equal(frame.motd.text, "Message of the day: Welcome!")
        equal(frame.rowWidgets[1].cells[1].textColor[1], .4)
        equal(frame.rowWidgets[2].cells[1].textColor[1], .1)
        frame.rowWidgets[1]:Click("LeftButton")
        frame.rowWidgets[2]:Click("RightButton")
        equal(whispered, "Ada First")
        equal(invited, "Zoe Last")
        _G.ChatFrameUtil = nil
        _G.ChatFrame_SendTell = function(name) whispered = name end
        frame.rowWidgets[2]:Click("LeftButton")
        equal(whispered, "Zoe Last")
        frame.plus:Click("LeftButton")
        truth(opened)
        -- The gear opens the main window, which everybody may use
        truth(frame.settings:IsShown())
        frame.settings:Click("LeftButton")
        truth(settingsOpened)
        frame.headers[2]:Click("LeftButton")
        equal(broker.rows[1].level, 9)
    end)

    it("shows the main of an assigned twink in the main's class color, also when offline", function()
        addon.TagDatabase:SetCharacterTags("Offline", { main = true })
        addon.TagDatabase:SetCharacterTags("Zoe Last", { twink = true })
        addon.TagDatabase:SetCharacterTags("Ada First", { main = true })
        addon.TagDatabase:SetMain("Zoe Last", "Offline")
        broker.object.OnEnter(CreateFrame("Frame"))

        equal(broker.rows[1].main, "")
        equal(broker.rows[2].main, "Offline")
        equal(broker.frame.headers[7].text.text, "Main")
        equal(broker.frame.rowWidgets[2].cells[7].text, "|cff1a334dOffline|r")

        addon.TagDatabase:SetCharacterTags("Offline", {})
        equal(broker.rows[2].main, "", "a former main is not shown")
    end)

    it("resolves a twink's missing Discord name through its main and other assigned twinks", function()
        roster[#roster + 1] = { "Other", "Member", 2, 40, "Mage", "Elsewhere", "", "", false, 0, "MAGE" }
        addon.TagDatabase:SetCharacterTags("Offline", { main = true })
        addon.TagDatabase:SetCharacterTags("Zoe Last", { twink = true })
        addon.TagDatabase:SetCharacterTags("Other", { twink = true })
        addon.TagDatabase:SetMain("Zoe Last", "Offline")
        addon.TagDatabase:SetMain("Other", "Offline")
        addon.CharacterDatabase:ImportMappings({
            ["22345678901234567"] = { discordName = "Other Discord", characters = { "Other" } },
        })
        broker:Update()
        equal(broker.rows[2].discord, "Other Discord")
        addon.TagDatabase:SetCharacterTags("Other", {})
        equal(broker.rows[2].discord, "")
        addon.TagDatabase:SetCharacterTags("Other", { twink = true })
        equal(broker.rows[2].discord, "Other Discord")

        addon.CharacterDatabase:ImportMappings({
            ["32345678901234567"] = { discordName = "Main Discord", characters = { "Offline" } },
        })
        equal(broker.rows[2].discord, "Main Discord")
        addon.CharacterDatabase:ImportMappings({
            ["42345678901234567"] = { discordName = "Own Discord", characters = { "Zoe Last" } },
        })
        equal(broker.rows[2].discord, "Own Discord")
        addon.TagDatabase:SetCharacterTags("Offline", {})
        equal(broker.rows[2].main, "")
    end)

    it("does not resolve Discord through an invalid main or a character without the twink tag", function()
        addon.TagDatabase:SetCharacterTags("Zoe Last", { twink = true })
        addon.TagDatabase:SetMain("Zoe Last", "Ada First")
        broker:Update()
        equal(broker.rows[2].discord, "")
        addon.TagDatabase:SetCharacterTags("Ada First", { main = true })
        equal(broker.rows[2].discord, "Ada Discord")
        addon.TagDatabase:SetCharacterTags("Zoe Last", {})
        equal(broker.rows[2].discord, "")
    end)

    it("adds a translucent yellow hover highlight to data rows but not headers", function()
        broker.object.OnEnter(CreateFrame("Frame"))
        local frame = broker.frame
        for _, row in ipairs(frame.rowWidgets) do
            local highlight = row:GetHighlightTexture()
            equal(highlight.texture, "Interface\\Buttons\\WHITE8X8")
            equal(highlight.allPoints, row)
            equal(highlight.vertexColor[1], 1)
            truth(highlight.vertexColor[2] > 0)
            equal(highlight.vertexColor[3], 0)
            truth(highlight.vertexColor[4] > 0 and highlight.vertexColor[4] < 1)
        end
        for _, header in ipairs(frame.headers) do
            equal(header:GetHighlightTexture(), nil)
        end
    end)

    it("updates on roster and database events and applies independent tooltip settings", function()
        broker.object.OnEnter(CreateFrame("Frame"))
        roster[1][9] = false
        broker.eventFrame:Fire("GUILD_ROSTER_UPDATE")
        equal(#broker.rows, 1)
        equal(broker.frame.rowWidgets[2]:IsShown(), false)
        addon.ConfigUI:SetBrokerFontSize(nil, 18)
        addon.ConfigUI:SetBrokerBackgroundColor(nil, .2, .3, .4, .5)
        equal(broker.frame.motd.fontSize, 18)
        equal(broker.frame.hint.fontSize, 16)
        equal(broker.frame.backdropColor[4], .5)
        equal(addon.SettingsManager:GetSetting("appearance", "fontSize"), 12)
        addon.CharacterDatabase:ImportMappings({
            ["12345678901234567"] = { discordName = "Renamed", characters = { "Ada First" } },
        })
        equal(broker.rows[1].discord, "Renamed")
    end)

    it("wraps the MOTD within the table width without widening the tooltip", function()
        broker.object.OnEnter(CreateFrame("Frame"))
        local frame = broker.frame
        local width, shortHeight = frame.width, frame.motd:GetStringHeight()
        C_GuildInfo.GetMOTD = function() return string.rep("Long message ", 80) end
        broker:RefreshTooltip()
        equal(frame.width, width)
        equal(frame.motd.width, frame.scroll.width)
        truth(frame.motd.wordWrap)
        equal(frame.motd.nonSpaceWrap, false)
        truth(frame.motd:GetStringHeight() > shortHeight)
        equal(frame.headers[1].points[1][5], -10 - frame.motd:GetStringHeight() - 8)
    end)

    it("keeps the styled buttons and smaller, wrapping hint inside the footer", function()
        officer = true
        broker.object.OnEnter(CreateFrame("Frame"))
        local frame = broker.frame
        equal(frame.plus.template, "BackdropTemplate")
        equal(frame.plus.label.text, "+")
        equal(frame.hint.fontSize, 10)
        equal(frame.plus.points[1][1], "BOTTOMRIGHT")
        equal(frame.plus.points[1][4], -10)
        truth(frame.plus.points[1][5] >= 10)
        equal(frame.settings.points[1][1], "RIGHT")
        equal(frame.settings.points[1][2], frame.plus)
        equal(frame.settings.points[1][4], -4)
        truth(frame.hint.width + 2 * frame.plus.width + 4 < frame.scroll.width)

        addon.ConfigUI:SetBrokerFontSize(nil, 8)
        equal(frame.hint.fontSize, 6)
        addon.ConfigUI:SetBrokerFontSize(nil, 24)
        equal(frame.hint.fontSize, 22)
        truth(frame.plus.points[1][5] >= 10)
        truth(frame.hint.points[1][5] >= 10)
    end)

    it("sizes and scrolls the tooltip for a large online roster", function()
        for i = 1, 80 do
            roster[#roster + 1] = {
                "Name " .. i, "Member", 2, 30, "Mage", "Stormwind",
                "A longer public note that should wrap when necessary", "", true, 0, "MAGE",
            }
        end
        broker:Update()
        broker.object.OnEnter(CreateFrame("Frame"))
        local frame = broker.frame
        truth(frame.width <= UIParent:GetWidth())
        truth(frame.scroll.content:GetHeight() > frame.scroll:GetHeight())
        frame.scroll.scripts.OnMouseWheel(frame.scroll, -1)
        truth(frame.scroll:GetVerticalScroll() > 0)
    end)
end)

framework.TestRunner:Run()
