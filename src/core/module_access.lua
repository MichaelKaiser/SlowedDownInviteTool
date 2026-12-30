-- SlowedDownInviteTool - Access to Modules that need a Right
-- Such a module is switched off while the player lacks the right and never starts by itself when
-- the right arrives: the player is asked. SDIT_Config.moduleAccess remembers per character:
--   "none"     no access at the last check
--   "offered"  access was gained and the player has not answered yet
--   "granted"  access is known and the player's choice counts

local addonName, addon = ...

local ModuleAccess = {}

local function State(id)
    return addon.SettingsManager:GetSetting("moduleAccess", id)
end

local function SetState(id, state)
    addon.SettingsManager:SetSetting("moduleAccess", id, state)
end

-- Rights can only be judged once the guild is known and the roster lists the own character;
-- before that the full name, and with it the own tags, may be missing.
local function CanJudge()
    local role = addon.Roles:GetGuildRole()
    if role == "none" or role == "unknown" or not addon.Storage:GuildKey()
        or not GetNumGuildMembers or not GetGuildRosterInfo then
        return false
    end
    local own = addon.GuildMemberAPI.GetCharacterName("player")
    for index = 1, (GetNumGuildMembers()) or 0 do
        local name = GetGuildRosterInfo(index)
        if own and name and (name:match("^([^%-]+)") or name):lower() == own:lower() then
            return true
        end
    end
    return false
end

-- ids: the offered modules; selected: set of the ids to activate
function ModuleAccess:Answer(ids, selected)
    -- All answered first: activating a module checks the access again
    for _, id in ipairs(ids) do
        SetState(id, "granted")
    end
    for _, id in ipairs(ids) do
        if selected[id] then
            addon.Modules:SetEnabled(id, true)
        end
    end
end

function ModuleAccess:_Present(ids)
    if #ids == 0 then
        if self.dialog then
            self.dialog:Hide()
        end
        return
    end
    self.dialog = self.dialog or addon.ModuleOfferDialog:new(function(answered, selected)
        self:Answer(answered, selected)
    end)
    self.dialog:Show(ids)
end

function ModuleAccess:Check()
    if self.checking or not CanJudge() then
        return
    end
    self.checking = true
    local offers = {}
    for _, id in ipairs(addon.Modules:GetIds()) do
        if addon.Modules:Get(id).needsRight then
            local state = State(id)
            if not addon.Modules:GetAvailability(id) then
                if state ~= "none" then
                    SetState(id, "none")
                    addon.Modules:SetEnabled(id, false)
                end
            elseif (state == "none" or state == "offered") and not addon.Modules:IsEnabled(id) then
                SetState(id, "offered")
                offers[#offers + 1] = id
            else
                SetState(id, "granted")
            end
        end
    end
    self.checking = false
    self:_Present(offers)
end

-- Call after Modules:Start(). Covers logins, changed tags and tag rights (ROLE_CHANGED), guild
-- rank changes and modules switched in the options.
function ModuleAccess:Start()
    for _, eventName in ipairs({ "ROLE_CHANGED", "GUILD_ROSTER_CHANGED", "MODULES_CHANGED" }) do
        addon.events:Register("core.moduleaccess", eventName, function()
            self:Check()
        end)
    end
    if C_GuildInfo and C_GuildInfo.GuildRoster then
        C_GuildInfo.GuildRoster()
    elseif GuildRoster then
        GuildRoster()
    end
    self:Check()
end

addon.ModuleAccess = ModuleAccess
addon.core.ModuleAccess = ModuleAccess
