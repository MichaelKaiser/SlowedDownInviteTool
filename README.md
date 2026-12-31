# Slowed Down Tools - WoW Forever Addon

[🇩🇪 Deutsche Version](#deutsche-version) | [🇬🇧 English Version](#english-version)

> Früher / formerly **SlowedDownInviteTool**. Der Addon-Ordner heißt weiterhin `SlowedDownInviteTool`, damit gespeicherte Daten erhalten bleiben. / The addon folder keeps the name `SlowedDownInviteTool` so that saved data still loads.

---

## 🇩🇪 Deutsche Version

### Slowed Down Tools - Addon für automatisierte Gruppen-/Raid-Einladungen

**Slowed Down Tools** ist ein innovatives World of Warcraft Forever Addon, das Gruppenleitern die Verwaltung von Gruppe und Raid-Einladungen erheblich vereinfacht. Das Addon ermöglicht den Import von Event-Daten aus dem **WoWGroupPlaner-Discord-Bot** und bietet eine intuitive tabellarische Verwaltungsoberfläche zur Einladung von Spielern.

#### ✨ Hauptfunktionen

- **JSON-Import**: Import von Event- und Mitglieder-Daten direkt aus Discord-Exporten
- **Gilden-Broker**: Gildenname und Online-/Gesamtzahl in LibDataBroker-Leisten; Tooltip mit sortierbarer Online-Liste, Flüstern und Einladen
- **Intelligente Kategorisierung**: Automatische Sortierung in Status-Kategorien (Angemeldet, Bank, Später) und Rollen (Tank, Heiler, DD)
- **Blizzard-native Konfiguration**: Vollständige Integration in das Standard WoW Addon-Konfigurationsmenü
- **EllesmereUI-Design**: Angepasste UI-Elemente für professionelle Optik
- **Multi-Lokalisierung**: Unterstützung für Deutsch und Englisch (erkannt nach Spieler-Locale)
- **Performance-optimiert**: Ressourcenschonend (<1% CPU, <2 MB RAM)
- **Automatisierte CI/CD**: GitHub Actions mit automatisiertem Deployment zu Curseforge

#### 🚀 Schnellstart

**Fenster öffnen:**
- Kommando: `/sdtools` (vorerst auch noch `/sdit`, `/sdi`, `/sloweddowninvitetool`)
- Minimap-Button: Linksklick auf das Addon-Icon
- Konfiguration: Rechtsklick auf Minimap-Button oder `/sdtools config`

Das Fenster **„Slowed Down Tools“** steht allen Spielern offen und zeigt links
die Reiter, ganz oben die InviteList. Verwaltungsreiter erscheinen nur mit dem
passenden Recht. Es öffnet den zuletzt benutzten Reiter.

**Gilden-Broker:** In einer LibDataBroker-kompatiblen Leiste den Eintrag
`SlowedDownInviteTool_Guild` aktivieren. Der Tooltip zeigt Nachricht des Tages,
Online-Mitglieder und vorhandene Discord-Zuordnungen, bei zugeordneten Twinks
in der Spalte „Main“ den Namen ihres Mains. Ein Uhrensymbol links
kennzeichnet AFK-Mitglieder; die Zeile unter dem Mauszeiger wird gelb hervorgehoben.
Spaltenköpfe sortieren;
Linksklick flüstert, Rechtsklick lädt ein. `+` öffnet die InviteList, das
Zahnrad das Fenster „Slowed Down Tools“. Schrift und Hintergrund sind unter
„Broker-Tooltip“ konfigurierbar. Bei FuBar oder anderen Leisten ohne native
LibDataBroker-Unterstützung ist eine passende LDB-Brücke erforderlich.

**Tags und Rechte:** Was ein Charakter darf, bestimmen seine Tags, nicht mehr
der Gildenrang. Der Gildenmeister hat immer alle Rechte und pflegt im Reiter
„Tag-Management“ Name, Beschreibung, Rechte und die Gildenränge, die ein Tag
automatisch erhalten (folgt jeder Beförderung und Degradierung). Verfügbare
Rechte: „Gildentreffen einladen“, „Zuordnungen verwalten“, „Tags zuweisen“,
„Berufe empfangen“, „Main/Twinks verwalten“, „Artikel schreiben“, „Artikel
löschen“ und „Versionen sehen“ (Reiter
„Versionen“). Nur der Gildenmeister importiert Zuordnungen. Im Reiter
„Char-Tags“ vergibt man Tags an Charaktere. Zum Start gibt es den Tag
„Offizier“ für den Offiziersrang mit „Zuordnungen verwalten“, „Berufe
empfangen“ und „Versionen sehen“, bis der Gildenmeister ihn ändert. Tags werden
über den Gildenkanal zwischen allen Addon-Nutzern synchronisiert. Die Prüfung
erfolgt im Addon und schützt nicht gegen manipulierte Clients.

**Manage Main/Twinks:** Mit dem Recht „Main/Twinks verwalten“ (anfangs nur der
Gildenmeister) zeigt der Reiter „Manage Main/Twinks“ alle Gildenmitglieder:
Mains (Tag „Main“) mit ihren Twinks darunter (+/- klappt auf und zu), Twinks
ohne Main mit einem Dropdown der Mains, danach alle ohne einen der beiden Tags.
„Lösen“ entfernt eine Zuordnung, „Zum Main machen“ tauscht die Tags, ordnet die
Twinks dem neuen Main zu und ändert auf Wunsch die Gildenränge beider
Charaktere (mit den eigenen Gildenrechten, nicht im Kampf). Die Tags „Main“ und
„Twink“ lassen sich nicht umbenennen oder löschen.

**Gildenartikel:** Der Reiter „Artikel“ listet alle Artikel, die neuesten oben;
ungelesene sind mit `*` markiert. Mit dem Recht „Artikel schreiben“ lassen sich
Artikel in Markdown (Überschriften, Listen, Zitate, Tabellen, fett, kursiv)
verfassen, als lokalen Entwurf speichern oder veröffentlichen; mit „Artikel
löschen“ entfernt man sie. Optional: Verfallsdatum (danach überall gelöscht),
Lese-Tags und Teaser. Teaser-Artikel erscheinen nach dem Login in der „Slowed
Down Daily“ (`/sdtools daily`), bis sie gelesen sind. Lese-Tags blenden Artikel
nur aus: Jeder Client erhält und speichert alle Artikel. Grenzen: 80 Zeichen
Überschrift, 4000 Zeichen Text, 50 Artikel.

**Artikel-Alerts:** Mit „Alert auslösen“ erhält ein Artikel ein Symbol, einen
kurzen Alert-Text (bis 100 Zeichen) und optional Datum und Uhrzeit. Ohne
Zeitpunkt erscheint der Alert, sobald der Artikel ankommt (nicht beim Autor),
sonst zum Zeitpunkt (auch beim Autor als Erinnerung); wer dann ausgeloggt ist,
bekommt ihn beim nächsten Login. Jeder Account erhält ihn einmal, nur wenn er
den Artikel sehen darf. Ändern sich Symbol, Text oder Zeitpunkt, wird er neu
ausgelöst. Mit dem Artikel (gelöscht oder verfallen) verschwindet auch der
wartende Alert.

**Alerting:** Hinweise erscheinen als kleines Popup oben in der Mitte mit
Symbol (Achtung, Stopp, Frage, Info), Text und „OK“. Es wird immer nur einer
angezeigt; der Kreis oben rechts nennt die Zahl der weiteren. Erst „OK“
entfernt einen Alert, unbestätigte bleiben je Charakter auch nach Logout oder
Reload erhalten. Im Kampf wartet das Popup bis zum Kampfende, es lässt sich
verschieben. Das Modul steht allen offen; `/sdtools alert` zeigt
Beispiel-Alerts.

**Berufe:** Beim Einloggen meldet jeder Charakter seine Berufe und Skillhöhen
über den Addon-Kanal. Wer das Recht „Berufe empfangen“ hat, speichert sie und
sieht sie im Reiter „Berufe“; beim eigenen Login werden sie von allen
Online-Mitgliedern erneut angefordert.

**Daten importieren:**
1. Exportiere Event-Daten aus WoWGroupPlaner Discord-Bot als JSON
2. Klick auf "Import"-Button in Slowed Down Tools
3. Paste JSON-String in das Eingabefenster
4. Bestätige mit "OK"

**Spieler einladen:**
1. Markiere Spieler über die Checkboxen (Standard: alle ausgewählt)
2. Klick auf "Invite"-Button
3. Spieler erhalten Einladungen

#### 📖 Dokumentation

- **[Dokumentationsübersicht](doc/README.md)** - Alle Handbücher und Pläne
- **[INSTALLATION.md](doc/guides/INSTALLATION.md)** - Detaillierte Installationsanleitung
- **[USER_GUIDE.md](doc/guides/USER_GUIDE.md)** - Vollständiges Benutzerhandbuch
- **[FAQ.md](doc/guides/FAQ.md)** - Häufig gestellte Fragen
- **[Refactoring-Plan](doc/plans/refactoring/README.md)** | **[Loot-Plan](doc/plans/loot/README.md)** - Geplante Weiterentwicklung
- **[CHANGELOG.md](CHANGELOG.md)** - Versionshistorie

---

## 🇬🇧 English Version

### Slowed Down Tools - Addon for Automated Group/Raid Invitations

**Slowed Down Tools** is an innovative World of Warcraft Forever addon that simplifies group and raid management for raid leaders. The addon enables importing event data from the **WoWGroupPlaner Discord Bot** and provides an intuitive tabular interface for inviting players.

#### ✨ Features

- **JSON Import**: Import event and member data directly from Discord exports
- **Guild broker**: Guild name and online/total counts in LibDataBroker displays, with a sortable online roster, whisper and invite actions
- **Smart Categorization**: Automatic sorting into status categories (Active, Bank, Late) and roles (Tank, Healer, DPS)
- **Native Blizzard Configuration**: Full integration into standard WoW addon configuration menu
- **EllesmereUI Design**: Customized UI elements for professional appearance
- **Multi-Language Support**: Support for German and English (detected by player locale)
- **Performance Optimized**: Resource efficient (<1% CPU, <2 MB RAM)
- **Automated CI/CD**: GitHub Actions with automatic Curseforge deployment

#### 🚀 Quick Start

**Open window:**
- Command: `/sdtools` (`/sdit`, `/sdi` and `/sloweddowninvitetool` still work for a transition period)
- Minimap button: Left-click addon icon
- Configuration: Right-click minimap button or `/sdtools config`

The **“Slowed Down Tools”** window is open to every player and lists its tabs on
the left, the InviteList on top. Management tabs only appear with the matching
right. It opens the tab used last.

**Guild broker:** Enable `SlowedDownInviteTool_Guild` in a LibDataBroker display.
The tooltip shows the message of the day, online members, known Discord
assignments and, for assigned twinks, their main in the “Main” column. A clock icon on the left marks AFK members, and the row under the
mouse is highlighted in yellow. Click headers to sort,
left-click a row to whisper, or right-click
to invite. `+` opens the InviteList; the gear opens the “Slowed Down Tools” window.
Configure its font and background under “Broker tooltip”. FuBar and other
displays without native LibDataBroker support require a compatible LDB bridge.

**Tags and rights:** What a character may do is decided by its tags, no longer by
the guild rank. The guild master always has all rights and maintains name,
description, rights and automatically tagged guild ranks (following every
promotion and demotion) on the “Tag management” tab. Rights: “Guild meeting
invites”, “Manage assignments”, “Assign tags”, “Receive professions”, “Manage
mains/twinks”, “Write articles”, “Delete articles” and “See versions”
(“Versions” tab). Only the guild master imports
assignments. Tags are given to characters on the “Char tags” tab. Until the
guild master changes it, an “Officer” tag for the officer rank grants “Manage
assignments”, “Receive professions” and “See versions”. Tags are synchronized
between all addon users over the guild channel. The check happens inside the
addon and does not protect against modified clients.

**Manage Main/Twinks:** With the right “Manage mains/twinks” (only the guild
master at first) the “Manage Main/Twinks” tab lists all guild members: mains
(tag “Main”) with their twinks below (+/- folds them), twinks without a main
with a dropdown of the mains, then everybody without either tag. “Remove”
deletes an assignment; “Make main” swaps the tags, moves the twinks to the new
main and optionally changes both guild ranks (with your own guild permissions,
not in combat). The tags “Main” and “Twink” cannot be renamed or deleted.

**Guild articles:** The “Articles” tab lists all articles, newest first; unread
ones are marked with `*`. With “Write articles” you write them in Markdown
(headings, lists, quotes, tables, bold, italic), save local drafts or publish;
with “Delete articles” you remove them. Optional: expiry date (then deleted
everywhere), read tags and a teaser. Teased articles appear after login in the
“Slowed Down Daily” (`/sdtools daily`) until read. Read tags only hide articles:
every client receives and stores all of them. Limits: 80 characters headline,
4000 characters text, 50 articles.

**Article alerts:** With “Raise alert” an article gets a symbol, a short alert
text (up to 100 characters) and optionally a date and time. Without a time the
alert appears as soon as the article arrives (not for its author), otherwise at
that time (also for the author, as a reminder); who is logged out then gets it
at the next login. Every account gets it once, and only if it may see the
article. A changed symbol, text or time raises it again. A waiting alert
disappears with its article (deleted or expired).

**Alerting:** Notices appear as a small popup at the top centre with a symbol
(warning, stop, question, info), a text and “OK”. Only one is shown at a time;
the circle at the top right counts the others. Only “OK” removes an alert;
unconfirmed ones are kept per character across logout and reload. In combat the
popup waits until the fight ends, and it can be moved. The module is open to
everybody; `/sdtools alert` shows sample alerts.

**Professions:** At login every character reports its professions and skill
levels over the addon channel. Players with “Receive professions” store them,
see them on the “Professions” tab, and ask all online members again when they
log in.

**Import data:**
1. Export event data from WoWGroupPlaner Discord bot as JSON
2. Click "Import" button in Slowed Down Tools
3. Paste JSON string into input window
4. Confirm with "OK"

**Invite players:**
1. Mark players via checkboxes (default: all selected)
2. Click "Invite" button
3. Players receive invitations

#### 📖 Documentation

- **[Documentation index](doc/README.md)** - All guides and plans
- **[INSTALLATION.md](doc/guides/INSTALLATION.md)** - Detailed installation guide
- **[USER_GUIDE.md](doc/guides/USER_GUIDE.md)** - Complete user handbook
- **[FAQ.md](doc/guides/FAQ.md)** - Frequently asked questions
- **[Refactoring plan](doc/plans/refactoring/README.md)** | **[Loot plan](doc/plans/loot/README.md)** - Planned development
- **[CHANGELOG.md](CHANGELOG.md)** - Version history

---

## 🔄 Upgrade & Rückfall / Upgrade & Rollback

### 🇩🇪 Von SlowedDownInviteTool auf Slowed Down Tools

- **Update:** WoW beenden, `WTF\Account\<Account>` sichern, den Ordner `Interface\AddOns\SlowedDownInviteTool` durch den aus dem Paket ersetzen. Den Ordner nicht umbenennen: WoW lädt gespeicherte Daten nach dem Ordnernamen.
- **Einstellungen, Event- und Fensterdaten** werden unverändert weiterverwendet.
- **Charakterdatenbank:** Sie wird jetzt je Gilde geführt. Die bisherigen Zuordnungen übernimmt die Gilde des ersten Charakters mit Gilde, der sich nach dem Update anmeldet. Melde dich deshalb zuerst mit einem Charakter der Hauptgilde an. Die Altdaten bleiben zusätzlich unverändert gespeichert.
- **Zwei Installationen** sind nicht möglich, solange es nur einen Ordner mit passender `.toc` gibt. Keine umbenannte Kopie daneben legen.
- **Rückfall:** Die alte Version in denselben Ordner kopieren. Einstellungen bleiben erhalten; die Charakterdatenbank hat den Stand vom Update. Die Gildendaten bleiben gespeichert und gelten nach einem erneuten Update wieder. Änderungen aus der alten Version werden dabei nicht in die Gildendaten übernommen.
- **Gemischter Betrieb:** Ältere Versionen führen eine gemeinsame Datenbank für alle Gilden. Beim Abgleich können sie Zuordnungen anderer Gilden mitschicken.
- Nach einer **Gildenumbenennung** beginnt die Datenbank leer und wird von anderen Mitgliedern nachgeladen.

### 🇬🇧 From SlowedDownInviteTool to Slowed Down Tools

- **Update:** Close WoW, back up `WTF\Account\<Account>`, then replace the folder `Interface\AddOns\SlowedDownInviteTool` with the one from the package. Do not rename the folder: WoW loads saved data by folder name.
- **Settings, event and window data** are used as before.
- **Character database:** It is now kept per guild. The existing assignments go to the guild of the first guilded character that logs in after the update, so log in with a character of your main guild first. The former data also stays stored unchanged.
- **Two installations** cannot coexist as long as only one folder has a matching `.toc`. Do not keep a renamed copy next to it.
- **Rollback:** Copy the old version into the same folder. Settings are kept; the character database is as of the update. The guild data stays stored and is used again after the next update. Changes made with the old version are not merged into it.
- **Mixed versions:** Older versions keep one database for all guilds and may send assignments of other guilds while synchronizing.
- After a **guild rename** the database starts empty and is fetched from other members.

---

## 📦 Installation / Installation

### Opening the Addon
- **Slash Command**: `/sdtools` - Opens the main window
- **Minimap Button**: Click the minimap button (if enabled in settings)

### Opening Configuration
- **Slash Command**: `/sdtools config` 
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

Access settings via `/sdtools config` or right-click the minimap button.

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
| `/sdtools` | Opens the main addon window |
| `/sdtools config` | Opens the configuration menu |
| `/sdtools daily` | Opens the “Slowed Down Daily” |
| `/sdtools alert` | Shows sample alerts |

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

**Slowed Down Tools** ist ein World of Warcraft Addon, das die Verwaltung von Gruppen- und Raid-Einteilungen vereinfacht. Es ermöglicht Gruppenleitern, Eventdaten aus dem **WoWGroupPlanner** Discord-Bot (im JSON-Format) zu importieren und Gruppenmitglieder automatisiert zu Party oder Raid einzuladen.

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
- **Slash-Befehl**: `/sdtools` - Öffnet das Hauptfenster
- **Minimap-Button**: Klick auf den Minimap-Button (falls aktiviert)

### Konfiguration öffnen
- **Slash-Befehl**: `/sdtools config`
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

Öffne die Einstellungen mit `/sdtools config` oder Rechtsklick auf den Minimap-Button.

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
| `/sdtools` | Öffnet das Hauptfenster |
| `/sdtools config` | Öffnet die Konfiguration |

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

**Version**: 2.2.0 | **Last Updated**: 2026-12-31
