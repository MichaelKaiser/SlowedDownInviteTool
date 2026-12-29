-- Shared WoW API mock for the guild/group/invite tests (phases 5 and 6)

local bootstrap = require("tests.bootstrap")

local helpers = {
    addon = bootstrap.addon,
    now = 1000,
    playerName = "TestPlayer",
    invited = {},
    convertedToRaid = 0,
    roster = {},
    others = {},
    raid = false,
    instanceMaxPlayers = 0,
    rosterRequests = 0,
    guildName = "Test Guild",
}

-- ============================================================================
-- Frame mock: unknown methods are accepted and ignored
-- ============================================================================

local methods = {}

local function NoOp() end

local widgetMeta = {
    __index = function(_, key)
        return methods[key] or NoOp
    end,
}

local function NewWidget(kind, parent)
    local widget = setmetatable({
        kind = kind,
        parent = parent,
        children = {},
        scripts = {},
        shown = true,
        width = 0,
        height = 0,
        text = "",
        borderColor = nil,
        mouseEnabled = true,
    }, widgetMeta)
    if parent and parent.children then
        table.insert(parent.children, widget)
    end
    return widget
end

function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetPoint(...) self.point = { ... } end
function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:GetScript(name) return self.scripts[name] end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:EnableMouse(enabled) self.mouseEnabled = enabled end
function methods:SetText(text) self.text = text or "" end
function methods:GetText() return self.text end
function methods:SetTextColor(r, g, b, a) self.textColor = { r, g, b, a } end
function methods:SetBackdropBorderColor(r, g, b, a) self.borderColor = { r, g, b, a } end
function methods:IsMouseOver() return false end
function methods:CreateFontString() return NewWidget("FontString", self) end
function methods:CreateTexture() return NewWidget("Texture", self) end
function methods:SetVertexColor(r, g, b, a) self.vertexColor = { r, g, b, a } end

function helpers.CreateFrame(kind, _, parent)
    return NewWidget(kind, parent)
end

-- ============================================================================
-- Guild roster mock
-- ============================================================================

-- entries: { name, level, class, classFile, zone, online }
function helpers.setGuildRoster(entries)
    helpers.roster = entries
end

local function RosterInfo(index)
    local m = helpers.roster[index]
    if not m then
        return nil
    end
    return m.name .. "-TestRealm", "Member", m.rankIndex or 1, m.level or 60, m.class or "Warrior", m.zone or "Orgrimmar",
        "", "", m.online and true or false, 0, m.classFile or "WARRIOR", 0, 0, false
end

-- ============================================================================
-- Group mock
-- ============================================================================

-- others: names of the other group members (the player is always added)
function helpers.setGroup(others, isRaid)
    helpers.others = others or {}
    helpers.raid = isRaid or false
end

local function GroupCount()
    if #helpers.others == 0 then
        return 0
    end
    return #helpers.others + 1
end

function helpers.reset()
    helpers.now = 1000
    helpers.invited = {}
    helpers.convertedToRaid = 0
    helpers.roster = {}
    helpers.others = {}
    helpers.raid = false
    helpers.instanceMaxPlayers = 0
    helpers.rosterRequests = 0
    helpers.guildName = "Test Guild"
end

_G.GetTime = function() return helpers.now end
_G.date = _G.date or os.date
_G.CreateFrame = helpers.CreateFrame

_G.IsInGuild = function() return true end
_G.GetGuildInfo = function() return helpers.guildName, "Member", 2 end
_G.GetNumGuildMembers = function()
    local online = 0
    for _, m in ipairs(helpers.roster) do
        if m.online then online = online + 1 end
    end
    return #helpers.roster, online
end
_G.GetGuildRosterInfo = RosterInfo
_G.C_GuildInfo = { GuildRoster = function() helpers.rosterRequests = helpers.rosterRequests + 1 end }

_G.UnitName = function(unit)
    if unit == "player" then return helpers.playerName end
    local index = tonumber(tostring(unit):match("^party(%d+)$"))
    return index and helpers.others[index] or nil
end
_G.UnitClass = function() return "Warrior", "WARRIOR" end
_G.UnitLevel = function() return 60 end
_G.GetMinimapZoneText = function() return "Stormwind" end
_G.GetZoneText = function() return "Stormwind" end
_G.UnitGroupRolesAssigned = function() return "NONE" end

_G.IsInRaid = function() return helpers.raid end
_G.GetNumGroupMembers = GroupCount
_G.GetNumSubgroupMembers = function() return #helpers.others end
_G.GetRaidRosterInfo = function(index)
    local name = index == 1 and helpers.playerName or helpers.others[index - 1]
    if not name then
        return nil
    end
    return name .. "-TestRealm", 0, 1, 60, "Warrior", "WARRIOR", "Stormwind", true, false, "NONE"
end
_G.GetInstanceInfo = function() return "World", "none", 0, "", helpers.instanceMaxPlayers end

_G.C_PartyInfo = {
    InviteUnit = function(name) table.insert(helpers.invited, name) end,
    ConvertToRaid = function() helpers.convertedToRaid = helpers.convertedToRaid + 1 end,
}

-- ============================================================================
-- Load the modules under test (same order as the TOC)
-- ============================================================================

require("src.ui.styles")
require("src.utils.guild_api")
require("src.utils.party_group_api")
require("src.modules.invite.member_selection")
require("src.modules.invite.invite_system")
require("src.ui.dropdown")
require("src.ui.checkbox")
require("src.ui.feedback_display")

return helpers
