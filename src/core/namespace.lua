-- SlowedDownInviteTool - Namespace Setup
-- Must be the first Lua file in the TOC so every later module can rely on these tables.

local addonName, addon = ...

addon.ASSET_PATH = "Interface\\AddOns\\" .. addonName .. "\\assets\\"

addon.db = addon.db or {}
addon.data = addon.data or {}
addon.ui = addon.ui or {}
addon.events = addon.events or {}
addon.utils = addon.utils or {}
addon.core = addon.core or {}
