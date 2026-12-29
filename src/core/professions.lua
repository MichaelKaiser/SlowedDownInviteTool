-- SlowedDownInviteTool - Professions
-- Every client reports the professions of its character to the players with the right
-- "guild.professions", who keep them for later (e.g. handing out recipes).
--
-- Messages (GUILD channel; only players with the right store reports):
--   PRQ                              a player with the right asks everybody to report
--   PRF:<key>=<skill>/<max>,...      professions of the sender, empty without any

local addonName, addon = ...

-- After the tags have been synchronized, so the rights are known
local LOGIN_DELAY = 15
-- Spreads the answers of a whole guild
local MAX_ANSWER_DELAY = 5
local RIGHT = "guild.professions"

-- key = { skill line id, client names (enUS, deDE) }
local PROFESSIONS = {
    alchemy = { 171, "Alchemy", "Alchimie" },
    blacksmithing = { 164, "Blacksmithing", "Schmiedekunst" },
    cooking = { 185, "Cooking", "Kochkunst" },
    enchanting = { 333, "Enchanting", "Verzauberkunst" },
    engineering = { 202, "Engineering", "Ingenieurskunst" },
    firstaid = { 129, "First Aid", "Erste Hilfe" },
    fishing = { 356, "Fishing", "Angeln" },
    herbalism = { 182, "Herbalism", "Kräuterkunde" },
    inscription = { 773, "Inscription", "Inschriftenkunde" },
    jewelcrafting = { 755, "Jewelcrafting", "Juwelenschleifen" },
    leatherworking = { 165, "Leatherworking", "Lederverarbeitung" },
    mining = { 186, "Mining", "Bergbau" },
    skinning = { 393, "Skinning", "Kürschnerei" },
    tailoring = { 197, "Tailoring", "Schneiderei" },
}

local BY_LINE, BY_NAME = {}, {}
for key, info in pairs(PROFESSIONS) do
    BY_LINE[info[1]] = key
    BY_NAME[info[2]] = key
    BY_NAME[info[3]] = key
end

local Professions = {}

local function After(delay, callback)
    local timer = _G.C_Timer
    if timer and timer.After then
        timer.After(delay, callback)
    else
        callback()
    end
end

local function GetShortName(name)
    return name and (name:match("^([^%-]+)") or name)
end

-- ============================================================================
-- Own professions
-- ============================================================================

local function ScanProfessionApi(found)
    if not GetProfessions or not GetProfessionInfo then
        return
    end
    local indices = { GetProfessions() }
    for position = 1, 6 do
        if indices[position] then
            local name, _, skill, maximum, _, _, line = GetProfessionInfo(indices[position])
            local key = BY_LINE[line] or BY_NAME[name]
            if key then
                found[key] = { skill = skill or 0, max = maximum or 0 }
            end
        end
    end
end

-- The classic skill window hides the lines below collapsed headers, so they are opened briefly.
local function ScanSkillLines(found)
    local collapsed = {}
    local index = 1
    while index <= GetNumSkillLines() do
        local name, isHeader, isExpanded = GetSkillLineInfo(index)
        if isHeader and not isExpanded and ExpandSkillHeader then
            collapsed[name] = true
            ExpandSkillHeader(index)
        end
        index = index + 1
    end

    for line = 1, GetNumSkillLines() do
        local name, isHeader, _, skill, _, _, maximum = GetSkillLineInfo(line)
        local key = not isHeader and BY_NAME[name]
        if key then
            found[key] = { skill = skill or 0, max = maximum or 0 }
        end
    end

    for line = GetNumSkillLines(), 1, -1 do
        local name, isHeader = GetSkillLineInfo(line)
        if isHeader and collapsed[name] and CollapseSkillHeader then
            CollapseSkillHeader(line)
        end
    end
end

-- {[key] = { skill, max }} of the own character, or nil while the client cannot tell.
function Professions:Scan()
    local found = {}
    ScanProfessionApi(found)
    if next(found) then
        return found
    end
    if GetNumSkillLines and GetSkillLineInfo then
        if (GetNumSkillLines() or 0) == 0 then
            return nil
        end
        ScanSkillLines(found)
        return found
    end
    return GetProfessions and found or nil
end

-- ============================================================================
-- Storage
-- ============================================================================

