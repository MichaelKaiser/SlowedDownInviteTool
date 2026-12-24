-- SlowedDownInviteTool - Englische Lokalisierung (enUS)
-- Phase 10: Expanded localization with all UI strings

local addonName, addon = ...

local L_enUS = {
    -- Addon Name & Titel
    ADDON_NAME = "SlowedDownInviteTool",
    WINDOW_TITLE = "InviteList",
    SETTINGS_TITLE = "Settings",
    SETTINGS_TAB_VERSIONS = "Versions",
    VERSIONS_WAITING = "Collecting version reports from guild members...",
    VERSIONS_NOT_IN_GUILD = "You must be in a guild to request versions.",
    VERSIONS_UNAVAILABLE = "Addon channel communication is unavailable.",
    VERSIONS_EMPTY = "No addon versions received yet.",
    SETTINGS_TAB_MAPPING_IMPORT = "Mapping Import",
    SETTINGS_TAB_MANAGE_CHARS = "Manage Chars",
    MAPPING_IMPORT_DESC = "Paste the JSON string with the Discord ID to character assignments:",
    MAPPING_IMPORT_EMPTY = "Please paste a JSON string first.",
    MAPPING_IMPORT_INVALID_JSON = "The text is not valid JSON: %s",
    MAPPING_IMPORT_INVALID_FORMAT = "The JSON does not contain Discord ID assignments.",
    MAPPING_IMPORT_RESULT = "Imported: %d new, %d updated, %d unchanged.",
    MAPPING_IMPORT_SKIPPED = "%d invalid entries skipped.",
    MANAGE_CHARS_EMPTY = "No character assignments in the database yet.",
    MANAGE_CHARS_HINT = "Checked = confirmed. Changes take effect after \"Apply\".",
    MANAGE_CHARS_APPLIED = "%d status changes applied.",
    MANAGE_CHARS_NO_CHANGES = "No status changes to apply.",
    MANAGE_CHARS_MANUAL_ADD = "Add manually",
    MANUAL_EDITOR_TITLE = "Add character assignment",
    MANUAL_CHARACTER = "Character:",
    MANUAL_DISCORD_NAME = "Discord name:",
    MANUAL_DISCORD_ID = "Discord ID:",
    MANUAL_NONE = "None",
    MANUAL_NOT_IN_GUILD = "You must be in a guild.",
    MANUAL_INVALID_CHARACTER = "Select a guild member without an assignment.",
    MANUAL_INVALID_NAME = "Enter a Discord name of at most 40 characters.",
    MANUAL_INVALID_ID = "The Discord ID must contain 17 to 20 digits.",
    MANUAL_ID_MISMATCH = "This Discord ID already belongs to a different Discord name.",
    MANUAL_ADD_FAILED = "The assignment could not be saved.",
    MANUAL_ADD_SUCCESS = "Assignment saved as unconfirmed.",
    CHARACTER_LIST_TITLE = "Characters",
    CHARACTER_LIST_EMPTY = "No character assignments in the database yet.",
    CHARACTER_LIST_NO_MATCH = "No entries match the search.",
    COLUMN_DISCORD = "Discord name",
    COLUMN_CONFIRMED = "Confirmed",
    BUTTON_APPLY = "Apply",
    GUILD_MEETING_EMPTY = "No guild members were found.",
    BROKER_NO_GUILD = "No guild",
    BROKER_MOTD = "Message of the day: %s",
    BROKER_NAME = "Name",
    BROKER_LEVEL = "Level",
    BROKER_RANK = "Rank",
    BROKER_NOTE = "Public Note",
    BROKER_HINT = "Left-click: Whisper  |  Right-click: Invite",
    BROKER_WHISPER_UNAVAILABLE = "Whisper chat is not available.",
    BROKER_INVITE_UNAVAILABLE = "Group invitations are not available.",
    CONFIG_GROUP_BROKER = "Broker tooltip",
    CONFIG_DESC_BROKER_FONT = "Font used in the guild broker tooltip",
    CONFIG_DESC_BROKER_SIZE = "Font size in the guild broker tooltip",
    CONFIG_BROKER_BACKGROUND = "Tooltip background",
    CONFIG_BROKER_DEFAULT_BACKGROUND = "Blizzard tooltip",
    CONFIG_DESC_BROKER_BACKGROUND = "Background texture of the broker tooltip",
    CONFIG_DESC_BROKER_COLOR = "Color and opacity of the broker tooltip background",
    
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
    BUTTON_GUILD_MEETING = "Guild Meeting",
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
    IMPORT_EMPTY = "JSON string is empty. Please paste JSON.",
    IMPORT_UNAVAILABLE = "JSON parser or validator not available",
    IMPORT_VALIDATION_FAILED = "Validation errors:",
    IMPORT_MORE_ERRORS = "... (%d more errors)",
    IMPORT_MEMBER_ERROR = "Member %d: %s",
    
    -- Einladungs-Meldungen
    INVITE_SUCCESS = "Invited %d member(s) to the group",
    INVITE_ERROR = "Could not invite member: %s",
    INVITE_ALREADY_IN_GROUP = "Already in group",
    INVITE_NO_CHARACTER = "No character selected",
    INVITE_GROUP_FULL = "Group is full",
    INVITE_QUEUE_LABEL = "Invite Queue",
    INVITE_EXECUTING = "Inviting %d member(s)...",
    INVITE_PARTIAL_SUCCESS = "%d of %d members invited",
    INVITE_RAID_CONFIRM = "The invite list contains more than 5 participants. Convert the group to a raid?",
    INVITE_RAID_SOLO = "You can convert to a raid once someone joins your group. You will be asked again the next time you invite.",
    INVITE_RAID_FAILED = "The raid conversion was not confirmed. No further invitations were sent.",
    INVITE_RAID_DIALOG_UNAVAILABLE = "The raid conversion confirmation could not be displayed. No invitations were sent.",
    
    -- Tooltip-Texte
    MINIMAP_BUTTON_HINT = "Left-click: Open | Right-click: Config",
    WINDOW_MINIMIZE_HINT = "Minimize window",
    WINDOW_CLOSE_HINT = "Close window",
    CHECKBOX_UNCHECKED_HINT = "Do not select",
    CHECKBOX_CHECKED_HINT = "Select",
    CHECKBOX_LOCKED_HINT = "Already in group",
    EXPAND_CATEGORY_HINT = "Expand category",
    COLLAPSE_CATEGORY_HINT = "Collapse category",
    
    -- Fehlermeldungen
    ERROR_NOT_LEADER = "You must be the group/raid leader",
    ERROR_NO_DATA = "No event data imported",
    ERROR_GUILD_NOT_FOUND = "Guild information not available",
    ERROR_INVALID_MEMBER = "Invalid member: %s",
    ERROR_NETWORK = "Network error: %s",
    ERROR_PARSE_JSON = "Cannot parse JSON: %s",
    ERROR_MISSING_FIELD = "Required field missing: %s",
    
    -- Spalten-Header
    COLUMN_CHARACTER = "Character",
    COLUMN_VERSION = "Version",
    COLUMN_ZONE = "Zone",
    COLUMN_STATUS = "Status",
    COLUMN_SELECT = "Select",
    COLUMN_CLASS = "Class",
    COLUMN_SPEC = "Specialization",
    
    -- Status-Texte
    STATUS_ACTIVE = "Active",
    STATUS_BANK = "Bank",
    STATUS_LATE = "Late",
    STATUS_INVITED = "Invited",
    STATUS_IN_GROUP = "In Group",
    STATUS_OFFLINE = "Offline",
    STATUS_ONLINE = "Online",
    STATUS_AWAY = "Away",
    STATUS_DND = "Do Not Disturb",
    
    -- Konfiguration
    CONFIG_MINIMAP_BUTTON = "Show Minimap Button",
    CONFIG_WINDOW_WIDTH = "Window Width",
    CONFIG_WINDOW_HEIGHT = "Window Height",
    CONFIG_BORDER_WIDTH = "Border Width",
    CONFIG_BACKGROUND_COLOR = "Background Color",
    CONFIG_FONT = "Font",
    CONFIG_FONT_SIZE = "Font Size",
    CONFIG_PROFILE = "Character-specific Settings",
    CONFIG_SAVE_WINDOW_STATE = "Save window size",
    CONFIG_AUTO_MINIMIZE = "Auto-minimize after invite",
    CONFIG_CONFIRM_BEFORE_INVITE = "Confirm before inviting",
    CONFIG_SHOW_TOOLTIPS = "Show tooltips",
    
    CONFIG_DESC_MINIMAP_BUTTON = "Show a button on the minimap for quick access",
    CONFIG_DESC_WINDOW_WIDTH = "Width of the window in pixels",
    CONFIG_DESC_WINDOW_HEIGHT = "Height of the window in pixels",
    CONFIG_DESC_BORDER_WIDTH = "Thickness of the window border in pixels",
    CONFIG_DESC_BACKGROUND_COLOR = "Color of the window background (HTML format)",
    CONFIG_DESC_FONT = "Choose the font for UI text",
    CONFIG_DESC_FONT_SIZE = "Size of the font in points",
    CONFIG_DESC_PROFILE = "Save settings per character instead of globally",
    
    CONFIG_GROUP_GENERAL = "General",
    CONFIG_GROUP_WINDOW = "Window",
    CONFIG_GROUP_APPEARANCE = "Appearance",
    CONFIG_GROUP_PROFILE = "Profiles",
    CONFIG_WINDOW_LOCKED = "Lock window",
    CONFIG_DESC_WINDOW_LOCKED = "Prevent the window from being moved with the mouse",
    CONFIG_DEBUG_MODE = "Debug mode",
    CONFIG_DESC_DEBUG_MODE = "Enable detailed logging output",
    CONFIG_WINDOW_OPACITY = "Window opacity",
    CONFIG_DESC_WINDOW_OPACITY = "Opacity of the main window",
    CONFIG_UNAVAILABLE = "Configuration libraries not available",
    
    -- Slash-Befehle
    SLASH_HELP = "Available commands: /sdit, /sdit config",
    SLASH_TOGGLE = "Toggle the window",
    SLASH_HELP_CMD = "Show this help",
    SLASH_DEBUG = "Toggle debug mode",
    SLASH_UNKNOWN = "Unknown command: %s",
    SLASH_WINDOW_UNAVAILABLE = "Main window not available",
    SLASH_CONFIG_UNAVAILABLE = "Configuration UI not available",
    SLASH_DEBUG_STATE = "Debug mode: %s",
    STATE_ENABLED = "enabled",
    STATE_DISABLED = "disabled",
    SLASH_SHOW = "Open the window",
    SLASH_HIDE = "Close the window",
    SLASH_CONFIG = "Open configuration",
    SLASH_STATUS = "Show status",
    SLASH_VERSION = "Show version",
    SLASH_RESET = "Reset settings",
    
    -- Info-Texte
    INFO_NO_MEMBERS = "No members imported yet",
    INFO_NO_GUILD_MEMBERS = "No online guild members available",
    INFO_IMPORT_HINT = "Click 'Import' to load event data",
    INFO_SELECT_MEMBERS = "Select members to invite",
    INFO_GROUP_FULL = "Group has reached its size limit",
    
    -- Validierungs-Fehlermeldungen
    VALIDATION_MISSING_EVENT = "Event information missing",
    VALIDATION_MISSING_MEMBERS = "Members list missing",
    VALIDATION_INVALID_ROLE = "Invalid role (must be Tank, Heal, or DPS)",
    VALIDATION_INVALID_STATUS = "Invalid status (must be active, bank, or late)",
    VALIDATION_INVALID_DISCORD_ID = "Invalid Discord ID format",
    VALIDATION_MISSING_DISCORD = "Discord information missing",
    VALIDATION_MISSING_ROLE = "Role missing",
    VALIDATION_MISSING_STATUS = "Status missing",
    
    -- Pluralisierung (Singular/Plural)
    MEMBER_SINGULAR = "member",
    MEMBER_PLURAL = "members",
    CHARACTER_SINGULAR = "character",
    CHARACTER_PLURAL = "characters",
    CATEGORY_SINGULAR = "category",
    CATEGORY_PLURAL = "categories",
    INVITATION_SINGULAR = "invitation",
    INVITATION_PLURAL = "invitations",
    
    -- UI-Zustände
    STATE_MINIMIZED = "Minimized",
    STATE_MAXIMIZED = "Maximized",
    STATE_LOADING = "Loading...",
    STATE_SAVING = "Saving...",
    STATE_ERROR = "Error",
    STATE_SUCCESS = "Success",
    
    -- Dropdown-Optionen
    DROPDOWN_EMPTY = "-- Select a character --",
    DROPDOWN_NONE = "None available",
    DROPDOWN_SELECT = "Select...",
    DROPDOWN_LOADING = "Loading...",
    
    -- Feedback-Meldungen (Toast-Benachrichtigungen)
    FEEDBACK_IMPORT_OK = "✓ Import successful",
    FEEDBACK_IMPORT_FAIL = "✗ Import failed",
    FEEDBACK_INVITE_OK = "✓ Invitations sent",
    FEEDBACK_INVITE_FAIL = "✗ Invitation failed",
    FEEDBACK_CONFIG_SAVED = "✓ Settings saved",
    FEEDBACK_CONFIG_RESET = "✓ Settings reset",
    
    -- Textfeld-Platzhalter
    INPUT_PLACEHOLDER_JSON = "Paste JSON here (Ctrl+V)...",
    INPUT_PLACEHOLDER_SEARCH = "Search...",
    
    -- Event-bezogene Texte
    EVENT_NAME = "Event Name",
    EVENT_INSTANCE = "Instance/Raid",
    EVENT_DATE = "Date",
    EVENT_TIME = "Time",
    EVENT_MEMBERS_TOTAL = "Total Members",
    
    -- Guild-bezogene Texte
    GUILD_MEMBER_COUNT = "Guild Members",
    GUILD_ONLINE_COUNT = "Online",
    GUILD_CLASS = "Class",
    GUILD_LEVEL = "Level",
    GUILD_ZONE = "Zone",
    
    -- Performance-Meldungen
    PERF_SLOW_RENDER = "⚠ Rendering slow (%.0fms)",
    PERF_SLOW_JSON = "⚠ JSON processing slow (%.0fms)",
    PERF_SLOW_INVITE = "⚠ Invite processing slow (%.0fms)",
    
    -- Debug-Meldungen (nur bei DEBUG=true)
    DEBUG_LOADED = "DEBUG: Addon loaded",
    DEBUG_UNLOADED = "DEBUG: Addon unloaded",
    DEBUG_EVENT = "DEBUG: Event: %s",
    DEBUG_MEMBER_ADDED = "DEBUG: Member added: %s",
    DEBUG_IMPORT_START = "DEBUG: Import started",
    DEBUG_IMPORT_END = "DEBUG: Import completed (%dms)",
}

addon.L_enUS = L_enUS
return L_enUS
