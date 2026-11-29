# Deployment-Handbuch - SlowedDownInviteTool

Dieses Handbuch erklärt, wie neue Versionen des Addons released und deployt werden.

## Automatisierter Release-Prozess

Nach Phase 15 funktioniert der komplette Release vollautomatisch über GitHub Actions:

### Standard Release Process

```bash
# 1. Code-Änderungen vornehmen (lokal)
git add .
git commit -m "feat: neue Feature xyz"

# 2. Zu GitHub pushen (triggert CI-Tests)
git push origin main

# 3. Wenn CI erfolgreich: Release-Tag erstellen
git tag v1.0.1

# 4. Tag pushen (triggert Release-Workflow)
git push origin v1.0.1
```

### Was passiert automatisch nach dem Tag-Push?

1. **GitHub Actions startet**:
   - release.yml Workflow wird triggert
   - Dauer: ~2-3 Minuten

2. **Build & Test Phase**:
   - Addon-Struktur wird validiert
   - Version im .toc File wird aktualisiert
   - Addon-Package wird erstellt

3. **GitHub Release**:
   - Automatische Release-Seite wird erstellt
   - Addon-Package wird als Attachment hochgeladen
   - Release-Notes werden generiert

4. **Curseforge Upload**:
   - Package wird via API zu Curseforge hochgeladen
   - Addon wird sofort verfügbar

5. **Fertig!**:
   - Addon ist auf Curseforge live
   - GitHub Release-Seite ist aktiv
   - Workflow-Logs sind im Actions-Tab einsehbar

## Lokales Testing vor Release

Vor einem Release sollten folgende Tests lokal durchgeführt werden:

### Test 1: Addon-Build testen

```powershell
# Windows
.\build.ps1 -Version "1.0.1"
```

```bash
# Linux/macOS
chmod +x build.sh
./build.sh 1.0.1
```

Das erstellt eine Datei `build/SlowedDownInviteTool-1.0.1.zip`

### Test 2: Package-Inhalt überprüfen

```bash
# ZIP-Inhalt auflisten
unzip -l build/SlowedDownInviteTool-1.0.1.zip

# Sollte enthalten:
# SlowedDownInviteTool.toc
# main.lua
# src/ (Verzeichnis)
```

### Test 3: .toc File überprüfen

```bash
# Version in .toc File überprüfen
grep "Version:" build/SlowedDownInviteTool/SlowedDownInviteTool.toc

# Sollte zeigen: ## Version: 1.0.1
```

### Test 4: Addon lokal installieren

```bash
# In dein WoW Addons-Verzeichnis extrahieren:
# World of Warcraft/_retail_/Interface/AddOns/

# In WoW testen:
# /sdit
```

## Workflow der Versionen

### Semantic Versioning

