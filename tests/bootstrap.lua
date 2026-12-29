-- SlowedDownInviteTool - Test bootstrap
-- Emulates the WoW addon loader outside the game: every module is called with
-- (addonName, addon) just like WoW does for each file listed in the TOC.

local ADDON_NAME = "SlowedDownInviteTool"

_G.GetTime = _G.GetTime or function() return os.clock() end
_G.GetLocale = _G.GetLocale or function() return "enUS" end
_G.C_Timer = _G.C_Timer or { After = function() end }

local addon = {}
_G[ADDON_NAME] = addon

local function loadModule(path)
    local chunk, err = loadfile(path)
    if not chunk then
        error(err, 0)
    end
    return chunk(ADDON_NAME, addon)
end

-- Same order as the TOC: namespace and locale first, then the logger.
loadModule("src/core/namespace.lua")
loadModule("src/locales/locale.lua")
loadModule("src/locales/enUS.lua")
loadModule("src/locales/deDE.lua")
loadModule("src/utils/logger.lua")
loadModule("src/core/storage.lua")

-- Resolve "src.x.y" and "src/x/y" through the addon loader. require() itself caches results.
table.insert(package.loaders, 2, function(name)
    local normalized = name:gsub("/", ".")
    if not normalized:match("^src%.") then
        return nil
    end

    return function()
        if normalized ~= name then
            return require(normalized)
        end
        return loadModule((normalized:gsub("%.", "/")) .. ".lua")
    end
end)

local bootstrap = { addon = addon, addonName = ADDON_NAME }
return bootstrap
