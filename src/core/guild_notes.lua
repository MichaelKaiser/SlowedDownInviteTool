-- SlowedDownInviteTool - Guild Note Tags
-- Marks confirmed characters in the guild notes: the public note ends with [DC:<Discord name>],
-- the officer note ends with [DC:<Discord ID>].

local addonName, addon = ...

-- The client truncates guild notes at 31 characters
local NOTE_LIMIT = 31

local GuildNotes = {
    NOTE_LIMIT = NOTE_LIMIT,
}

function GuildNotes.BuildTag(value)
    return "[DC:" .. value .. "]"
end

-- Returns the note with the tag at its end, the unchanged note if it already ends with the tag,
-- or nil plus "too_long" when the tag does not fit into the note.
function GuildNotes.AppendTag(note, tag)
    note = note or ""
    if note:sub(-#tag) == tag then
        return note
    end

    -- A tag of an earlier assignment (e.g. a renamed Discord account) is replaced
    local base = note:gsub("%s*%[DC:[^%]]*%]%s*$", "")
    base = base:match("^%s*(.-)%s*$")
    local updated = base == "" and tag or (base .. " " .. tag)
    if #updated > NOTE_LIMIT then
        return nil, "too_long"
    end
    return updated
end

local function CanEdit(globalName)
    local check = _G[globalName]
    return type(check) == "function" and check() and true or false
end

-- Only the classic roster functions are used: C_GuildInfo.SetNote is a protected function that addons
-- cannot call (the client raises ADDON_ACTION_FORBIDDEN, which pcall does not catch).
local function GetNoteSetter(isPublic)
    local setter = isPublic and _G.GuildRosterSetPublicNote or _G.GuildRosterSetOfficerNote
    return type(setter) == "function" and setter or nil
end

function GuildNotes.IsSupported()
    return GetNoteSetter(true) ~= nil and GetNoteSetter(false) ~= nil
end

local function WriteNote(member, text, isPublic)
    local setter = GetNoteSetter(isPublic)
    return setter ~= nil and pcall(setter, member.guildIndex, text)
end

-- Writes the tags for all confirmed assignments of the database into the guild notes this player
-- may edit. Returns { updated = <notes written>, skipped = <notes that could not be written> };
-- unsupported is set when the client offers no way for addons to change guild notes.
function GuildNotes:Sync()
    local summary = { updated = 0, skipped = 0 }
    local database = addon.CharacterDatabase
    if not database or not addon.GuildMemberAPI or not IsInGuild or not IsInGuild() then
        return summary
    end
    if not GuildNotes.IsSupported() then
        summary.unsupported = true
        return summary
    end

    local assignments = {}
    for _, assignment in ipairs(database:GetConfirmedAssignments()) do
        assignments[assignment.char:lower()] = assignment
    end
    if next(assignments) == nil then
        return summary
    end

    local canEditPublic = CanEdit("CanEditPublicNote")
    local canEditOfficer = CanEdit("CanEditOfficerNote")
    local members = addon.GuildMemberAPI:new():GetGuildMembers(true)

    for _, member in ipairs(members) do
        local assignment = assignments[member.name:lower()]
        if assignment then
            local targets = {
                { isPublic = true, canEdit = canEditPublic, current = member.note, value = assignment.discordName },
                { isPublic = false, canEdit = canEditOfficer, current = member.offnote, value = assignment.id },
            }
            for _, target in ipairs(targets) do
                local tag = GuildNotes.BuildTag(target.value)
                local updated, reason = GuildNotes.AppendTag(target.current, tag)
                if reason then
                    summary.skipped = summary.skipped + 1
                elseif updated ~= (target.current or "") then
                    if target.canEdit and WriteNote(member, updated, target.isPublic) then
                        summary.updated = summary.updated + 1
                    else
                        summary.skipped = summary.skipped + 1
                    end
                end
            end
        end
    end

    return summary
end

addon.GuildNotes = GuildNotes
addon.core.GuildNotes = GuildNotes

return GuildNotes
