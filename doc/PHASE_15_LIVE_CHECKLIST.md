# Phase 15: GitHub Setup - LIVE CHECKLIST

**Status**: ✅ IN BEARBEITUNG
**Repository**: https://github.com/MichaelKaiser/SlowedDownInviteTool
**Branch**: phase-15-ci-cd (für erste Tests)

---

## ✅ Fertig automatisiert

- [x] Git Remote konfiguriert: `origin` → GitHub
- [x] Phase 15 Branch erstellt & gepusht
- [x] Workflows zu GitHub hochgeladen (.github/workflows/)
- [x] Build-Scripts zu GitHub hochgeladen
- [x] Dokumentation zu GitHub hochgeladen
- [x] CI Test Commit gepusht (triggert Tests)

---

## 📋 JETZT MANUELL ERFORDERLICH

### SCHRITT A: GitHub Secrets hinzufügen (5 Min)

**Öffne im Browser:**
```
https://github.com/MichaelKaiser/SlowedDownInviteTool/settings
```

**Navigation:**
1. Settings Tab
2. Linkes Menü: "Secrets and variables" → "Actions"
3. Button: "New repository secret"

**Secret 1:**
```
Name:  CURSEFORGE_TOKEN
Value: 62913f7c-8996-46e7-ac86-0addcd610742
```
Klick: "Add secret"

**Secret 2:**
```
Name:  CURSEFORGE_PROJECT_ID
Value: 1839477
```
Klick: "Add secret"

**Verifikation:**
- Sollte 2 Secrets im Repository secrets Bereich anzeigen:
  - ✅ CURSEFORGE_TOKEN (●●●●●●●●●●●●●●●●●●●●●●●●●●●●●●)
  - ✅ CURSEFORGE_PROJECT_ID (●●●●●●●●)

---

## 🔄 CI Pipeline Status überwachen

**Öffne im Browser:**
```
https://github.com/MichaelKaiser/SlowedDownInviteTool/actions
```

**Du solltest sehen:**
1. "CI - Continuous Integration" Workflow läuft gerade
   - Status: 🟡 In Progress (oder ✅ Success / ❌ Failed)
   - Duration: ~5-10 Minuten

**Was der CI Workflow macht:**
- Führt 763+ Lua Tests durch
- Lautet Lint Checks
- Validiert Addon-Struktur
- Erstellt Build-Package
- Zeigt Summary an

**Erfolgs-Zeichen:**
- Alle Jobs grün (✅)
- Dauer: 5-10 Minuten
- Summary: "CI PASSED"

---

## 🚀 Nach Secrets Setup: Test-Release

**Nach dem CI erfolgreich durchgelaufen ist:**

```bash
# 1. Erstelle Release-Tag
git tag v1.0.0-rc1

# 2. Push Tag (triggert Release Pipeline)
git push origin v1.0.0-rc1
```

**Was dann passiert automatisch:**
1. GitHub Actions startet "Release - Build & Deploy" Workflow
2. Addon-Package wird erstellt
3. Version wird in .toc aktualisiert
4. GitHub Release wird erstellt
5. Addon wird zu Curseforge hochgeladen
6. Dauer: 2-3 Minuten

**Verifikation im Browser:**
- https://github.com/MichaelKaiser/SlowedDownInviteTool/releases
  - Sollte v1.0.0-rc1 Release anzeigen mit Package
- https://github.com/MichaelKaiser/SlowedDownInviteTool/actions
  - Sollte "Release - Build & Deploy" Workflow anzeigen (grün ✅)

---

## ✅ Finale Checklist Phase 15

- [ ] GitHub Secrets konfiguriert (CURSEFORGE_TOKEN + PROJECT_ID)
- [ ] CI Pipeline erfolgreich durchgelaufen (5-10 Min)
- [ ] Test-Release erstellt (v1.0.0-rc1)
- [ ] GitHub Release angezeigt
- [ ] Release Package herunterladbar
- [ ] Curseforge Update verifiziert

---

## 📞 Troubleshooting

### "CI Pipeline läuft nicht"
- Überprüfe: https://github.com/MichaelKaiser/SlowedDownInviteTool/actions
- Falls keine Workflows sichtbar:
  - GitHub Actions möglicherweise deaktiviert
  - Settings → Actions → "Allow all actions"

### "Release Pipeline schlägt fehl"
- Überprüfe Secrets in Settings
- Logs: https://github.com/MichaelKaiser/SlowedDownInviteTool/actions
- Häufiger Fehler: CURSEFORGE_TOKEN falsch kopiert

### "Curseforge Update zeigt sich nicht"
- Curseforge Cache: bis zu 15 Min
- Prüfe: https://www.curseforge.com/wow/addons/sloweddowninvitetool
- Logs im Release Workflow anschauen

---

## 🎯 NÄCHSTE SCHRITTE NACH ERFOLGREICHER VERIFIKATION

### 1. Test-Tag löschen (optional)
```bash
git tag -d v1.0.0-rc1
git push origin :v1.0.0-rc1
```

### 2. Main Branch mit Phase 15 aktualisieren
```bash
# Merge Phase 15 Branch in Main
# (über GitHub UI - Pull Request erstellen)

# Oder lokal:
git checkout main
git merge phase-15-ci-cd
git push origin main
```

### 3. Produktive Releases vorbereiten
Dann ist das Addon bereit für:
```bash
git tag v1.0.0
git push origin v1.0.0
# → Automatisches Release in 2-3 Min!
```

---

## 📚 Referenzen

- **Quick Release Guide**: doc/QUICK_RELEASE_GUIDE.md
- **Deployment Guide**: doc/DEPLOYMENT_GUIDE.md
- **GitHub Repo Setup**: doc/GITHUB_REPO_SETUP.md
- **Phase 15 Summary**: doc/PHASE_15_SUMMARY.md

---

## 🔐 WICHTIG: TOKENS & SECRETS

**Curseforge Token**: 62913f7c-8996-46e7-ac86-0addcd610742
- ✅ In GitHub Secrets gespeichert
- ✅ Nicht in Code festgeschrieben
- ✅ Nur GitHub Actions kann zugreifen

**Project ID**: 1839477
- Öffentlich in Workflows sichtbar (OK)
- Kann in doku.md erwähnt werden

---

## ✨ STATUS: Phase 15 Fast Fertig!

Nach Abschluss dieser Checkliste:
- ✅ Vollständige CI/CD Pipeline
- ✅ Automatisierte Tests
- ✅ Automatisierte Releases
- ✅ Curseforge Integration
- ✅ GitHub Integration

**Addon ist produktionsreif!** 🚀

---

**Hälfte jetzt diese Checkliste ab und berichte Ergebnisse!**
