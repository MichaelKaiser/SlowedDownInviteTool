# GitHub Repository Vorbereitung - Checkliste

Checkliste zur Vorbereitung des GitHub Repositories für Phase 15 CI/CD Automation.

## ✅ Vorbedingungen

Bevor die GitHub Workflows laufen können, müssen folgende Schritte manuell durchgeführt werden:

---

## 1. GitHub Repository Konfiguration

- [ ] GitHub Repository erstellen oder verifizieren
  - Repository Name: `SlowedDownInviteTool`
  - Visibility: Public (für Curseforge Integration)
  - Description: "WoW Forever addon for group/raid invite management"

- [ ] Repository Settings öffnen
  - Gehe zu: Repository → Settings

- [ ] Branch Protection (empfohlen)
  - Settings → Branches → Add rule
  - Branch name: `main`
  - [x] Require pull request reviews before merging
  - [x] Require status checks to pass before merging

---

## 2. GitHub Secrets Einrichten

**Navigation**: Repository → Settings → Secrets and variables → Actions

### Secret 1: CURSEFORGE_TOKEN

```
Name: CURSEFORGE_TOKEN
Value: [YOUR_CURSEFORGE_TOKEN]
```

**Schritte**:
1. Klicke auf "New repository secret"
2. Name: `CURSEFORGE_TOKEN`
3. Value: `[Dein Curseforge API Token - Siehe Curseforge Account Settings]`
4. Klicke "Add secret"

### Secret 2: CURSEFORGE_PROJECT_ID

```
Name: CURSEFORGE_PROJECT_ID
Value: [YOUR_PROJECT_ID]
```

**Schritte**:
1. Klicke auf "New repository secret"
2. Name: `CURSEFORGE_PROJECT_ID`
3. Value: `[Deine Addon Project-ID von Curseforge]`
4. Klicke "Add secret"

### Verifikation

Nach dem Hinzufügen sollte im "Repository secrets" Bereich stehen:
- ✅ CURSEFORGE_TOKEN (●●●●●●●●●●●●●●●●●●●●●●●●●●●●●●)
- ✅ CURSEFORGE_PROJECT_ID (●●●●●●●●)

---

## 3. GitHub Actions Aktivieren

- [ ] Verifikation dass Actions aktiviert sind
  - Gehe zu: Repository → Actions
  - Sollte "Workflows" anzeigen
  - Falls deaktiviert: Settings → Actions → "Allow all actions and reusable workflows"

---

## 4. Workflow Files Vorbereiten

Die folgenden Dateien müssen sich im Repository befinden:

- [x] `.github/workflows/ci.yml` (5.4 KB)
- [x] `.github/workflows/release.yml` (9.3 KB)
- [x] `build.ps1` (5.6 KB)
- [x] `build.sh` (4.6 KB)

**Verifikation lokal**:
```bash
# Checke ob Dateien existieren
ls -la .github/workflows/
ls -la build.ps1 build.sh
```

---

## 5. Git Repository Synchronisieren

- [ ] Lokales Repository zu GitHub pushen

```bash
# 1. Wenn noch nicht geschehen: Remote hinzufügen
git remote add origin https://github.com/[USERNAME]/SlowedDownInviteTool.git

# 2. Main Branch tracken
git branch -u origin/main main

# 3. Alle Changes pushen
git push -u origin main

# 4. Doc Push (falls dokumentiert):
# doc/ ist in .gitignore, wird nicht gepusht

# 5. Verify
git log --oneline | head -5
git remote -v
```

---

## 6. Test-Release Durchführen

Nach dem Pushen kannst du einen Test-Release durchführen:

### Test 1: CI Pipeline Testen

```bash
# Kleine Änderung machen
echo "# Test" >> README.md

# Committen und Pushen
git add README.md
git commit -m "test: CI pipeline test"
git push origin main
```

**Verifikation**:
1. Gehe zu Repository → Actions
2. Sollte einen Workflow-Run unter "CI - Continuous Integration" sehen
3. Warte bis er durchläuft (5-10 Minuten)
4. Sollte grünes Häkchen zeigen ✅

### Test 2: Release Pipeline Testen

