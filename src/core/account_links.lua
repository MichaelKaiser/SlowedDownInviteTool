-- SlowedDownInviteTool - Links between Discord Accounts and Mains/Twinks
-- The characters of one Discord ID belong to one player, and so do a main and its twinks. Whoever
-- changes one of the two also updates the other, with the right for that change. When the data
-- contradicts itself (several Discord IDs or several mains), nothing is changed and the player is
-- told instead.

local addonName, addon = ...

local CORRECTION = "accountLinks"
-- Time after the login for the databases to be synchronized before the one time correction
local CORRECTION_DELAY = 60

local AccountLinks = {}

local function ByKey(a, b)
    return a.key < b.key
end

local function ColorName(member)
    return addon.GuildMemberAPI.ColorName(member.name)
end

local function IsConfirmed(assignment)
    return assignment.status == addon.CharacterDatabase.STATUS_CONFIRMED
end

-- Guild members by lower case name with their main/twink role and Discord assignments
local function Members()
    local tags = addon.TagDatabase:GetTags()
    local members = {}
    for _, member in ipairs(addon.GuildMemberAPI:new():GetGuildMembers(true)) do
        local name = addon.CharacterDatabase.NormalizeCharacterName(member.name)
        if name then
            members[name:lower()] = {
                key = name:lower(), name = name, ids = {}, links = {},
                role = addon.TagDatabase:GetAltRole(name, member.rankIndex, tags),
            }
        end
    end
    for _, row in ipairs(addon.CharacterDatabase:GetRows()) do
        local member = members[row.char:lower()]
        if member then
            member.ids[row.id] = row
        end
    end
    return members
end

