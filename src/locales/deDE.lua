-- SlowedDownInviteTool - Deutsche Lokalisierung (deDE)
-- Phase 10: Expanded localization with all UI strings

local addonName, addon = ...

local L_deDE = {
    -- Addon-Name & Titel
    ADDON_NAME = "SlowedDownInviteTool",
    WINDOW_TITLE = "InviteList",
    SETTINGS_TITLE = "Einstellungen",
    SETTINGS_TAB_VERSIONS = "Versionen",
    VERSIONS_WAITING = "Versionsmeldungen der Gildenmitglieder werden gesammelt...",
    VERSIONS_NOT_IN_GUILD = "Für die Versionsabfrage musst du in einer Gilde sein.",
    VERSIONS_UNAVAILABLE = "Addon-Channel-Kommunikation ist nicht verfügbar.",
    VERSIONS_EMPTY = "Noch keine Addon-Versionen empfangen.",
    SETTINGS_TAB_MAPPING_IMPORT = "Zuordnungsimport",
    SETTINGS_TAB_MANAGE_CHARS = "Manage Chars",
    MAPPING_IMPORT_DESC = "Füge den JSON-String mit den Zuordnungen von Discord-ID zu Charakteren ein:",
    MAPPING_IMPORT_EMPTY = "Bitte zuerst einen JSON-String einfügen.",
    MAPPING_IMPORT_INVALID_JSON = "Der Text ist kein gültiges JSON: %s",
    MAPPING_IMPORT_INVALID_FORMAT = "Das JSON enthält keine Discord-ID-Zuordnungen.",
    MAPPING_IMPORT_RESULT = "Importiert: %d neu, %d aktualisiert, %d unverändert.",
    MAPPING_IMPORT_SKIPPED = "%d ungültige Einträge übersprungen.",
    MANAGE_CHARS_EMPTY = "Noch keine Charakterzuordnungen in der Datenbank.",
    MANAGE_CHARS_HINT = "Haken = bestätigt. Änderungen gelten erst nach \"Übernehmen\".",
    MANAGE_CHARS_APPLIED = "%d Statusänderungen übernommen.",
    MANAGE_CHARS_NO_CHANGES = "Keine Statusänderungen zum Übernehmen.",
    MANAGE_CHARS_MANUAL_ADD = "Manuell Zufügen",
    MANUAL_EDITOR_TITLE = "Charakterzuordnung hinzufügen",
    MANUAL_CHARACTER = "Charname:",
    MANUAL_DISCORD_NAME = "Discordname:",
    MANUAL_DISCORD_ID = "DiscordID:",
    MANUAL_NONE = "None",
    MANUAL_NOT_IN_GUILD = "Du musst in einer Gilde sein.",
    MANUAL_INVALID_CHARACTER = "Wähle ein noch nicht zugeordnetes Gildenmitglied.",
    MANUAL_INVALID_NAME = "Gib einen Discordnamen mit maximal 40 Zeichen ein.",
    MANUAL_INVALID_ID = "Die Discord-ID muss aus 17 bis 20 Ziffern bestehen.",
    MANUAL_ID_MISMATCH = "Diese Discord-ID gehört bereits zu einem anderen Discordnamen.",
    MANUAL_ADD_FAILED = "Die Zuordnung konnte nicht gespeichert werden.",
    MANUAL_ADD_SUCCESS = "Zuordnung als unbestätigt gespeichert.",
    CHARACTER_LIST_TITLE = "Charaktere",
    CHARACTER_LIST_EMPTY = "Noch keine Charakterzuordnungen in der Datenbank.",
    CHARACTER_LIST_NO_MATCH = "Keine Einträge passen zur Suche.",
    COLUMN_DISCORD = "Discord-Name",
    COLUMN_CONFIRMED = "Bestätigt",
    BUTTON_APPLY = "Übernehmen",
    GUILD_MEETING_EMPTY = "Es wurden keine Gildenmitglieder gefunden.",
    BROKER_NO_GUILD = "Keine Gilde",
    BROKER_MOTD = "Nachricht des Tages: %s",
    BROKER_NAME = "Name",
    BROKER_LEVEL = "Level",
    BROKER_RANK = "Rang",
    BROKER_NOTE = "Öffentliche Notiz",
    BROKER_HINT = "Linksklick: Flüstern  |  Rechtsklick: Einladen",
    BROKER_WHISPER_UNAVAILABLE = "Der Flüsterchat ist nicht verfügbar.",
    BROKER_INVITE_UNAVAILABLE = "Gruppeneinladungen sind nicht verfügbar.",
    CONFIG_GROUP_BROKER = "Broker-Tooltip",
    CONFIG_DESC_BROKER_FONT = "Schriftart für den Gilden-Broker-Tooltip",
    CONFIG_DESC_BROKER_SIZE = "Schriftgröße im Gilden-Broker-Tooltip",
    CONFIG_BROKER_BACKGROUND = "Tooltip-Hintergrund",
    CONFIG_BROKER_DEFAULT_BACKGROUND = "Blizzard-Tooltip",
    CONFIG_DESC_BROKER_BACKGROUND = "Hintergrundtextur des Broker-Tooltips",
    CONFIG_DESC_BROKER_COLOR = "Farbe und Deckkraft des Broker-Tooltip-Hintergrunds",
    
    -- Kategorie-Namen
    CATEGORY_ACTIVE = "Angemeldet",
    CATEGORY_BANK = "Bank",
    CATEGORY_LATE = "Später",
    
    -- Rollen-Namen
    ROLE_TANK = "Tank",
    ROLE_HEAL = "Heiler",
    ROLE_DPS = "DD",
    
    -- Buttons
    BUTTON_IMPORT = "Import",
    BUTTON_INVITE = "Einladen",
    BUTTON_GUILD_MEETING = "Gildenversammlung",
    BUTTON_MINIMIZE = "_",
    BUTTON_CLOSE = "×",
    BUTTON_CONFIRM = "Bestätigen",
    BUTTON_CANCEL = "Abbrechen",
    
    -- Dialog-Titel und Nachrichten
    IMPORT_DIALOG_TITLE = "Eventdaten importieren",
    IMPORT_DIALOG_DESC = "Füge deinen WoWGroupPlanner JSON-Export ein:",
    IMPORT_SUCCESS = "Eventdaten erfolgreich importiert!",
    IMPORT_ERROR = "Fehler beim Import: %s",
    IMPORT_INVALID_JSON = "Ungültiges JSON-Format",
    IMPORT_INVALID_SCHEMA = "JSON entspricht nicht dem erforderlichen Format",
    IMPORT_EMPTY = "JSON-String ist leer. Bitte JSON einfügen.",
    IMPORT_UNAVAILABLE = "JSON-Parser oder Validator nicht verfügbar",
    IMPORT_VALIDATION_FAILED = "Validierungsfehler:",
    IMPORT_MORE_ERRORS = "... (%d weitere Fehler)",
    IMPORT_MEMBER_ERROR = "Mitglied %d: %s",
    
    -- Einladungs-Meldungen
    INVITE_SUCCESS = "%d Mitglied(er) wurden eingeladen",
    INVITE_ERROR = "Konnte Mitglied nicht einladen: %s",
    INVITE_ALREADY_IN_GROUP = "Bereits in der Gruppe",
    INVITE_NO_CHARACTER = "Kein Charakter ausgewählt",
    INVITE_GROUP_FULL = "Gruppe ist voll",
    INVITE_QUEUE_LABEL = "Einladungswarteschlange",
    INVITE_EXECUTING = "Laden %d Mitglied(er) ein...",
    INVITE_PARTIAL_SUCCESS = "%d von %d Mitgliedern eingeladen",
    INVITE_RAID_CONFIRM = "Die Einladeliste enthält mehr als 5 Teilnehmer. Soll die Gruppe in einen Schlachtzug umgewandelt werden?",
    INVITE_RAID_SOLO = "Eine Umwandlung ist erst möglich, wenn jemand der Gruppe beigetreten ist. Beim nächsten Einladen wirst du erneut gefragt.",
    INVITE_RAID_FAILED = "Die Umwandlung in einen Schlachtzug wurde nicht bestätigt. Es wurden keine weiteren Einladungen gesendet.",
    INVITE_RAID_DIALOG_UNAVAILABLE = "Die Bestätigung zur Schlachtzugsumwandlung konnte nicht angezeigt werden. Es wurden keine Einladungen gesendet.",
    
    -- Tooltip-Texte
    MINIMAP_BUTTON_HINT = "Linksklick: Öffnen | Rechtsklick: Konfiguration",
    WINDOW_MINIMIZE_HINT = "Fenster minimieren",
    WINDOW_CLOSE_HINT = "Fenster schließen",
    CHECKBOX_UNCHECKED_HINT = "Nicht auswählen",
    CHECKBOX_CHECKED_HINT = "Auswählen",
    CHECKBOX_LOCKED_HINT = "Bereits in der Gruppe",
    EXPAND_CATEGORY_HINT = "Kategorie ausklappen",
    COLLAPSE_CATEGORY_HINT = "Kategorie einklappen",
    
    -- Fehlermeldungen
    ERROR_NOT_LEADER = "Du musst Gruppen-/Raidleiter sein",
    ERROR_NO_DATA = "Keine Eventdaten importiert",
    ERROR_GUILD_NOT_FOUND = "Gildeninformation nicht verfügbar",
    ERROR_INVALID_MEMBER = "Ungültiges Mitglied: %s",
    ERROR_NETWORK = "Netzwerkfehler: %s",
    ERROR_PARSE_JSON = "Kann JSON nicht analysieren: %s",
    ERROR_MISSING_FIELD = "Erforderliches Feld fehlt: %s",
    
    -- Spalten-Header
    COLUMN_CHARACTER = "Charakter",
    COLUMN_VERSION = "Version",
    COLUMN_ZONE = "Zone",
    COLUMN_STATUS = "Status",
    COLUMN_SELECT = "Auswahl",
    COLUMN_CLASS = "Klasse",
    COLUMN_SPEC = "Spezialisierung",
    
    -- Status-Texte
    STATUS_ACTIVE = "Angemeldet",
    STATUS_BANK = "Bank",
    STATUS_LATE = "Später",
    STATUS_INVITED = "Eingeladen",
    STATUS_IN_GROUP = "In Gruppe",
    STATUS_OFFLINE = "Offline",
    STATUS_ONLINE = "Online",
    STATUS_AWAY = "Abwesend",
    STATUS_DND = "Nicht stören",
    
    -- Konfiguration
    CONFIG_MINIMAP_BUTTON = "Minimap-Button anzeigen",
    CONFIG_WINDOW_WIDTH = "Fensterbreite",
    CONFIG_WINDOW_HEIGHT = "Fensterhöhe",
    CONFIG_BORDER_WIDTH = "Rahmenbreite",
    CONFIG_BACKGROUND_COLOR = "Hintergrundfarbe",
    CONFIG_FONT = "Schriftart",
    CONFIG_FONT_SIZE = "Schriftgröße",
    CONFIG_PROFILE = "Charakterspezifische Einstellungen",
    CONFIG_SAVE_WINDOW_STATE = "Fenstergröße speichern",
    CONFIG_AUTO_MINIMIZE = "Automatisch minimieren nach Einladung",
    CONFIG_CONFIRM_BEFORE_INVITE = "Bestätigung vor Einladung erforderlich",
    CONFIG_SHOW_TOOLTIPS = "Tooltips anzeigen",
    
    CONFIG_DESC_MINIMAP_BUTTON = "Zeige einen Button auf der Minimap für schnellen Zugriff",
    CONFIG_DESC_WINDOW_WIDTH = "Breite des Fensters in Pixel",
    CONFIG_DESC_WINDOW_HEIGHT = "Höhe des Fensters in Pixel",
    CONFIG_DESC_BORDER_WIDTH = "Dicke des Fensterrahmens in Pixel",
    CONFIG_DESC_BACKGROUND_COLOR = "Farbe des Fensterhintergrunds (HTML-Format)",
    CONFIG_DESC_FONT = "Wähle die Schriftart für UI-Text",
    CONFIG_DESC_FONT_SIZE = "Größe der Schriftart in Punkten",
    CONFIG_DESC_PROFILE = "Speichere Einstellungen pro Charakter statt global",
    
    CONFIG_GROUP_GENERAL = "Allgemein",
    CONFIG_GROUP_WINDOW = "Fenster",
    CONFIG_GROUP_APPEARANCE = "Aussehen",
    CONFIG_GROUP_PROFILE = "Profile",
    CONFIG_WINDOW_LOCKED = "Fenster sperren",
    CONFIG_DESC_WINDOW_LOCKED = "Verhindert, dass das Fenster mit der Maus verschoben wird",
    CONFIG_DEBUG_MODE = "Debug-Modus",
    CONFIG_DESC_DEBUG_MODE = "Detaillierte Logging-Ausgabe aktivieren",
    CONFIG_WINDOW_OPACITY = "Fenstertransparenz",
    CONFIG_DESC_WINDOW_OPACITY = "Deckkraft des Hauptfensters",
    CONFIG_UNAVAILABLE = "Konfigurationsmodule nicht verfügbar",
    
    -- Slash-Befehle
    SLASH_HELP = "Verfügbare Befehle: /sdit, /sdit config",
    SLASH_TOGGLE = "Fenster umschalten",
    SLASH_HELP_CMD = "Diese Hilfe anzeigen",
    SLASH_DEBUG = "Debug-Modus umschalten",
    SLASH_UNKNOWN = "Unbekannter Befehl: %s",
    SLASH_WINDOW_UNAVAILABLE = "Hauptfenster nicht verfügbar",
    SLASH_CONFIG_UNAVAILABLE = "Konfigurations-UI nicht verfügbar",
    SLASH_DEBUG_STATE = "Debug-Modus: %s",
    STATE_ENABLED = "aktiviert",
    STATE_DISABLED = "deaktiviert",
    SLASH_SHOW = "Fenster öffnen",
    SLASH_HIDE = "Fenster schließen",
    SLASH_CONFIG = "Konfiguration öffnen",
    SLASH_STATUS = "Status anzeigen",
    SLASH_VERSION = "Version anzeigen",
    SLASH_RESET = "Einstellungen zurücksetzen",
    
    -- Info-Texte
    INFO_NO_MEMBERS = "Noch keine Mitglieder importiert",
    INFO_NO_GUILD_MEMBERS = "Keine Online-Gildenmitglieder verfügbar",
    INFO_IMPORT_HINT = "Klicke auf 'Import', um Event-Daten zu importieren",
    INFO_SELECT_MEMBERS = "Wähle Mitglieder aus, die eingeladen werden sollen",
    INFO_GROUP_FULL = "Die Gruppe hat das Größenlimit erreicht",
    
    -- Validierungs-Fehlermeldungen
    VALIDATION_MISSING_EVENT = "Eventinformation fehlt",
    VALIDATION_MISSING_MEMBERS = "Mitgliederliste fehlt",
    VALIDATION_INVALID_ROLE = "Ungültige Rolle (muss Tank, Heal oder DD sein)",
    VALIDATION_INVALID_STATUS = "Ungültiger Status (muss active, bank oder late sein)",
    VALIDATION_INVALID_DISCORD_ID = "Ungültiges Discord-ID-Format",
    VALIDATION_MISSING_DISCORD = "Discord-Informationen fehlen",
    VALIDATION_MISSING_ROLE = "Rolle fehlt",
    VALIDATION_MISSING_STATUS = "Status fehlt",
    
    -- Pluralisierung (Singular/Plural)
    MEMBER_SINGULAR = "Mitglied",
    MEMBER_PLURAL = "Mitglieder",
    CHARACTER_SINGULAR = "Charakter",
    CHARACTER_PLURAL = "Charaktere",
    CATEGORY_SINGULAR = "Kategorie",
    CATEGORY_PLURAL = "Kategorien",
    INVITATION_SINGULAR = "Einladung",
    INVITATION_PLURAL = "Einladungen",
    
    -- UI-Zustände
    STATE_MINIMIZED = "Minimiert",
    STATE_MAXIMIZED = "Maximiert",
    STATE_LOADING = "Laden...",
    STATE_SAVING = "Speichern...",
    STATE_ERROR = "Fehler",
    STATE_SUCCESS = "Erfolg",
    
    -- Dropdown-Optionen
    DROPDOWN_EMPTY = "-- Wähle einen Charakter --",
    DROPDOWN_NONE = "Keine verfügbar",
    DROPDOWN_SELECT = "Auswählen...",
    DROPDOWN_LOADING = "Wird geladen...",
    
    -- Feedback-Meldungen (Toast-Benachrichtigungen)
    FEEDBACK_IMPORT_OK = "✓ Import erfolgreich",
    FEEDBACK_IMPORT_FAIL = "✗ Import fehlgeschlagen",
    FEEDBACK_INVITE_OK = "✓ Einladungen gesendet",
    FEEDBACK_INVITE_FAIL = "✗ Einladung fehlgeschlagen",
    FEEDBACK_CONFIG_SAVED = "✓ Einstellungen gespeichert",
    FEEDBACK_CONFIG_RESET = "✓ Einstellungen zurückgesetzt",
    
    -- Textfeld-Platzhalter
    INPUT_PLACEHOLDER_JSON = "JSON hier einfügen (Strg+V)...",
    INPUT_PLACEHOLDER_SEARCH = "Suchen...",
    
    -- Event-bezogene Texte
    EVENT_NAME = "Event-Name",
    EVENT_INSTANCE = "Instanz/Raid",
    EVENT_DATE = "Datum",
    EVENT_TIME = "Uhrzeit",
    EVENT_MEMBERS_TOTAL = "Gesamtzahl Mitglieder",
    
    -- Guild-bezogene Texte
    GUILD_MEMBER_COUNT = "Gildenmitglieder",
    GUILD_ONLINE_COUNT = "Online",
    GUILD_CLASS = "Klasse",
    GUILD_LEVEL = "Level",
    GUILD_ZONE = "Zone",
    
    -- Performance-Meldungen
    PERF_SLOW_RENDER = "⚠ Rendering verlangsamt (%.0fms)",
    PERF_SLOW_JSON = "⚠ JSON-Verarbeitung verlangsamt (%.0fms)",
    PERF_SLOW_INVITE = "⚠ Einladungsverarbeitung verlangsamt (%.0fms)",
    
    -- Debug-Meldungen (nur bei DEBUG=true)
    DEBUG_LOADED = "DEBUG: Addon geladen",
    DEBUG_UNLOADED = "DEBUG: Addon entladen",
    DEBUG_EVENT = "DEBUG: Event: %s",
    DEBUG_MEMBER_ADDED = "DEBUG: Mitglied hinzugefügt: %s",
    DEBUG_IMPORT_START = "DEBUG: Import gestartet",
    DEBUG_IMPORT_END = "DEBUG: Import abgeschlossen (%dms)",
}

addon.L_deDE = L_deDE
return L_deDE
