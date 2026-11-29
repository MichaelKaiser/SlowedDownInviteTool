# Häufig gestellte Fragen (FAQ)

[🇩🇪 Deutsch](#deutsch) | [🇬🇧 English](#english)

---

<a id="deutsch"></a>

## 🇩🇪 FAQ - Deutsch

### Allgemeine Fragen

**F: Für welche WoW-Version ist das Addon?**
A: Das Addon ist für **WoW Forever** entwickelt. Es funktioniert nicht mit anderen Versionen.

**F: Kann ich das Addon auf mehreren Servern nutzen?**
A: Ja! Das Addon funktioniert auf allen Servern und speichert die Einstellungen pro Server.

**F: Muss ich WoW neu starten, um das Addon zu aktivieren?**
A: Nein, du kannst `/reload` im Spiel eingeben. Ein Neustart ist nicht nötig.

### Installation & Setup

**F: Wo genau soll ich das Addon installieren?**
A: Im Ordner: `World of Warcraft\Interface\AddOns\SlowedDownInviteTool`

**F: Das Addon wird nicht angezeigt. Was kann ich tun?**
A: 
1. Stelle sicher, dass es im Addon-Menü aktiviert ist
2. Prüfe den Ordner-Namen (muss exakt `SlowedDownInviteTool` heißen)
3. Versuche `/reload`
4. Starte WoW neu

**F: Wo finde ich die Konfiguration?**
A: Öffne die Konfiguration mit:
- Kommando: `/sdit config`
- Oder: Rechtsklick auf den Minimap-Button

### Verwendung & Import

**F: Wie importiere ich Daten?**
A:
1. Öffne das Addon: `/sdit`
2. Klick auf "Import" Button
3. Paste den JSON-String aus Discord
4. Klick "OK"

**F: Welches Format erwartet das Addon für den JSON-Import?**
A: Siehe die Beispiel-JSON in der README.md oder im Benutzerhandbuch.

**F: Was bedeuten die Status "active", "bank", "late"?**
A:
- **active**: Spieler ist angemeldet und verfügbar
- **bank**: Spieler ist dabei, aber nicht sofort verfügbar (Bank-Ersatz)
- **late**: Spieler kommt später hinzu

**F: Was passiert, wenn ein Charakter null ist?**
A: Das Addon zeigt dann den Discord-Namen an. Du kannst dann über ein Dropdown einen Gildenmitglied auswählen.

### Einladungen & Rollen

**F: Wie lade ich Spieler ein?**
A:
1. Markiere die gewünschten Spieler über die Checkboxen
2. Klick "Invite"
3. Spieler erhalten die Einladungen

**F: Was bedeuten die Rollen Tank, Heal, DD?**
A:
- **Tank**: Verteidiger (trägt Schaden)
- **Heal**: Heiler (heilt die Gruppe)
- **DD**: Schaden (Damage Dealer)

**F: Kann ich nur bestimmte Rollen einladen?**
A: Ja! Nutze die Checkboxen um nur die gewünschten Spieler zu markieren.

**F: Wie viele Spieler kann ich einladen?**
A: Das hängt von deiner Gruppe ab:
- **Dungeon**: 5 Spieler
- **Raid**: 10, 20 oder 40 Spieler

### Performance & Probleme

**F: Belastet das Addon die Performance?**
A: Nein! Das Addon ist optimiert für <1% CPU und <2 MB RAM.

**F: Das Addon crasht mein WoW. Was kann ich tun?**
A:
1. Deaktiviere das Addon
2. Öffne ein GitHub Issue: https://github.com/MichaelKaiser/SlowedDownInviteTool/issues
3. Beschreibe das Problem genau

**F: Der JSON-Import funktioniert nicht.**
A:
1. Prüfe das JSON-Format (nutze https://jsonlint.com/)
2. Vergleiche mit dem Beispiel-Format
3. Prüfe auf Sonderzeichen und Escape-Sequenzen
4. Öffne ein Issue mit Beispiel-JSON

### Konfiguration

**F: Wo speichert das Addon die Einstellungen?**
A: Die Einstellungen werden in der WoW SavedVariables speichert. Pfad:
- `World of Warcraft\WTF\Account\<Account>\SavedVariables\SlowedDownInviteTool.lua`

**F: Kann ich die Fenster-Größe ändern?**
A: Ja! Öffne die Konfiguration (`/sdit config`) und stelle die Größe ein. Du kannst auch per Drag am Fenster-Rand ziehen.

**F: Wie ändere ich die Farben?**
A: In der Konfiguration (`/sdit config`) kannst du:
- Rahmenfarbe
- Hintergrundfarbe
- Rahmenbreite ändern

**F: Kann ich den Minimap-Button deaktivieren?**
A: Ja! In der Konfiguration: `/sdit config` → "Minimap Button anzeigen" deaktivieren.

### Sprache & Lokalisierung

**F: Wie stelle ich die Sprache um?**
A: Das Addon erklärt automatisch deine WoW-Sprache. Es unterstützt:
- **Deutsch** (deDE)
- **Englisch** (enUS)

Die Sprache kann nicht manuell umgestellt werden, sondern folgt der System-Einstellung.

### Support & Fehlerbericht

**F: Wie melde ich einen Bug?**
A: Öffne ein Issue auf GitHub:
https://github.com/MichaelKaiser/SlowedDownInviteTool/issues

Bitte beschreibe:
- Was ist passiert?
- Was hast du erwartet?
- Wie kannst du das Problem wiederholen?
- Welche WoW-Version nutzt du?

**F: Gibt es einen Discord-Server?**
A: Derzeit nicht. Nutze für Support GitHub Issues oder die FAQ.

**F: Kann ich das Addon auf verschiedene Plattformen nutzen?**
A: Das Addon funktioniert auf Windows, macOS und Linux, da WoW Forever auf allen Plattformen verfügbar ist.

---

<a id="english"></a>

## 🇬🇧 FAQ - English

### General Questions

**Q: Which WoW version does this addon support?**
A: This addon is built for **WoW Forever**. It does not work with other versions.

**Q: Can I use the addon on multiple servers?**
A: Yes! The addon works on all servers and stores settings per server.

**Q: Do I need to restart WoW to activate the addon?**
A: No, you can type `/reload` in-game. A restart is not necessary.

### Installation & Setup

**Q: Where exactly should I install the addon?**
A: In the folder: `World of Warcraft\Interface\AddOns\SlowedDownInviteTool`

**Q: The addon is not showing. What can I do?**
A:
1. Make sure it's enabled in the Addons menu
2. Check the folder name (must be exactly `SlowedDownInviteTool`)
3. Try `/reload`
4. Restart WoW

**Q: Where do I find the configuration?**
A: Open configuration with:
- Command: `/sdit config`
- Or: Right-click the minimap button

### Usage & Import

**Q: How do I import data?**
A:
1. Open the addon: `/sdit`
2. Click "Import" button
3. Paste the JSON string from Discord
4. Click "OK"

**Q: What JSON format does the addon expect?**
A: See the example JSON in the README.md or user handbook.

**Q: What do the statuses "active", "bank", "late" mean?**
A:
- **active**: Player is signed up and immediately available
- **bank**: Player is in, but not immediately available (bench/alternate)
- **late**: Player joins later

**Q: What happens if a character is null?**
A: The addon displays the Discord name instead. You can then select a guild member from a dropdown.

### Invitations & Roles

**Q: How do I invite players?**
A:
1. Mark desired players with checkboxes
2. Click "Invite"
3. Players receive invitations

**Q: What do the roles Tank, Heal, DPS mean?**
A:
- **Tank**: Defender (takes damage)
- **Heal**: Healer (heals the group)
- **DPS**: Damage (Damage Dealer)

**Q: Can I invite only specific roles?**
A: Yes! Use the checkboxes to mark only the desired players.

**Q: How many players can I invite?**
A: Depends on your group:
- **Dungeon**: 5 players
- **Raid**: 10, 20, or 40 players

### Performance & Issues

**Q: Does the addon impact performance?**
A: No! The addon is optimized for <1% CPU and <2 MB RAM.

**Q: The addon crashes my WoW. What can I do?**
A:
1. Disable the addon
2. Open a GitHub issue: https://github.com/MichaelKaiser/SlowedDownInviteTool/issues
3. Describe the problem in detail

**Q: JSON import doesn't work.**
A:
1. Check JSON format (use https://jsonlint.com/)
2. Compare with example format
3. Check for special characters and escape sequences
4. Open an issue with example JSON

### Configuration

**Q: Where are the addon settings stored?**
A: Settings are stored in WoW SavedVariables. Path:
- `World of Warcraft\WTF\Account\<Account>\SavedVariables\SlowedDownInviteTool.lua`

**Q: Can I change the window size?**
A: Yes! Open configuration (`/sdit config`) and set the size. You can also drag the window edge.

**Q: How do I change colors?**
A: In configuration (`/sdit config`) you can change:
- Border color
- Background color
- Border width

**Q: Can I disable the minimap button?**
A: Yes! In configuration: `/sdit config` → disable "Show Minimap Button".

### Language & Localization

**Q: How do I change the language?**
A: The addon automatically detects your WoW language. It supports:
- **German** (deDE)
- **English** (enUS)

Language cannot be manually changed; it follows your system setting.

### Support & Bug Reports

**Q: How do I report a bug?**
A: Open an issue on GitHub:
https://github.com/MichaelKaiser/SlowedDownInviteTool/issues

Please describe:
- What happened?
- What did you expect?
- How can you reproduce the problem?
- Which WoW version are you using?

**Q: Is there a Discord server?**
A: Currently not. Use GitHub Issues or this FAQ for support.

**Q: Can I use the addon on different platforms?**
A: Yes, the addon works on Windows, macOS, and Linux, as WoW Forever is available on all platforms.

---

**Version**: 1.0.0  
**Last Updated**: 2026-11-29
