# SlowedDownInviteTool

**A World of Warcraft Addon for efficient group and raid management.**

---

## 🌍 Languages / Sprachen

- [English](#english-version)
- [Deutsch](#german-version)

---

<a id="english-version"></a>

# 📖 English Version

## About

**SlowedDownInviteTool** is a World of Warcraft addon that streamlines the group and raid management process. It allows group leaders to import event data from the **WoWGroupPlanner** Discord bot (in JSON format) and automatically invite group members to your party or raid.

## ✨ Features

- **JSON Import**: Import event data and member lists directly from WoWGroupPlanner exports
- **Smart Categorization**: Automatically organize members by:
  - Status: `active`, `bank`, `late`
  - Role: Tank, Healer, DPS
- **Intelligent Character Mapping**: 
  - If a Discord user has no linked character, the addon suggests online guild members
  - Automatic updates when new members join
- **One-Click Invites**: Bulk invite selected members to your party or raid
- **Persistent Configuration**: Save window size, position, and style preferences
- **EllesmereUI Design**: Clean, professional interface matching the popular UI addon
- **Multi-Language Support**: English (enUS) and German (deDE)
- **Resource Efficient**: Optimized for low CPU and memory usage
- **Raid & Party Support**: Works with both party (5) and raid groups (10-25 players)

## 📦 Installation

### From CurseForge
1. Download the addon from [CurseForge](https://www.curseforge.com/wow/addons/sloweddowninvitetool)
2. Extract to your WoW `Interface/AddOns/` folder
3. Restart World of Warcraft or reload UI: `/reload`

### Manual Installation
1. Clone this repository
2. Copy the `SlowedDownInviteTool` folder to `World of Warcraft/_retail_/Interface/AddOns/`
3. Restart WoW or use `/reload`

## 🎮 Usage

### Opening the Addon
- **Slash Command**: `/sdit` - Opens the main window
- **Minimap Button**: Click the minimap button (if enabled in settings)

### Opening Configuration
- **Slash Command**: `/sdit config` 
- **Minimap Button**: Right-click the minimap button

### Importing Event Data

1. Click **"Import"** button in the addon window
2. Paste your WoWGroupPlanner export JSON
3. The addon will validate and load the data
4. Members appear categorized by status and role

### Inviting Members

1. **Enable checkboxes** next to members you want to invite
2. Click **"Invite"** button
3. Members will be invited to your party/raid
4. Already-invited members show a ✓ (non-clickable, green checkbox)

## ⚙️ Configuration

Access settings via `/sdit config` or right-click the minimap button.

### Available Options
- **Minimap Button**: Show/hide the minimap button
- **Window Width**: Customize window width (default: 400px)
- **Window Height**: Customize window height (default: 600px)
- **Border Width**: Adjust window border thickness
- **Background Color**: Change window background color
- **Font**: Select font style

All settings are saved per character.

## 📋 JSON Import Format

The addon accepts JSON exports from WoWGroupPlanner in the following format:

```json
{
  "event": {
    "name": "Dungeon Run - Deadmines",
    "instance": "Deadmines"
  },
  "members": [
    {
      "char": "CharacterName",
      "discord": {
        "name": "Discord User#1234",
        "id": "123456789012345678"
      },
      "class": "Warrior",
      "spec": "Protection",
      "role": "Tank",
      "status": "active",
      "note": "Will bring flask"
    },
    {
      "char": null,
      "discord": {
        "name": "Another Discord#5678",
        "id": "987654321098765432"
      },
      "class": null,
      "spec": null,
      "role": "Heal",
      "status": "active",
      "note": null
    }
  ]
}
```

**Field Descriptions:**
- `char`: Character name (can be `null` if only Discord ID is available)
- `discord.name`: Discord username with discriminator
- `discord.id`: Discord user ID
- `class`: Character class (can be `null`)
- `spec`: Character specialization (can be `null`)
- `role`: Role - `Tank`, `Heal`, or `DPS`
- `status`: Member status - `active`, `bank`, or `late`
- `note`: Optional note left by member

## 🎨 UI Overview

```
┌─────────────────────────────────────────┐
│ InviteList              _ × │  Header
├─────────────────────────────────────────┤
│ + Angemeldet (Active)                    │
│   + Tank                                 │
│     Warrior Name  |  Zone  | ☑           │
│   + Heiler                               │
│     Priest Name   |  Zone  | ☑           │
│   + DD                                   │
│     Rogue Name    |  Zone  | ☑           │
│                                          │
│ + Bank                                   │
│   ...                                    │
│                                          │
│ + Später (Late)                          │
│   ...                                    │
├─────────────────────────────────────────┤
│ [Import]                      [Invite]   │
└─────────────────────────────────────────┘
```

## 🛠️ Commands

| Command | Description |
|---------|-------------|
| `/sdit` | Opens the main addon window |
| `/sdit config` | Opens the configuration menu |

## 📊 System Requirements

- **World of Warcraft**: 16001 (WoW Forever)
- **Supported Localizations**: English (enUS), German (deDE)
- **Memory Usage**: ~2 MB
- **CPU Impact**: Minimal (<1% when idle)

## 🐛 Troubleshooting

### Addon doesn't appear in addon list
- Ensure folder is named exactly `SlowedDownInviteTool`
- Check that `SlowedDownInviteTool.toc` exists
- Restart WoW or run `/reload`

### JSON import fails
- Verify JSON format is correct (use a JSON validator)
- Check that Discord IDs are valid numbers
- Ensure role values are: `Tank`, `Heal`, or `DPS`
- Ensure status values are: `active`, `bank`, or `late`

### Members not appearing in guild dropdown
- Ensure guild members are online
- Check that members are in your guild
- Verify addon has permissions to access guild roster

### Invites not working
- Confirm you're group/raid leader
- Check that target characters exist in your realm
- Verify character names are spelled correctly
- Ensure your party/raid isn't full

## 📝 License

This addon is provided as-is. See LICENSE file for details.

## 🤝 Support & Contributing

- **Report Issues**: Use GitHub Issues
- **Feature Requests**: Create a GitHub Discussion
- **Contributing**: Pull requests welcome!

## 📚 Credits

- Design inspired by [EllesmereUI](https://github.com/ellesmereUI/ElesmereUI)
- Built with Lua and WoW API
- Uses [LibStub](https://www.wowinterface.com/downloads/info24119-LibStub.html), [Ace3](https://www.wowace.com/projects/ace3)

---

<a id="german-version"></a>

# 🇩🇪 Deutsche Version

## Über das Addon

**SlowedDownInviteTool** ist ein World of Warcraft Addon, das die Verwaltung von Gruppen- und Raid-Einteilungen vereinfacht. Es ermöglicht Gruppenleitern, Eventdaten aus dem **WoWGroupPlanner** Discord-Bot (im JSON-Format) zu importieren und Gruppenmitglieder automatisiert zu Party oder Raid einzuladen.

## ✨ Funktionen

- **JSON-Import**: Importiere Eventdaten und Mitgliederlisten direkt aus WoWGroupPlanner-Exporten
- **Intelligente Kategorisierung**: Organisiere Mitglieder automatisch nach:
  - Status: `angemeldet`, `bank`, `später`
  - Rolle: Tank, Heiler, DD
- **Intelligente Charakter-Zuordnung**: 
  - Werden Discord-Nutzer ohne verknüpften Charakter erkannt, schlägt das Addon online verfügbare Gildenmitglieder vor
  - Automatische Aktualisierung bei neuen Mitgliedern
- **Ein-Klick-Einladungen**: Laden Sie mehrere Mitglieder auf einmal ein
- **Persistente Konfiguration**: Speichere Fenstergröße, Position und Einstellungen
- **EllesmereUI-Design**: Modernes, professionelles Interface
- **Multi-Sprachen-Support**: Englisch (enUS) und Deutsch (deDE)
- **Ressourcenschonend**: Optimiert für minimalen CPU- und Speicherverbrauch
- **Raid & Party Support**: Funktioniert mit Gruppen (5) und Raids (10-25 Spieler)

## 📦 Installation

### Über CurseForge
1. Lade das Addon von [CurseForge](https://www.curseforge.com/wow/addons/sloweddowninvitetool) herunter
2. Entpacke es in deinen WoW-Ordner: `Interface/AddOns/`
3. Starte WoW neu oder lade die UI: `/reload`

### Manuelle Installation
1. Klone dieses Repository
2. Kopiere den `SlowedDownInviteTool`-Ordner nach `World of Warcraft/_retail_/Interface/AddOns/`
3. Starte WoW neu oder nutze `/reload`

## 🎮 Bedienung

### Addon öffnen
- **Slash-Befehl**: `/sdit` - Öffnet das Hauptfenster
- **Minimap-Button**: Klick auf den Minimap-Button (falls aktiviert)

### Konfiguration öffnen
- **Slash-Befehl**: `/sdit config`
- **Minimap-Button**: Rechtsklick auf den Minimap-Button

### Event-Daten importieren

1. Klicke auf den **"Import"**-Button im Addon-Fenster
2. Füge dein WoWGroupPlanner-Export-JSON ein
3. Das Addon validiert und lädt die Daten
4. Mitglieder erscheinen kategorisiert nach Status und Rolle

### Mitglieder einladen

1. **Aktiviere die Checkboxen** neben den Mitgliedern, die du einladen möchtest
2. Klicke auf **"Invite"**-Button
3. Die Mitglieder werden zur Party/zum Raid eingeladen
4. Bereits eingeladene Mitglieder zeigen einen ✓ (nicht klickbar, grüner Haken)

## ⚙️ Konfiguration

Öffne die Einstellungen mit `/sdit config` oder Rechtsklick auf den Minimap-Button.

### Verfügbare Optionen
- **Minimap-Button**: Ein-/Ausblenden des Minimap-Buttons
- **Fensterbreite**: Passe die Fensterbreite an (Standard: 400px)
- **Fensterhöhe**: Passe die Fensterhöhe an (Standard: 600px)
- **Rahmenbreite**: Passe die Dicke des Fensterrahmens an
- **Hintergrundfarbe**: Ändere die Hintergrundfarbe des Fensters
- **Schriftart**: Wähle die Schriftart

Alle Einstellungen werden pro Charakter gespeichert.

## 📋 JSON-Import-Format

Das Addon akzeptiert JSON-Exporte aus WoWGroupPlanner im folgenden Format:

```json
{
  "event": {
    "name": "Dungeonrun Todesmine",
    "instance": "Die Todesmine"
  },
  "members": [
    {
      "char": "Baturios Flitzeflink",
      "discord": {
        "name": "Baturios | Micha",
        "id": "231797826022146048"
      },
      "class": "Shaman",
      "spec": "Restoration",
      "role": "Heal",
      "status": "active",
      "note": null
    },
    {
      "char": null,
      "discord": {
        "name": "Anderer Spieler#1234",
        "id": "987654321098765432"
      },
      "class": null,
      "spec": null,
      "role": "Tank",
      "status": "active",
      "note": "Bringe Flask mit"
    }
  ]
}
```

**Feldbeschreibungen:**
- `char`: Charaktername (kann `null` sein, falls nur Discord-ID verfügbar)
- `discord.name`: Discord-Benutzername mit Discriminator
- `discord.id`: Discord-Benutzer-ID
- `class`: Charakterklasse (kann `null` sein)
- `spec`: Spezialisierung (kann `null` sein)
- `role`: Rolle - `Tank`, `Heal` oder `DD`
- `status`: Mitglied-Status - `active`, `bank` oder `late`
- `note`: Optionale Notiz des Mitglieds

## 🎨 UI-Übersicht

```
┌─────────────────────────────────────────┐
│ InviteList              _ × │  Header
├─────────────────────────────────────────┤
│ + Angemeldet                             │
│   + Tank                                 │
│     Warrior Name  |  Zone  | ☑           │
│   + Heiler                               │
│     Priest Name   |  Zone  | ☑           │
│   + DD                                   │
│     Rogue Name    |  Zone  | ☑           │
│                                          │
│ + Bank                                   │
│   ...                                    │
│                                          │
│ + Später                                 │
│   ...                                    │
├─────────────────────────────────────────┤
│ [Import]                      [Invite]   │
└─────────────────────────────────────────┘
```

## 🛠️ Befehle

| Befehl | Beschreibung |
|--------|-------------|
| `/sdit` | Öffnet das Hauptfenster |
| `/sdit config` | Öffnet die Konfiguration |

## 📊 Systemanforderungen

- **World of Warcraft**: 16001 (WoW Forever)
- **Unterstützte Lokalisierungen**: Englisch (enUS), Deutsch (deDE)
- **Speichernutzung**: ~2 MB
- **CPU-Belastung**: Minimal (<1% im Idle)

## 🐛 Fehlerbehebung

### Addon erscheint nicht in der Addon-Liste
- Stelle sicher, dass der Ordner exakt `SlowedDownInviteTool` heißt
- Überprüfe, dass die Datei `SlowedDownInviteTool.toc` existiert
- Starte WoW neu oder nutze `/reload`

### JSON-Import schlägt fehl
- Verifiziere das JSON-Format (nutze einen JSON-Validator)
- Überprüfe, dass Discord-IDs gültige Nummern sind
- Stelle sicher, dass Rollen-Werte sind: `Tank`, `Heal` oder `DD`
- Stelle sicher, dass Status-Werte sind: `active`, `bank` oder `late`

### Mitglieder erscheinen nicht im Gildenmitglieder-Dropdown
- Überprüfe, dass Gildenmitglieder online sind
- Vergewissere dich, dass Mitglieder in deiner Gilde sind
- Prüfe die Addon-Berechtigung für Gildenlisten-Zugriff

### Einladungen funktionieren nicht
- Bestätige, dass du Gruppen-/Raidleiter bist
- Überprüfe, dass die Charakternamen auf deinem Realm existieren
- Verifiziere die Schreibweise der Charakternamen
- Stelle sicher, dass die Gruppe/Raid nicht voll ist

## 📝 Lizenz

Dieses Addon wird wie vorliegend zur Verfügung gestellt. Weitere Informationen findest du in der LICENSE-Datei.

## 🤝 Support & Mitwirkung

- **Bugs melden**: Nutze GitHub Issues
- **Feature-Anfragen**: Erstelle eine GitHub Discussion
- **Mitwirken**: Pull Requests sind willkommen!

## 📚 Credits

- Design inspiriert von [EllesmereUI](https://github.com/ellesmereUI/ElesmereUI)
- Entwickelt mit Lua und WoW API
- Nutzt [LibStub](https://www.wowinterface.com/downloads/info24119-LibStub.html), [Ace3](https://www.wowace.com/projects/ace3)

---

## 📞 Support

**English**: Visit the [Issue Tracker](https://github.com) or join our Discord community.
**Deutsch**: Nutze den [Issue Tracker](https://github.com) oder tritt unserer Discord-Community bei.

---

**Version**: 1.0.0 | **Last Updated**: 2024