```bash
# Release Tag erstellen
git tag v1.0.0-rc1

# Tag pushen (triggert release.yml)
git push origin v1.0.0-rc1
```

**Verifikation**:
1. Gehe zu Repository → Actions
2. Sollte einen Workflow-Run unter "Release - Build & Deploy" sehen
3. Warte bis er durchläuft (2-3 Minuten)
4. Prüfe die einzelnen Jobs:
   - [x] prepare
   - [x] build
   - [x] github_release
   - [x] curseforge_deploy
   - [x] success

### Test 3: GitHub Release Verifikation

```bash
# Prüfe ob Release erstellt wurde
# Gehe zu: Repository → Releases
# Sollte v1.0.0-rc1 anzeigen
# Package sollte als Attachment dabei sein
```

### Test 4: Curseforge Verifikation

Nach erfolgreichem Release-Workflow:
1. Gehe zu https://www.curseforge.com/wow/addons/sloweddowninvitetool
2. Prüfe ob neue Datei hochgeladen wurde
3. Version sollte angezeigt werden

**Falls Curseforge nicht aktualisiert:**
- API Token in Secrets überprüfen
- Project ID korrekt (1839477)?
- Workflow-Logs für API-Fehler prüfen

---

## 7. Dokumentation Lokalisieren

Stelle sicher dass folgende Docs im Repository sind:

- [x] `doc/GITHUB_SECRETS_SETUP.md` - Secrets Anleitung
- [x] `doc/DEPLOYMENT_GUIDE.md` - Deployment Handbuch
- [x] `doc/PHASE_15_STATUS.md` - Phase 15 Status
- [x] `doc/PHASE_15_SUMMARY.md` - Phase 15 Zusammenfassung

**Hinweis**: doc/ ist in .gitignore, diese werden lokal gespeichert (nicht gepusht)

---

## 8. Workflow Debugging

Wenn Workflows fehlschlagen:

### Logs Anschauen

1. Repository → Actions
2. Fehlgeschlagenen Workflow anklicken
3. Job expandieren → Log-Zeilen durchsuchen

### Häufige Fehler

#### "CURSEFORGE_TOKEN: not found"
- GitHub Secrets nicht konfiguriert
- Lösung: Siehe Schritt 2 oben

#### "HTTP 401 Unauthorized"
- Token ungültig/abgelaufen
- Lösung: Token in Curseforge regenerieren und Secret aktualisieren

#### "No zip file found"
- Build fehlgeschlagen
- Lösung: Addon-Struktur überprüfen, CI-Logs lesen

#### "File already exists"
- Datei wird aktualisiert (OK)
- Kann ignoriert werden

---

## 9. Produktive Releases Vorbereiten

Nach erfolgreichem Test-Release:

1. Test-Tag löschen:
   ```bash
   git tag -d v1.0.0-rc1
   git push origin :v1.0.0-rc1
   ```

2. Nächste produktive Version planen:
   - Versionsnummer (Semantic Versioning)
   - Changelog aktualisieren
   - Final Testing durchführen

3. Produktiven Release triggern:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

---

## ✅ Checkliste zur Verifikation

Nach Abschluss aller Schritte:

- [ ] GitHub Repository erstellt
- [ ] Branch Protection konfiguriert (empfohlen)
- [ ] CURSEFORGE_TOKEN Secret hinzugefügt
- [ ] CURSEFORGE_PROJECT_ID Secret hinzugefügt
- [ ] GitHub Actions aktiviert
- [ ] Workflow-Dateien im Repository
- [ ] Git Main Branch gepusht
- [ ] CI Pipeline erfolgreich durchgelaufen
- [ ] Release Pipeline Test erfolgreich durchgelaufen
- [ ] GitHub Release erstellt
- [ ] Curseforge Update verifiziert

---

## 📝 Weitere Ressourcen

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Curseforge API Docs](https://support.curseforge.com/en/articles/4432223)
- [Deployment Guide](DEPLOYMENT_GUIDE.md)
- [GitHub Secrets Setup](GITHUB_SECRETS_SETUP.md)

---

**Nach Abschluss dieser Checkliste ist das Repository produktionsreif für automatisierte CI/CD!** 🚀
