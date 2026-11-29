-- SlowedDownInviteTool - Englische Lokalisierung (enUS)

local addonName, addon = ...

local L_enUS = {
    -- Addon Name & Titel
    ADDON_NAME = "SlowedDownInviteTool",
    WINDOW_TITLE = "InviteList",
    
    -- Kategorie-Namen
    CATEGORY_ACTIVE = "Active",
    CATEGORY_BANK = "Bank",
    CATEGORY_LATE = "Late",
    
    -- Rollen-Namen
    ROLE_TANK = "Tank",
    ROLE_HEAL = "Healer",
    ROLE_DPS = "DPS",
    
    -- Buttons
    BUTTON_IMPORT = "Import",
    BUTTON_INVITE = "Invite",
    BUTTON_MINIMIZE = "_",
    BUTTON_CLOSE = "×",
    BUTTON_CONFIRM = "Confirm",
    BUTTON_CANCEL = "Cancel",
    
    -- Dialog-Titel und Nachrichten
    IMPORT_DIALOG_TITLE = "Import Event Data",
    IMPORT_DIALOG_DESC = "Paste your WoWGroupPlanner JSON export here:",
    IMPORT_SUCCESS = "Event data imported successfully!",
    IMPORT_ERROR = "Error importing data: %s",
    IMPORT_INVALID_JSON = "Invalid JSON format",
    IMPORT_INVALID_SCHEMA = "JSON does not match required format",
    
    -- Einladungs-Meldungen
    INVITE_SUCCESS = "Invited %d member(s) to the group",
    INVITE_ERROR = "Could not invite member: %s",
    INVITE_ALREADY_IN_GROUP = "Already in group",
    INVITE_NO_CHARACTER = "No character selected",
    INVITE_GROUP_FULL = "Group is full",
    
    -- Tooltip-Texte
    MINIMAP_BUTTON_HINT = "Left-click: Open | Right-click: Config",
    
    -- Fehlermeldungen
    ERROR_NOT_LEADER = "You must be the group/raid leader",
    ERROR_NO_DATA = "No event data imported",
    ERROR_GUILD_NOT_FOUND = "Guild information not available",
    
    -- Spalten-Header
    COLUMN_CHARACTER = "Character",
    COLUMN_ZONE = "Zone",
    COLUMN_STATUS = "Status",
    COLUMN_SELECT = "Select",
    
    -- Status-Texte
    STATUS_ACTIVE = "Active",
    STATUS_BANK = "Bank",
    STATUS_LATE = "Late",
    STATUS_INVITED = "Invited",
    STATUS_IN_GROUP = "In Group",
    
    -- Konfiguration
    CONFIG_MINIMAP_BUTTON = "Show Minimap Button",
    CONFIG_WINDOW_WIDTH = "Window Width",
    CONFIG_WINDOW_HEIGHT = "Window Height",
    CONFIG_BORDER_WIDTH = "Border Width",
    CONFIG_BACKGROUND_COLOR = "Background Color",
    CONFIG_FONT = "Font",
    CONFIG_FONT_SIZE = "Font Size",
    CONFIG_PROFILE = "Character-specific Settings",
    
    -- Slash-Befehle
    SLASH_HELP = "Available commands: /sdit, /sdit config",
    
    -- Info-Texte
    INFO_NO_MEMBERS = "No members imported yet",
    INFO_NO_GUILD_MEMBERS = "No online guild members available",
    
    -- Validierungs-Fehlermeldungen
    VALIDATION_MISSING_EVENT = "Event information missing",
    VALIDATION_MISSING_MEMBERS = "Members list missing",
    VALIDATION_INVALID_ROLE = "Invalid role (must be Tank, Heal, or DPS)",
    VALIDATION_INVALID_STATUS = "Invalid status (must be active, bank, or late)",
    VALIDATION_INVALID_DISCORD_ID = "Invalid Discord ID format",
}

addon.L_enUS = L_enUS
return L_enUS
