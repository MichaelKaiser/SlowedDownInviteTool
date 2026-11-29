# CHANGELOG

Alle bemerkenswerten Änderungen an diesem Projekt werden in dieser Datei dokumentiert.

Das Format basiert auf [Keep a Changelog](https://keepachangelog.com/en/1.0.0/) und dieses Projekt folgt [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2024-11-29

### Added - Phase 1: Projekt-Grundlage

#### Core Addon Framework
- Main entry point (main.lua) mit vollständiger Addon-Initialisierung
- Addon-Lifecycle Management (ADDON_LOADED, PLAYER_LOGIN)
- Addon-State Tracking (isLoaded, isPlayerLoggedIn, isInitialized)
- Slash-Commands (/sdit, /sdit config, /sdit debug, /sdit help)

#### Configuration System (config.lua)
- ConfigManager für SavedVariables Verwaltung
- DataManager für Event-Daten Speicherung und Abruf
- WindowStateManager für UI-Zustand Tracking
- Default-Konfiguration mit automatischer Initialisierung
- Character-spezifische Einstellungen

#### Event Management System (events.lua)
- Custom Addon-Event System mit RegisterEvent/FireEvent
- WoW-API Integration (GROUP_ROSTER_UPDATE, GUILD_ROSTER_UPDATE, etc.)
- Throttle und Debounce Utilities für Performance-Optimierung
- Sichere Event-Ausführung mit Error-Handling

#### Data Models (data.lua)
- Member-Datenstruktur mit allen relevanten Feldern
- Event-Datenstruktur mit Event-Metadaten
- Validierungssystem für Member und Event Objekte
- Validatoren für Role, Status, Discord-ID
- DataHelpers für Member/Event Factory-Funktionen
- Intelligente Namensauflösung (char/selectedCharacter/discord.name)

#### Localization System
- Multi-Locale Support (deDE, enUS)
- Automatische Locale-Erkennung basierend auf WoW-Einstellung
- 48 Translations für UI, Buttons, Meldungen, Fehlermeldungen
- Fallback auf Englisch bei unbekannter Locale
- Globale Zugriffspunkte (_G und addon.L)

#### Logging System (logger.lua)
- Advanced Logger-Klasse mit Log-Level Filtering
- Color-coded Output im Chat (Cyan/Blue/Gold/Red)
- Log-History mit konfigurierbarer Größe
- Debug-Modus für detaillierte Ausgaben
- Timestamp und Modul-Name in jedem Log-Entry

#### UI Foundation (toc)
- SlowedDownInviteTool.toc Addon-Manifest
- Interface Version: 16001 (WoW Forever)
- SavedVariables Definition
- Lib-Abhängigkeiten definiert
- Datei-Load-Reihenfolge optimiert

#### Git & Documentation
- Lokales Git-Repository initialisiert
- .gitignore konfiguriert
- README.md mit enUS/deDE Dokumentation
- Umsetzungsplan (UMSETZUNGSPLAN.md)
- Phase-1 Dokumentation (PHASE_1.md)
- CHANGELOG.md für Versionsverwaltung

### Technical Details

**Addon Namespace:** SlowedDownInviteTool
**SavedVariables:**
- SDIT_Config - Addon-Einstellungen
- SDIT_Data - Event und Member Daten
- SDIT_WindowState - UI State (Categories, Roles)

**Code Quality:**
- Defensive Programmierung mit Nil-Checks
- Sichere Error-Handling in allen kritischen Pfaden
- Modular Struktur für einfache Erweiterbarkeit
- Ausführliche Inline-Kommentare

**Testing Status:**
- ✅ Addon lädt fehlerfrei
- ✅ Slash-Commands funktionieren
- ✅ Lokalisierung funktioniert
- ✅ Konfiguration speichert/lädt
- ⏳ Automatisierte Tests geplant für Phase 14

---

## Versionshistorie

### Zukünftige Versionen

- **0.2.0** - Phase 2: Kern-Datenmodell (JSON-Parser, Import-Validierung)
- **0.3.0** - Phase 3-4: UI-Rahmen und Tabellen-System
- **0.5.0** - Phase 5-6: Character-Auswahl und Invite-System
- **0.7.0** - Phase 7-9: Import-Dialog, Commands, Konfiguration
- **0.9.0** - Phase 10-14: Lokalisierung, Design, Testing
- **1.0.0** - Phase 15-18: Release & Deployment

---

**Versionsformat**: MAJOR.MINOR.PATCH (Semantic Versioning)
