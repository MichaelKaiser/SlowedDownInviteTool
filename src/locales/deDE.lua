-- SlowedDownInviteTool - Deutsche Lokalisierung (deDE)

local addonName, addon = ...

local L_deDE = {
    -- Addon-Name & Titel
    ADDON_NAME = "SlowedDownInviteTool",
    WINDOW_TITLE = "InviteList",
    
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
    
    -- Einladungs-Meldungen
    INVITE_SUCCESS = "%d Mitglied(er) wurden eingeladen",
    INVITE_ERROR = "Konnte Mitglied nicht einladen: %s",
    INVITE_ALREADY_IN_GROUP = "Bereits in der Gruppe",
    INVITE_NO_CHARACTER = "Kein Charakter ausgewählt",
    INVITE_GROUP_FULL = "Gruppe ist voll",
    
    -- Tooltip-Texte
    MINIMAP_BUTTON_HINT = "Linksklick: Öffnen | Rechtsklick: Konfiguration",
    
    -- Fehlermeldungen
    ERROR_NOT_LEADER = "Du musst Gruppen-/Raidleiter sein",
    ERROR_NO_DATA = "Keine Eventdaten importiert",
    ERROR_GUILD_NOT_FOUND = "Gildeninformation nicht verfügbar",
    
    -- Spalten-Header
    COLUMN_CHARACTER = "Charakter",
    COLUMN_ZONE = "Zone",
    COLUMN_STATUS = "Status",
    COLUMN_SELECT = "Auswahl",
    
    -- Status-Texte
    STATUS_ACTIVE = "Angemeldet",
    STATUS_BANK = "Bank",
    STATUS_LATE = "Später",
    STATUS_INVITED = "Eingeladen",
    STATUS_IN_GROUP = "In Gruppe",
    
    -- Konfiguration
    CONFIG_MINIMAP_BUTTON = "Minimap-Button anzeigen",
    CONFIG_WINDOW_WIDTH = "Fensterbreite",
    CONFIG_WINDOW_HEIGHT = "Fensterhöhe",
    CONFIG_BORDER_WIDTH = "Rahmenbreite",
    CONFIG_BACKGROUND_COLOR = "Hintergrundfarbe",
    CONFIG_FONT = "Schriftart",
    CONFIG_FONT_SIZE = "Schriftgröße",
    CONFIG_PROFILE = "Charakterspezifische Einstellungen",
    
    -- Slash-Befehle
    SLASH_HELP = "Verfügbare Befehle: /sdit, /sdit config",
    
    -- Info-Texte
    INFO_NO_MEMBERS = "Noch keine Mitglieder importiert",
    INFO_NO_GUILD_MEMBERS = "Keine Online-Gildenmitglieder verfügbar",
    
    -- Validierungs-Fehlermeldungen
    VALIDATION_MISSING_EVENT = "Eventinformation fehlt",
    VALIDATION_MISSING_MEMBERS = "Mitgliederliste fehlt",
    VALIDATION_INVALID_ROLE = "Ungültige Rolle (muss Tank, Heal oder DD sein)",
    VALIDATION_INVALID_STATUS = "Ungültiger Status (muss active, bank oder late sein)",
    VALIDATION_INVALID_DISCORD_ID = "Ungültiges Discord-ID-Format",
}

addon.L_deDE = L_deDE
return L_deDE