Das Projekt verwendet [Semantic Versioning](https://semver.org/):

- **Major.Minor.Patch** (z.B. v1.0.0)
  - Major: Große Funktionsänderungen (Breaking Changes)
  - Minor: Neue Features (Rückwärts-kompatibel)
  - Patch: Bugfixes

### Beispiele:

```
v1.0.0 → v1.0.1 (Bugfix, nur Patch)
v1.0.1 → v1.1.0 (Neue Features, Minor)
v1.1.0 → v2.0.0 (Breaking Changes, Major)
```

## Versionsdatei Aktualisierung

Die Version wird an zwei Orten gespeichert:

1. **Git Tag** (z.B. `v1.0.1`)
   - Wird manuell erstellt
   - Triggert den Release-Workflow

2. **SlowedDownInviteTool.toc** (Addon-Manifest)
   - Wird automatisch von release.yml aktualisiert
   - Zeigt die aktuelle Version im WoW Addon-Manager an

### Manuelles Aktualisieren (falls nötig)

Falls die automatische Aktualisierung fehlschlagen sollte:

```bash
# .toc File öffnen
nano SlowedDownInviteTool.toc

# Folgende Zeile suchen und anpassen:
## Version: 1.0.1

# Speichern und Committen
git add SlowedDownInviteTool.toc
git commit -m "chore: bump version to 1.0.1"
```

## GitHub Actions Status überprüfen

Nach einem Tag-Push kannst du den Fortschritt im GitHub Actions-Tab sehen:

1. Gehe zu: https://github.com/[dein-username]/SlowedDownInviteTool
2. Klicke auf **Actions** Tab
3. Sieh den "Release - Build & Deploy" Workflow
4. Klicke auf den Workflow um Details zu sehen

### Workflow-Jobs:

- **prepare**: Tag-Validierung und Version-Extraktion
- **build**: Addon-Package erstellen
- **github_release**: GitHub Release erstellen
- **curseforge_deploy**: Zu Curseforge uploaden
- **success/failure**: Zusammenfassung

## Troubleshooting

### Problem: Release schlägt fehl

**Logs überprüfen**:
1. GitHub Actions Tab öffnen
2. Fehlgeschlagenen Workflow anklicken
3. Job expandieren um Fehlermeldung zu sehen

**Häufige Fehler**:

#### "CURSEFORGE_TOKEN: not found"
- GitHub Secrets nicht konfiguriert
- Lösung: Siehe [GITHUB_SECRETS_SETUP.md](GITHUB_SECRETS_SETUP.md)

#### "HTTP 401 Unauthorized"
- Curseforge Token ist ungültig
- Lösung: Token in GitHub Secrets aktualisieren

#### "No zip file found"
- Build-Step ist fehlgeschlagen
- Lösung: Addon-Struktur überprüfen

#### "Version mismatch"
- .toc File version stimmt nicht
- Lösung: .toc File manuell aktualisieren

### Problem: Addon lädt nicht auf Curseforge

**Überprüfung**:
1. Curseforge Token gültig?
2. Project ID korrekt (1839477)?
3. Package-Größe ok (< 100 MB)?

**Fix**:
1. Token regenerieren auf Curseforge
2. GitHub Secret aktualisieren
3. Neuen Release-Tag pushen

## Hotfix / Schnelle Fixes

Für dringende Bugfixes:

```bash
# 1. Bugfix implementieren
git add .
git commit -m "fix: kritischer Bug xyz"

# 2. Hotfix-Version erstellen (nur Patch erhöhen)
git tag v1.0.2

# 3. Zu GitHub pushen
git push origin main
git push origin v1.0.2

# 4. Addon wird sofort auf Curseforge verfügbar
# (Workflow läuft 2-3 Minuten)
```

## Release Notes verfassen

Release Notes werden automatisch aus der Commit-Historie erstellt, aber für bessere Docs:

1. Öffne CHANGELOG.md
2. Füge neue Version hinzu:
```markdown
## v1.0.1 (2024-01-15)

### Features
- Feature xyz hinzugefügt

### Bugfixes
- Bug abc gefixt

### Breaking Changes
- Keine
```

3. Committen und Pushen

## Checkliste vor Release

- [ ] Alle Features implementiert
- [ ] Tests durchgeführt (lokal und GitHub)
- [ ] Addon funktioniert im WoW
- [ ] Versionsnummer erhöht (optional, wird auto-gesetzt)
- [ ] CHANGELOG.md aktualisiert
- [ ] Git Tag erstellt (`git tag v1.x.x`)
- [ ] Tag gepusht (`git push origin v1.x.x`)
- [ ] Release-Workflow erfolgreich (GitHub Actions prüfen)
- [ ] Addon auf Curseforge verfügbar

## Automatische Backups

GitHub speichert automatisch:
- Alle Releases in Release-Tab
- Alle Packages als Attachments
- Vollständige Workflow-Logs
- Git History aller Commits

**Curseforge** speichert:
- Alle hochgeladenen Versionen
- Möglichkeit, vorherige Versionen zu aktivieren
- Automatische Backups

## FAQ

**F**: Was wenn der Workflow fehlschlägt?
**A**: Der Workflow stoppt automatisch. GitHub schickt eine Benachrichtigung. Logs überprüfen und Fehler beheben.

**F**: Kann ich einen Release rückgängig machen?
**A**: Ja - entweder Tag löschen oder ältere Version auf Curseforge reactivieren.

**F**: Kann ich mehrere Versionen gleichzeitig released werden?
**A**: Nein - jeder Tag triggert einen separaten Workflow. Aber Workflows laufen parallel.

**F**: Wie viel kostet GitHub Actions?
**A**: Free (bis zu 2000 Minuten/Monat). Release-Workflow braucht ~3 Minuten pro Release.

## Support

Bei Fragen oder Problemen:
1. Logs im GitHub Actions Tab überprüfen
2. [GitHub Actions Docs](https://docs.github.com/en/actions) lesen
3. [Curseforge API Docs](https://support.curseforge.com/en/articles/4432223) konsultieren

