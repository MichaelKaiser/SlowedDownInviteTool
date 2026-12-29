# 🚀 Release Workflow - Slowed Down Tools

## Automatischer Deploy-Prozess

Dieses Dokument beschreibt den optimierten Release-Prozess für automatisierte Deployments zu GitHub und CurseForge.

---

## 📋 Standard Release-Workflow

### Phase 1: Entwicklung auf Feature-Branch

```bash
# Neuen Feature-Branch erstellen
git checkout main
git pull origin main
git checkout -b feature/phase-18-new-feature

# Features entwickeln, testen, committen
git add .
git commit -m "Phase 18: New Feature Implementation"
git push origin feature/phase-18-new-feature
```

### Phase 2: Pull Request & Code Review

1. **PR erstellen** auf GitHub: `feature/phase-18 → main`
   ```bash
   # Oder manuell auf GitHub UI:
   # https://github.com/MichaelKaiser/SlowedDownInviteTool/compare/main...feature/phase-18-new-feature
   ```

2. **GitHub Actions CI** startet automatisch:
   - ✅ Addon-Struktur-Validierung
   - ✅ Lua 5.1 Unit Tests
   - ✅ Lint-Checks

3. **Review & Merge**:
   - Wenn alle Checks ✅ grün sind
   - Du approvest den PR
   - Merge zu main (Squash oder Merge Commit)

### Phase 3: Release TagSet & Deploy

```bash
# Local: Checke, dass main aktuell ist
git checkout main
git pull origin main

# Version bestimmen (Semantic Versioning)
# MAJOR.MINOR.PATCH (z.B. 1.1.0)
# - MAJOR: Breaking Changes
# - MINOR: Neue Features
# - PATCH: Bug Fixes

# Tag erstellen (lokal)
git tag -a v1.1.0 -m "Release v1.1.0 - Phase 18 Features

New Features:
- Feature A
- Feature B

Bug Fixes:
- Fix C

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"

# Tag zu GitHub pushen
git push origin v1.1.0
```

---

## 🤖 Automatische GitHub Actions

### On Tag Push (v*.*.*)

**Trigger:** `git push origin v1.1.0`

**Pipeline:**
1. **Prepare Job**
   - Version aus Tag extrahieren (1.1.0)
   - Tag-Format validieren

2. **Build Job**
   - Addon-Struktur validieren
   - Version in `.toc` aktualisieren
   - Addon-Package (`SlowedDownTools-1.1.0.zip`) erstellen
   - Artifact speichern

3. **GitHub Release Job**
   - Release auf GitHub erstellen
   - Package als Download anhängen
   - Release Notes automatisch generieren

4. **CurseForge Deploy Job**
   - Package zu CurseForge hochladen
   - Version als "Release" markieren
   - Automatisch verfügbar für WoW-AddOn-Manager

5. **Success Job**
   - Summary ausgeben
   - ✅ Alles komplett!

---

## 🔐 Secrets (Bereits konfiguriert)

Die folgenden Secrets müssen in GitHub eingestellt sein:

| Secret | Wert | Status |
|--------|------|--------|
| `CURSEFORGE_TOKEN` | CurseForge API Token | ✅ Bereits gesetzt |
| `GITHUB_TOKEN` | Auto (GitHub bereitgestellt) | ✅ Auto |

---

## 📌 Semantic Versioning

```
v MAJOR . MINOR . PATCH

v 1    .   1    .   0

Regeln:
- MAJOR: Breaking Changes (Addon-inkompatibel) → v2.0.0
- MINOR: Neue Features (rückwärtskompatibel) → v1.1.0
- PATCH: Bug Fixes (Bug-Fixes) → v1.0.1

Beispiele:
✅ v1.0.0 - Initial Release
✅ v1.1.0 - New features added
✅ v1.1.1 - Bug fix
✅ v2.0.0 - Breaking changes
```

---

## 🔍 Workflow-Status prüfen

**GitHub Actions Dashboard:**
👉 https://github.com/MichaelKaiser/SlowedDownInviteTool/actions

**Live-Verfolgung:**
1. Tag pushen
2. Actions-Tab öffnen
3. Release-Workflow läuft automatisch
4. ~5 Min später: CurseForge aktualisiert

**CurseForge Addon-Seite:**
👉 https://www.curseforge.com/wow/addons/sloweddowninvitetool

