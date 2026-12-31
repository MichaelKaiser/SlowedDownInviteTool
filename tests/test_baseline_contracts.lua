-- SlowedDownInviteTool - Baseline contracts of the whole addon
-- Loads every Lua file of the TOC in order (libraries excluded) and pins the behaviour that
-- must survive the refactoring: start-up, commands, saved data, events and the wire format.

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual

local ADDON_NAME = "SlowedDownInviteTool"
local DISCORD_ID = "123456789012345678"

helpers.InstallWoWMocks()
_G.UnitName = function(unit) return unit == "player" and "Tester" or nil end
_G.GetRealmName = function() return "TestRealm" end
_G.IsInGuild = function() return true end
_G.GetGuildInfo = function() return "Test Guild", "Member", 2 end

local sent = {}
_G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, message, channel)
        sent[#sent + 1] = prefix .. " " .. channel .. " " .. message
        return true
    end,
}

local function TocFiles()
    local files = {}
    for line in io.lines(ADDON_NAME .. ".toc") do
        local path = line:match("^([^#].-%.lua)%s*$")
        if path then
            files[#files + 1] = (path:gsub("\\", "/"))
        end
    end
    return files
end

-- Starts the addon like the client does: load all files, then ADDON_LOADED and PLAYER_LOGIN.
local function Boot()
    local addon = {}
    local firstFrame = #helpers.createdFrames + 1
    helpers.loggedIn = false
    _G.SlashCmdList = {}

    local function Fire(event, ...)
        -- The list grows while dispatching; frames created by a handler see later events only.
        local last = #helpers.createdFrames
        for index = firstFrame, last do
            local frame = helpers.createdFrames[index]
            if frame.events[event] then
                frame:Fire(event, ...)
            end
        end
    end

    helpers.CapturePrint(function()
        for _, path in ipairs(TocFiles()) do
            assert(loadfile(path))(ADDON_NAME, addon)
        end
        Fire("ADDON_LOADED", ADDON_NAME)
        helpers.loggedIn = true
        Fire("PLAYER_LOGIN")
    end)

    return addon, Fire
end

local function ResetSavedVariables()
    _G.SDIT_Config, _G.SDIT_Data, _G.SDIT_WindowState, _G.SDIT_CharacterDB = nil, nil, nil, nil
end

-- Every value of `expected` must still be present in `actual`; additional keys are allowed.
local function AssertPreserved(expected, actual, path)
    if type(expected) ~= "table" then
        AssertEqual(actual, expected, path)
        return
    end
    Assert(type(actual) == "table", path .. " is no table")
    for key, value in pairs(expected) do
        AssertPreserved(value, actual[key], path .. "." .. tostring(key))
    end
end

TestRunner:Describe("Baseline - start-up", function(it)
    it("initializes and binds all slash commands to the command handler", function()
        ResetSavedVariables()
        local addon = Boot()

        Assert(addon.core.state.IsInitialized(), "addon core not initialized")
        AssertEqual(_G.SlashCmdList.SDIT, addon.core.ProcessCommand)
        -- Phase 5: /sdtools is the main command, the former ones stay for a transition period
        AssertEqual(_G.SLASH_SDIT1, "/sdtools")
        AssertEqual(_G.SLASH_SDIT2, "/sdit")
        AssertEqual(_G.SLASH_SDIT3, "/sdi")
        AssertEqual(_G.SLASH_SDIT4, "/sloweddowninvitetool")
    end)

    it("writes the nested config layout and empty data on a fresh install", function()
        ResetSavedVariables()
        Boot()

        -- Phase 2 dropped the duplicate defaults of main.lua: the unused flat keys are gone
        AssertEqual(_G.SDIT_Config.windowHeight, nil)
        AssertEqual(_G.SDIT_Config.window.height, 560)
        AssertEqual(_G.SDIT_Data.eventName, "")
        AssertEqual(#_G.SDIT_Data.members, 0)
        Assert(_G.SDIT_WindowState.expandedCategories, "expandedCategories missing")
        Assert(_G.SDIT_WindowState.expandedRoles, "expandedRoles missing")
    end)

    it("keeps existing saved variables", function()
        local function Saved()
            return {
                SDIT_Config = {
                    minimap = { show = false },
                    window = { width = 700, height = 500, locked = true },
                    appearance = { fontSize = 16, fontName = "Skurri" },
                    broker = { fontSize = 14 },
                },
                SDIT_Data = {
                    eventName = "Raid", instance = "MC",
                    members = { { discord = { name = "Micha", id = DISCORD_ID }, role = "DD", status = "active" } },
                    selectedMembers = { { memberIdentifier = "Micha", characterName = "Baturios" } },
                },
                SDIT_WindowState = { SlowedDownInviteTool_MainWindow = { x = 12, y = 34 } },
                SDIT_CharacterDB = {
                    version = 3,
                    entries = {
                        [DISCORD_ID] = {
                            discordName = "Micha", nameRev = 1,
                            chars = { Baturios = { status = "confirmed", rev = 3 } },
                        },
                    },
                },
            }
        end

        for name, value in pairs(Saved()) do
            _G[name] = value
        end
        Boot()

        for name, value in pairs(Saved()) do
            AssertPreserved(value, _G[name], name)
        end
    end)
end)

TestRunner:Describe("Baseline - interfaces", function(it)
    it("translates client events into addon events", function()
        ResetSavedVariables()
        local addon, Fire = Boot()

        local fired = {}
        for _, name in ipairs({ "GROUP_CHANGED", "GUILD_ROSTER_CHANGED", "PLAYER_ZONE_CHANGED" }) do
            addon.events:RegisterEvent(name, function(event) fired[#fired + 1] = event end)
        end

        -- Broker and main window are not set up here, so only the translation is observed
        Fire("GROUP_ROSTER_UPDATE")
        Fire("GUILD_ROSTER_UPDATE")
        Fire("ZONE_CHANGED_NEW_AREA")

        AssertEqual(table.concat(fired, ","), "GROUP_CHANGED,GUILD_ROSTER_CHANGED,PLAYER_ZONE_CHANGED")
    end)

    it("keeps the addon channel wire format", function()
        ResetSavedVariables()
        local addon = Boot()
        sent = {}

        helpers.CapturePrint(function()
            addon.CharacterSync:RequestSync()
            addon.CharacterSync:ShareAssignment(DISCORD_ID, "Mi,cha", "Baturios")
            addon.CharacterSync:AnnounceUpdate()
            addon.VersionCommunication:RequestVersions()
            addon.VersionCommunication:HandleMessage("SDIT", "VERSION_REQUEST", "GUILD", "Bob")
        end)

        AssertEqual(table.concat(sent, "\n"), table.concat({
            "SDIT GUILD DBQ:0",
            "SDIT GUILD DBA:1:" .. DISCORD_ID .. ",Mi%2Ccha,Baturios,U,1",
            "SDIT GUILD DBU:1",
            "SDIT GUILD VERSION_REQUEST",
            "SDIT GUILD VERSION:" .. addon.VERSION,
            -- Phase 4: the active modules follow as a message of their own
            "SDIT GUILD MODULES:1:invite,news,alerts",
        }, "\n"))
    end)
end)

TestRunner:Run()