-- Groups of characters of one player: twinks with their main, and characters of the same Discord ID
local function Groups(members)
    local sorted = {}
    for _, member in pairs(members) do
        sorted[#sorted + 1] = member
    end
    table.sort(sorted, ByKey)

    local function Connect(a, b)
        a.links[b], b.links[a] = true, true
    end
    local firstOfId = {}
    for _, member in ipairs(sorted) do
        local mainName = addon.TagDatabase:GetMain(member.name)
        local main = mainName and members[mainName:lower()]
        if main and member.role == "twink" and main.role == "main" then
            Connect(member, main)
        end
        for id in pairs(member.ids) do
            if firstOfId[id] then
                Connect(member, firstOfId[id])
            else
                firstOfId[id] = member
            end
        end
    end

    local groups, seen = {}, {}
    for _, member in ipairs(sorted) do
        if not seen[member] then
            seen[member] = true
            local group, index = { member }, 1
            while group[index] do
                for other in pairs(group[index].links) do
                    if not seen[other] then
                        seen[other] = true
                        group[#group + 1] = other
                    end
                end
                index = index + 1
            end
            table.sort(group, ByKey)
            groups[#groups + 1] = group
        end
    end
    return groups
end

-- The main of a player without a tagged one: the character assigned first. Confirmed assignments
-- count before suggestions, tagged twinks come last.
local function FirstCharacter(group, id, assigned)
    local function Precedes(a, b)
        if (a.role == "twink") ~= (b.role == "twink") then
            return b.role == "twink"
        end
        local first, second = a.ids[id], b.ids[id]
        if IsConfirmed(first) ~= IsConfirmed(second) then
            return IsConfirmed(first)
        end
        if first.rev ~= second.rev then
            return first.rev < second.rev
        end
        -- Added at once: the order of the import
        local orderA, orderB = assigned[a.key] or math.huge, assigned[b.key] or math.huge
        if orderA ~= orderB then
            return orderA < orderB
        end
        return a.key < b.key
    end
    local first = group[1]
    for _, member in ipairs(group) do
        if Precedes(member, first) then
            first = member
        end
    end
    return first
end

local function Collect(changes, record)
    if record then
        changes.records[#changes.records + 1] = record
    end
    return record ~= nil
end

local function Resolve(group, assigned, changes)
    local ids, count = {}, 0
    for _, member in ipairs(group) do
        for id, assignment in pairs(member.ids) do
            if not ids[id] then
                count = count + 1
                ids[id] = assignment
            elseif IsConfirmed(assignment) then
                ids[id] = assignment
            end
        end
    end
    if #group < 2 or count == 0 then
        return
    end
    if count > 1 then
        changes.conflicts[#changes.conflicts + 1] = { kind = "ids", members = group }
        return
    end

    local id, source = next(ids)
    local mains = {}
    for _, member in ipairs(group) do
        if member.role == "main" then
            mains[#mains + 1] = member
        end
    end
    if #mains > 1 then
        changes.conflicts[#changes.conflicts + 1] = { kind = "mains", members = mains, discordName = source.discordName }
        return
    end

    for _, member in ipairs(group) do
        if not member.ids[id]
            and (assigned[member.key] or not addon.CharacterDatabase:IsDeleted(id, member.name)) then
            changes.assignments[#changes.assignments + 1] = {
                id = id, name = source.discordName, char = member.name, status = source.status,
            }
        end
    end

    local database = addon.TagDatabase
    local main = mains[1] or FirstCharacter(group, id, assigned)
    if main.role ~= "main" then
        Collect(changes, database:SetAltRole(main.name, "main"))
    end
    if database:GetMain(main.name) then
        Collect(changes, database:SetMain(main.name, nil))
    end
    for _, member in ipairs(group) do
        local current = database:GetMain(member.name)
        -- A removed assignment only comes back when the character is assigned again
        if member ~= main and (not current or current:lower() ~= main.key)
            and (assigned[member.key] or not database:IsUnassigned(member.name)) then
            if member.role ~= "twink" then
                Collect(changes, database:SetAltRole(member.name, "twink"))
            end
            if Collect(changes, database:SetMain(member.name, main.name)) then
                changes.linked = changes.linked + 1
            end
        end
    end
end

-- Shown to every player, unlike the log
local function Print(message)
    print("|cFFFFFF00" .. addon.L.ADDON_NAME .. ":|r " .. message)
end

local function Warn(conflict)
    local names = {}
    for index, member in ipairs(conflict.members) do
        names[index] = ColorName(member)
    end
    -- "|" starts an escape sequence in the chat
    local function Escape(text)
        return (text:gsub("|", "||"))
    end

    local message
    if conflict.kind == "mains" then
        message = addon.L("ACCOUNT_CONFLICT_MAINS"):format(Escape(conflict.discordName), table.concat(names, ", "))
    else
        local entries = {}
        for index, member in ipairs(conflict.members) do
            local discordNames = {}
            for _, assignment in pairs(member.ids) do
                discordNames[#discordNames + 1] = Escape(assignment.discordName)
            end
            table.sort(discordNames)
            if #discordNames > 0 then
                entries[#entries + 1] = names[index] .. " (" .. table.concat(discordNames, " / ") .. ")"
            end
        end
        message = addon.L("ACCOUNT_CONFLICT_IDS"):format(table.concat(entries, ", "))
    end
    Print(message)
end

-- Checks the players of the newly assigned characters and completes their main/twink and Discord
-- assignments; without names everybody is checked. Returns the changes and conflicts.
function AccountLinks:Reconcile(characterNames)
    if not addon.Storage:GuildKey() then
        return nil
    end
    local assigned = {}
    for index, characterName in ipairs(characterNames or {}) do
        local name = addon.CharacterDatabase.NormalizeCharacterName(characterName)
        if name and not assigned[name:lower()] then
            assigned[name:lower()] = index
        end
    end

    local changes = { records = {}, assignments = {}, conflicts = {}, linked = 0, added = 0 }
    for _, group in ipairs(Groups(Members())) do
        local affected = characterNames == nil
        for _, member in ipairs(group) do
            affected = affected or assigned[member.key] ~= nil
        end
        if affected then
            Resolve(group, assigned, changes)
        end
    end

    addon.TagSync:PublishRecords(changes.records)
    changes.added = addon.CharacterDatabase:AddAssignments(changes.assignments)
    if changes.added > 0 then
        addon.CharacterSync:Publish()
    end
    for _, conflict in ipairs(changes.conflicts) do
        Warn(conflict)
    end
    return changes
end

-- Set of the Discord IDs of a character
local function IdsOf(characterName)
    local name = addon.CharacterDatabase.NormalizeCharacterName(characterName)
    local key, ids = name and name:lower(), {}
    for _, row in ipairs(addon.CharacterDatabase:GetRows()) do
        if row.char:lower() == key then
            ids[row.id] = true
        end
    end
    return ids
end

-- Follows a deleted assignment: a twink that no longer shares an account with its main leaves it.
function AccountLinks:Removed(discordId, characterName)
    local mainName = addon.TagDatabase:GetMain(characterName)
    if not mainName then
        return
    end
    local mainIds = IdsOf(mainName)
    for id in pairs(IdsOf(characterName)) do
        if mainIds[id] then
            return
        end
    end
    -- The deleted account was the contradicting one, so the one of the main applies now
    if not mainIds[discordId] and next(mainIds) then
        self:Reconcile({ characterName })
        return
    end
    local record = addon.TagDatabase:SetMain(characterName, nil)
    if record then
        addon.TagSync:Publish(record)
    end
end

-- A twink taken from its main no longer shares the Discord account with it.
function AccountLinks:Unassigned(twinkName, mainName)
    local mainIds, removals = IdsOf(mainName), {}
    for id in pairs(IdsOf(twinkName)) do
        if mainIds[id] then
            removals[#removals + 1] = { id = id, char = twinkName }
        end
    end
    if addon.CharacterDatabase:RemoveAssignments(removals) > 0 then
        addon.CharacterSync:Publish()
    end
end

-- Corrects the data of former releases once per guild. Only the guild master does this, when the
-- databases had time to be synchronized.
function AccountLinks:Correct()
    if not self.correctionDue or self.correcting or not addon.Storage:GuildKey()
        or addon.Roles:GetGuildRole() ~= "gm" or addon.Storage:IsCorrected(CORRECTION)
        or (GetNumGuildMembers() or 0) == 0 or #addon.CharacterDatabase:GetRows() == 0 then
        return false
    end
    -- The changes fire events that lead here again
    self.correcting = true
    local changes = self:Reconcile()
    addon.Storage:SetCorrected(CORRECTION)
    self.correcting = false
    Print(addon.L("ACCOUNT_CORRECTION_DONE"):format(changes.added, changes.linked, #changes.conflicts))
    return true
end

-- A late loaded guild or roster
for _, eventName in ipairs({ "ROLE_CHANGED", "GUILD_ROSTER_CHANGED" }) do
    addon.events:Register("core.accountlinks", eventName, function()
        AccountLinks:Correct()
    end)
end

if CreateFrame then
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", function()
        if C_Timer and C_Timer.After then
            C_Timer.After(CORRECTION_DELAY, function()
                AccountLinks.correctionDue = true
                AccountLinks:Correct()
            end)
        end
    end)
    AccountLinks.eventFrame = frame
end

addon.AccountLinks = AccountLinks
addon.core.AccountLinks = AccountLinks