---

## ⚠️ Wichtige Hinweise

### Branch Protection (main)

Die `main` Branch ist **geschützt**:
- ✅ Erfordert 1 Approval für PR
- ✅ Checks müssen grün sein
- ✅ Force-Push nicht möglich

**Das ist intentional!** So ist main immer stable.

### Tag-Format

Tags **müssen** dem Format entsprechen:
```
✅ Gültig:   v1.0.0, v1.1.0, v2.0.0, v1.0.1
❌ Ungültig: 1.0.0, v1.0, v1.0.0-beta, release-1.0.0
```

Wenn Tag-Format ungültig ist, startet Release-Pipeline nicht!

### Zuerst PR, dann Tag

**Wichtig:** Erst PR mergen, DANN tag erstellen!

```bash
# ✅ Richtig:
git checkout main
git pull origin main    # Stelle sicher, dass local = remote
git tag v1.1.0
git push origin v1.1.0

# ❌ Falsch:
git tag v1.1.0 auf develop branch
# (Der Code ist nicht auf main - Release wird falsch gepackt!)
```

---

## 🚀 Schnell-Übersicht (TL;DR)

```bash
# 1. Feature-Branch erstellen & entwickeln
git checkout -b feature/phase-18
# ... Entwicklung ...
git push origin feature/phase-18

# 2. PR auf GitHub erstellen (UI oder CLI)
# → Warten auf Checks ✅
# → Approve & Merge

# 3. Tag lokal erstellen
git checkout main
git pull origin main
git tag -a v1.1.0 -m "Release v1.1.0 - Phase 18"

# 4. Tag pushen → Automatischer Deploy! 🚀
git push origin v1.1.0

# ✨ Fertig! In ~5 Min auf CurseForge verfügbar
```

---

## 📞 Troubleshooting

### "Release Pipeline startet nicht"
- ✅ Tag-Format korrekt? (v1.0.0, nicht 1.0.0)
- ✅ Tag auf main-Branch? (nicht auf develop)
- ✅ GitHub Actions aktiviert?
  - Settings → Actions → Allow all actions

### "CurseForge Upload failed (HTTP 401)"
- ❌ `CURSEFORGE_TOKEN` ist falsch
- ✅ Regeneriere Token auf https://www.curseforge.com/account/api-tokens
- ✅ Stelle in GitHub Secrets neu ein

### "GitHub Release but no CurseForge upload"
- Prüfe Actions-Tab für Error-Details
- CurseForge-API momentan down?
- Nächster Versuch: `git tag v1.1.1 && git push origin v1.1.1`

---

## 📊 Checkliste vor Release

Ein Major Release darf erst nach der Client-Abnahme aus
`doc/plans/refactoring/PHASE_07.md` getaggt werden. Vor dem Tag:

- [ ] Feature-Branch gepusht & PR gemergt
- [ ] `git pull origin main` - Local ist aktuell
- [ ] Lua-5.1-Tests, Syntaxprüfung, TOC-/Paketprüfung und CI erfolgreich
- [ ] WoW-Forever-Client-Abnahme einschließlich Upgrade und Rückfall erfolgreich
- [ ] CHANGELOG.md aktualisiert
- [ ] SlowedDownInviteTool.toc Version-Nummern aktuell
- [ ] README.md, deutsches und englisches Benutzerhandbuch sowie Upgrade-Hinweise aktuell
- [ ] Tag-Name folgt Semantic Versioning (v X.Y.Z)

Lua-Tests unter Windows wie im Projekt-CI mit Docker ausführen:

```powershell
docker run --rm -v "${PWD}:/w" -w /w nickblah/lua:5.1 sh -c 'set -e; for f in tests/test_*.lua; do lua "$f"; done'
```

---

## 🎉 Nach dem Release

Nach erfolgreichem Deploy:

1. **GitHub Release ansehen:**
   - https://github.com/MichaelKaiser/SlowedDownInviteTool/releases

2. **CurseForge-Addon prüfen:**
   - Neue Version verfügbar?
   - Changelog angezeigt?
   - Download funktioniert?

3. **WoW-AddOn-Manager testen:**
   - Game starten
   - AddOn-Tab öffnen
   - "Slowed Down Tools" sollte neue Version zeigen

---

**Happy Releasing! 🚀**
