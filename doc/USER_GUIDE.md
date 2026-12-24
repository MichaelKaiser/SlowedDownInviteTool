# USER_GUIDE - SlowedDownInviteTool

[🇩🇪 Deutsch](#deutsch) | [🇬🇧 English](#english)

---

<a id="deutsch"></a>

## 🇩🇪 Benutzerhandbuch - Deutsch

### Inhaltsverzeichnis
1. [Überblick](#überblick)
2. [Installation](#installation)
3. [Erste Schritte](#erste-schritte)
4. [Fenster-Übersicht](#fenster-übersicht)
5. [Import-Funktion](#import-funktion)
6. [Einladungen versenden](#einladungen-versenden)
7. [Konfiguration](#konfiguration)
8. [Troubleshooting](#troubleshooting)

### Überblick

Das SlowedDownInviteTool ist ein Addon, das Gruppenleitern hilft, Spieler aus einer Discord-Liste automatisch zur Gruppe/zum Raid einzuladen.

**Hauptmerkmale:**
- 📥 Daten aus WoWGroupPlaner importieren
- 📋 Spieler übersichtlich kategorisieren
- 👥 Mehrere Spieler auf einmal einladen
- ⚙️ Vollständig konfigurierbar

### Installation

1. Addon in `World of Warcraft\Interface\AddOns\` installieren
2. WoW starten
3. Addon aktivieren (Addons-Menü)
4. `/reload` eingeben oder WoW neustarten

### Erste Schritte

**Addon öffnen:**
```
/sdit
```

**Oder Minimap-Button verwenden:**
- **Linksklick**: Fenster öffnen/schließen
- **Rechtsklick**: Konfiguration öffnen

### Fenster-Übersicht

```
╔═════════════════════════════════════╗
║ InviteList          [_]  [x]       ║ ← Header mit Buttons
╠═════════════════════════════════════╣
║ [+] Angemeldet                      ║ ← Kategorie (einklappbar)
║   [+] Tank                          ║ ← Rolle
║       Spieler1 Buttomland  [✓]     ║ ← Member
║   [+] Heiler                        ║
║       Spieler2 Oststrand   [✓]     ║
║   [+] DD                            ║
║       Spieler3 Westmeer    [ ]     ║
║ [+] Bank                            ║
║   ...                               ║
║ [+] Später                          ║
║   ...                               ║
╠═════════════════════════════════════╣
║ [Import]                   [Invite] ║ ← Buttons
╚═════════════════════════════════════╝
```

**Elemente:**
- **[_]**: Fenster minimieren
- **[x]**: Fenster schließen
- **[+]/[-]**: Kategorie/Rolle auf/zuklappen
- **[✓]/[ ]**: Checkbox für Auswahl
- **Import**: Daten importieren
- **Invite**: Einladungen versenden

### Import-Funktion

#### Schritt 1: JSON exportieren

Im WoWGroupPlaner Discord-Bot den Export-Button verwenden. Der Export ist ein JSON-String, der folgende Struktur hat:

```json
{
  "event": {
    "name": "Dungeonrun Todesmine",
    "instance": "Die Todesmine"
  },
  "members": [
    {
      "char": "Spielername",
      "discord": {"name": "Discord | Name", "id": "12345"},
      "class": "Warrior",
      "spec": "Protection",
      "role": "Tank",
      "status": "active",
      "note": "hat Verbannung"
    }
  ]
}
```

#### Schritt 2: Import starten

1. Öffne SlowedDownInviteTool: `/sdit`
2. Klick auf **[Import]** Button
3. Es öffnet sich ein Eingabe-Dialog
4. Paste den JSON-String (Strg+V)
5. Klick **[OK]** oder drücke Enter

#### Schritt 3: Daten überprüfen

Das Addon importiert die Daten und sortiert sie automatisch:

```
✓ Spieler automatisch kategorisiert
✓ Rollen richtig zugeordnet
✓ Status erkannt
✓ Discord-Namen sichtbar
```

**Probleme?**
- JSON-Format prüfen (https://jsonlint.com/)
- Siehe [FAQ](FAQ.md#problem-json-import-funktioniert-nicht)

### Einladungen versenden

#### Spieler auswählen

1. Markiere die Spieler, die du einladen möchtest
   - Checkbox anklicken: [✓] wird zu [ ]
   - Alle haben standardmäßig einen Haken

2. **Hinweise:**
   - Bereits eingeladene Spieler haben einen grünen Haken: **[✓]** (nicht klickbar)
   - Spieler ohne Charakter-Zuordnung: [ ] (Häkchen deaktiviert bis Charakter gewählt)
   - Haken entfernen: Checkbox klicken

#### Character auswählen (falls nötig)

Wenn ein Spieler keinen WoW-Charakter hat (`char: null`):

1. Eine **Dropdown-Liste** erscheint in der Zone-Spalte
2. Online-Gildenmitglieder werden angezeigt
3. Wähle den passenden Charakter aus
4. Checkbox wird aktiviert: [ ] → [✓]

#### Einladungen versenden

1. Stelle sicher, dass du die Gruppe leitest
2. Markiere die gewünschten Spieler
3. Klick **[Invite]** Button
4. Das Addon versendet die Einladungen automatisch
5. Bestätigung im Chat: "✅ Einladungen versendet"

Enthält die Einladeliste mehr als fünf Teilnehmer und besteht bereits eine Gruppe, fragt das Addon vor dem Einladen nach der Umwandlung in einen Schlachtzug. Bei „Nein“ werden die Einladungen weiterhin als Gruppe versendet. Bist du noch allein, lade zuerst jemanden ein; beim nächsten Klick auf **Invite** erscheint die Frage, sobald die Gruppe besteht.

**Tipps:**
- Pro Einladung ~100ms Wartezeit
- Bei 20 Spielern: ~2 Sekunden
- Keine Performance-Auswirkung

### Gildenversammlung und Versionsübersicht

- **Gildenversammlung**: Der Gildenmeister kann im Hauptfenster den gesamten Gilden-Roster laden. Online-Charaktere sind vorausgewählt; Offline-Charaktere bleiben sichtbar und können bei Bedarf manuell ausgewählt werden.
- **Zahnrad / Versionen**: Offiziere und Gildenmeister öffnen über das Zahnrad die Einstellungen. Der Reiter **Versionen** fragt per Gilden-Addon-Channel die installierten Addon-Versionen der aktuell erreichbaren Gildenmitglieder ab.

### Charakter-Zuordnungen (Discord → Charakter)

Das Addon führt eine versionierte Datenbank, die zwischen allen Spielern mit dem Addon über den Gilden-Addon-Channel abgeglichen wird. Sie ordnet jeder Discord-ID den Discord-Namen und Charaktere zu (Status `unconfirmed` oder `confirmed`).

- **Dropdown-Vorauswahl**: Hat sich ein Mitglied nur mit seiner Discord-ID angemeldet, wählt das Addon den passenden Online-Charakter im Dropdown automatisch vor (bestätigte Zuordnungen zuerst). Eine bewusst geleerte Auswahl bleibt leer.
- **Lernen beim Einladen**: Wird ein solches Mitglied mit einem gewählten Charakter eingeladen, wird die Kombination als `unconfirmed` an alle Online-Spieler verteilt (außer sie ist schon bekannt).
- **Listen-Button (drei Balken)**: Links neben „_“ öffnet ein verschiebbares Fenster mit allen Charakteren (in Klassenfarbe) und ihren Discord-Namen. Suchtext eingeben und die Lupe (oder Enter) drücken filtert die Liste; das „x“ im Suchfeld setzt die Suche zurück.
- **Einstellungen → Zuordnungsimport** (Offiziere): JSON einfügen und „Import“ drücken, z. B. `{"231797826022146048":{"discordName":"Baturios | Micha","characters":["Baturios Flitzeflink"]}}`. Importierte Zuordnungen sind `confirmed`.
- **Einstellungen → Manage Chars** (Offiziere): Tabelle aller Zuordnungen mit Checkbox (Haken = `confirmed`). „Übernehmen“ schreibt die Änderungen und stößt bei allen Online-Spielern ein Update an.
- **Manuell Zufügen**: Im Editor ein noch nicht zugeordnetes Gildenmitglied auswählen und Discordname sowie die 17- bis 20-stellige Discord-ID eingeben. Alternativ über die Lupe einen bekannten Discordnamen mit automatisch eingetragener ID auswählen; „None“ kehrt zur manuellen Eingabe zurück. „Übernehmen“ speichert und verteilt die Zuordnung als `unconfirmed` und leert das Formular.

### Konfiguration

#### Öffnen

```
/sdit config
```

**Oder:** Rechtsklick auf Minimap-Button

#### Konfigurationsoptionen

##### Fenster-Einstellungen

| Option | Auswirkung |
|--------|-----------|
| **Fenster Breite** | Breite in Pixeln (z.B. 400) |
| **Fenster Höhe** | Höhe in Pixeln (z.B. 500) |
| **Rahmen-Breite** | Dicke des Rahmens (z.B. 2) |

##### Design-Einstellungen

| Option | Auswirkung |
|--------|-----------|
| **Rahmenfarbe** | Farbe des Rahmens (RGB) |
| **Hintergrundfarbe** | Hintergrund des Fensters (RGB) |
| **Hintergrund-Transparenz** | Deckkraft 0-1 (1=opak, 0=transparent) |
| **Schriftart** | Arial, Verdana, etc. |
| **Schriftgröße** | Größe in Pixeln (z.B. 12) |

##### Minimap

| Option | Auswirkung |
|--------|-----------|
| **Minimap Button anzeigen** | Ein/Aus |
| **Button Größe** | Klein/Mittel/Groß |
| **Button Position** | Wo auf der Minimap |

#### Einstellungen speichern

Alle Einstellungen werden automatisch gespeichert!

- Pro Charakter (nicht global)
- Persistent nach /reload und Restart
- Zu finden in: `SavedVariables\SlowedDownInviteTool.lua`

### Troubleshooting

#### Addon öffnet sich nicht

**Problem:** `/sdit` funktioniert nicht

**Lösung:**
1. Stelle sicher, dass das Addon aktiviert ist
   - Addons-Menü → SlowedDownInviteTool → Häkchen setzen
2. Versuche `/reload`
3. Starte WoW neu
4. Prüfe den Addon-Ordner: `SlowedDownInviteTool` Folder muss exakt so heißen

#### JSON-Import funktioniert nicht

**Problem:** "Invalid JSON" Fehler

**Lösung:**
1. Prüfe JSON-Format: https://jsonlint.com/
2. Vergleiche mit Beispiel
3. Achte auf Escape-Sequenzen: `\"` statt `"`
4. Keine Zeilenumbrüche im JSON

**Beispiel korrekt:**
```
{"event":{"name":"Test"},"members":[]}
```

**Beispiel falsch:**
```
{
  "event": {
    "name": "Test"
  }
}
```

#### Einladungen funktionieren nicht

**Problem:** Spieler erhalten keine Einladungen

**Lösung:**
1. Du musst Gruppenlead/Raidlead sein
2. Prüfe, dass Spieler noch nicht in der Gruppe sind
3. Versuche einen einzelnen Spieler einzuladen
4. Prüfe den Chat auf Fehlermeldungen

#### Minimap-Button verschwindet

**Problem:** Der Button ist weg

**Lösung:**
1. Öffne Konfiguration: `/sdit config`
2. Stelle sicher: "Minimap Button anzeigen" ist aktiviert
3. Versuche `/reload`
4. Bei Problemen: Lösche `SlowedDownInviteTool.lua` aus SavedVariables

#### Performance-Probleme

**Problem:** FPS-Drops oder Lag

**Lösung:**
1. Das Addon sollte kein Lag verursachen (<1% CPU)
2. Prüfe andere Addons
3. Versuche das Fenster zu minimieren
4. Deaktiviere komplexe Rollen-Filter

---

<a id="english"></a>

## 🇬🇧 User Handbook - English

### Table of Contents
1. [Overview](#overview)
2. [Installation](#installation)
3. [Getting Started](#getting-started)
4. [Window Overview](#window-overview)
5. [Import Function](#import-function)
6. [Sending Invitations](#sending-invitations)
7. [Configuration](#configuration)
8. [Troubleshooting](#troubleshooting)

### Overview

SlowedDownInviteTool is an addon that helps raid leaders automatically invite players from a Discord list to their group/raid.

**Main Features:**
- 📥 Import data from WoWGroupPlaner
- 📋 Organize players by categories
- 👥 Invite multiple players at once
- ⚙️ Fully customizable

### Installation

1. Install addon in `World of Warcraft\Interface\AddOns\`
2. Start WoW
3. Enable addon (Addons menu)
4. Type `/reload` or restart WoW

### Getting Started

**Open addon:**
```
/sdit
```

**Or use minimap button:**
- **Left-click**: Open/close window
- **Right-click**: Open configuration

### Window Overview

```
╔═════════════════════════════════════╗
║ InviteList          [_]  [x]       ║ ← Header with buttons
╠═════════════════════════════════════╣
║ [+] Active                          ║ ← Category (collapsible)
║   [+] Tank                          ║ ← Role
║       Player1 Buttomland   [✓]     ║ ← Member
║   [+] Healer                        ║
║       Player2 Eastsea      [✓]     ║
║   [+] DPS                           ║
║       Player3 Westsea      [ ]     ║
║ [+] Bank                            ║
║   ...                               ║
║ [+] Late                            ║
║   ...                               ║
╠═════════════════════════════════════╣
║ [Import]                   [Invite] ║ ← Buttons
╚═════════════════════════════════════╝
```

**Elements:**
- **[_]**: Minimize window
- **[x]**: Close window
- **[+]/[-]**: Expand/collapse category
- **[✓]/[ ]**: Checkbox for selection
- **Import**: Import data
- **Invite**: Send invitations

### Import Function

#### Step 1: Export JSON

In WoWGroupPlaner Discord bot, use the export button. The export is a JSON string with this structure:

```json
{
  "event": {
    "name": "Dungeon Run Deadmines",
    "instance": "The Deadmines"
  },
  "members": [
    {
      "char": "PlayerName",
      "discord": {"name": "Discord | Name", "id": "12345"},
      "class": "Warrior",
      "spec": "Protection",
      "role": "Tank",
      "status": "active",
      "note": "has buff"
    }
  ]
}
```

#### Step 2: Start Import

1. Open SlowedDownInviteTool: `/sdit`
2. Click **[Import]** button
3. An input dialog opens
4. Paste the JSON string (Ctrl+V)
5. Click **[OK]** or press Enter

#### Step 3: Verify Data

The addon imports and automatically organizes:

```
✓ Players automatically categorized
✓ Roles correctly assigned
✓ Status recognized
✓ Discord names visible
```

**Problems?**
- Check JSON format (https://jsonlint.com/)
- See [FAQ](FAQ.md#q-json-import-doesnt-work)

### Sending Invitations

#### Select Players

1. Mark the players you want to invite
   - Click checkbox: [✓] becomes [ ]
   - All players have checkmarks by default

2. **Notes:**
   - Already invited players have green checkmark: **[✓]** (not clickable)
   - Players without character: [ ] (checkbox disabled until character selected)
   - Remove check: Click checkbox

#### Select Character (if needed)

If a player has no WoW character (`char: null`):

1. A **dropdown list** appears in the zone column
2. Online guild members are shown
3. Select the matching character
4. Checkbox becomes enabled: [ ] → [✓]

#### Send Invitations

1. Make sure you're the group/raid leader
2. Mark the desired players
3. Click **[Invite]** button
4. The addon sends invitations automatically
5. Confirmation in chat: "✅ Invitations sent"

If the invite list contains more than five participants and you are already in a party, the addon asks whether to convert it to a raid before inviting. If you decline, invitations are still sent to the party. If you are alone, invite someone first; the question appears the next time you click **Invite** once the party exists.

**Tips:**
- Per invitation ~100ms wait time
- For 20 players: ~2 seconds
- No performance impact

### Guild Meeting and Version List

- **Guild Meeting**: The guild master can load the complete guild roster from the main window. Online characters are selected by default; offline characters remain visible and can be selected manually.
- **Gear / Versions**: Officers and the guild master can open Settings with the gear button. The **Versions** tab queries addon versions from currently reachable guild members over the guild addon channel.

### Character Assignments (Discord → Character)

The addon keeps a versioned database that is synchronized between all addon users over the guild addon channel. It maps each Discord ID to the Discord name and characters (status `unconfirmed` or `confirmed`).

- **Dropdown preselection**: If a member signed up with their Discord ID only, the addon preselects the matching online character in the dropdown (confirmed assignments first). A dropdown that was cleared on purpose stays empty.
- **Learning while inviting**: When such a member is invited with a chosen character, the combination is shared with all online players as `unconfirmed` (unless it is already known).
- **List button (three bars)**: Left of "_" it opens a movable window with all characters (in class color) and their Discord names. Type a search text and press the magnifier (or Enter) to filter; the "x" in the search field resets the search.
- **Settings → Mapping Import** (officers): paste JSON and press "Import", e.g. `{"231797826022146048":{"discordName":"Baturios | Micha","characters":["Baturios Flitzeflink"]}}`. Imported assignments are `confirmed`.
- **Settings → Manage Chars** (officers): table of all assignments with a checkbox (checked = `confirmed`). "Apply" writes the changes and triggers an update for all online players.
- **Add manually**: Select an unassigned guild member and enter a Discord name and its 17- to 20-digit Discord ID. Alternatively, use the magnifying glass to select a known Discord name and fill its ID automatically; "None" returns to manual input. "Apply" saves and shares the assignment as `unconfirmed` and clears the form.

### Configuration

#### Open Configuration

```
/sdit config
```

**Or:** Right-click minimap button

#### Configuration Options

##### Window Settings

| Option | Effect |
|--------|--------|
| **Window Width** | Width in pixels (e.g. 400) |
| **Window Height** | Height in pixels (e.g. 500) |
| **Border Width** | Border thickness (e.g. 2) |

##### Design Settings

| Option | Effect |
|--------|--------|
| **Border Color** | Frame color (RGB) |
| **Background Color** | Window background (RGB) |
| **Background Opacity** | Opacity 0-1 (1=opaque, 0=transparent) |
| **Font Face** | Arial, Verdana, etc. |
| **Font Size** | Size in pixels (e.g. 12) |

##### Minimap

| Option | Effect |
|--------|--------|
| **Show Minimap Button** | On/Off |
| **Button Size** | Small/Medium/Large |
| **Button Position** | Where on minimap |

#### Save Settings

All settings are automatically saved!

- Per character (not global)
- Persistent after /reload and restart
- Located in: `SavedVariables\SlowedDownInviteTool.lua`

### Troubleshooting

#### Addon won't open

**Problem:** `/sdit` doesn't work

**Solution:**
1. Make sure addon is enabled
   - Addons menu → SlowedDownInviteTool → Check box
2. Try `/reload`
3. Restart WoW
4. Check addon folder: `SlowedDownInviteTool` must be exact name

#### JSON import doesn't work

**Problem:** "Invalid JSON" error

**Solution:**
1. Check JSON format: https://jsonlint.com/
2. Compare with example
3. Watch for escape sequences: `\"` not `"`
4. No line breaks in JSON

**Example correct:**
```
{"event":{"name":"Test"},"members":[]}
```

**Example wrong:**
```
{
  "event": {
    "name": "Test"
  }
}
```

#### Invitations don't work

**Problem:** Players don't receive invitations

**Solution:**
1. You must be group/raid leader
2. Check players aren't already in group
3. Try inviting a single player first
4. Check chat for error messages

#### Minimap button disappears

**Problem:** Button is gone

**Solution:**
1. Open configuration: `/sdit config`
2. Make sure: "Show Minimap Button" is enabled
3. Try `/reload`
4. If problems persist: Delete `SlowedDownInviteTool.lua` from SavedVariables

#### Performance issues

**Problem:** FPS drops or lag

**Solution:**
1. Addon should not cause lag (<1% CPU)
2. Check other addons
3. Try minimizing the window
4. Disable complex role filters

---

**Version**: 1.0.0  
**Last Updated**: 2026-11-29