local function Save(characterName, professions)
    if not characterName or not addon.Storage:GuildKey() then
        return false
    end
    addon.Storage:ProfessionStore()[characterName] = {
        professions = professions,
        updated = (_G.GetServerTime or _G.time or os.time)(),
    }
    addon.events:FireEvent("PROFESSIONS_CHANGED")
    return true
end

-- One row per character and profession, sorted by profession, then best skill. Empty without the right.
function Professions:GetRows()
    local rows = {}
    if not addon.Roles:Can(RIGHT) then
        return rows
    end
    for characterName, entry in pairs(addon.Storage:ProfessionStore()) do
        for key, profession in pairs(entry.professions) do
            rows[#rows + 1] = {
                name = characterName,
                key = key,
                label = addon.L("PROFESSION_" .. key:upper()),
                skill = profession.skill,
                max = profession.max,
                updated = entry.updated,
            }
        end
    end
    table.sort(rows, function(a, b)
        if a.label ~= b.label then
            return a.label < b.label
        end
        if a.skill ~= b.skill then
            return a.skill > b.skill
        end
        return a.name:lower() < b.name:lower()
    end)
    return rows
end

-- ============================================================================
-- Transport
-- ============================================================================

function Professions:Report()
    if not IsInGuild or not IsInGuild() or not addon.Storage:GuildKey() then
        return false
    end
    local professions = self:Scan()
    if not professions then
        return false
    end
    -- Releases before the full character names stored the own report under the first name, too
    local firstName = UnitName and UnitName("player")
    local fullName = addon.GuildMemberAPI.GetCharacterName("player")
    if firstName and fullName ~= firstName and fullName:sub(1, #firstName + 1) == firstName .. " " then
        addon.Storage:ProfessionStore()[firstName] = nil
    end
    -- The own report is stored when the guild channel echoes it: its sender is the full name
    local parts = {}
    for key, profession in pairs(professions) do
        parts[#parts + 1] = string.format("%s=%d/%d", key, profession.skill, profession.max)
    end
    table.sort(parts)
    return addon.Comm:Send("PRF:" .. table.concat(parts, ","))
end

local function Parse(list)
    local professions = {}
    for part in list:gmatch("[^,]+") do
        local key, skill, maximum = part:match("^(%a+)=(%d+)/(%d+)$")
        skill, maximum = tonumber(skill), tonumber(maximum)
        if not key or skill > 1000 or maximum > 1000 then
            return nil
        end
        -- Professions of newer versions are skipped
        if PROFESSIONS[key] then
            professions[key] = { skill = skill, max = maximum }
        end
    end
    return professions
end

function Professions:HandleMessage(sender, message)
    local characterName = GetShortName(sender)
    if not characterName then
        return false
    end

    if message == "PRQ" then
        local own = addon.GuildMemberAPI.GetCharacterName("player")
        if (own and characterName:lower() == own:lower()) or not addon.Roles:CanSender(sender, RIGHT) then
            return false
        end
        if not self.answerPending then
            self.answerPending = true
            After(math.random() * MAX_ANSWER_DELAY, function()
                self.answerPending = false
                self:Report()
            end)
        end
        return true
    end

    local list = message:match("^PRF:(.*)$")
    local professions = list and addon.Roles:Can(RIGHT) and Parse(list)
    return professions and Save(characterName, professions) or false
end

-- Reports once after the login and asks for the others as soon as the right is there.
function Professions:OnRightsChanged()
    if not self.loginDue then
        return
    end
    if not self.reported then
        self.reported = self:Report() == true
    end
    local allowed = addon.Roles:Can(RIGHT)
    if allowed and not self.requested and IsInGuild() then
        addon.Comm:Send("PRQ")
    end
    self.requested = allowed
end

addon.events:Register("core.professions", "ROLE_CHANGED", function()
    Professions:OnRightsChanged()
end)

local function ReceiveMessage(sender, message)
    Professions:HandleMessage(sender, message)
end

addon.Comm:Register("core.professions", "PRQ", ReceiveMessage)
addon.Comm:Register("core.professions", "PRF", ReceiveMessage)

if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", function()
        After(LOGIN_DELAY, function()
            Professions.loginDue = true
            Professions:OnRightsChanged()
        end)
    end)
    Professions.eventFrame = frame
end

addon.Professions = Professions
addon.core.Professions = Professions

return Professions
