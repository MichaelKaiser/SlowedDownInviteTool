-- SlowedDownInviteTool - Main Entry Point
-- Addon metadata and global access; lifecycle, logging and commands live in src/.

local addonName, addon = ...
_G[addonName] = addon

-- ============================================================================
-- Version & Metadata
-- ============================================================================

-- The TOC is the single source of truth: release builds only rewrite its "## Version" line.
local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
addon.VERSION = getMetadata and getMetadata(addonName, "Version") or "0.1.0"
addon.AUTHOR = "SlowedDown Dev Team"
addon.DEBUG = false
