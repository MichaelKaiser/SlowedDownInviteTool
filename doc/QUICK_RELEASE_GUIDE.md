# Quick Reference: GitHub Release Process

**Schnelle Übersicht für automatisierte Releases nach Phase 15**

## 🚀 Release in 3 Schritten

```bash
# 1. Erstelle einen Git Tag (Semantic Versioning)
git tag v1.0.0

# 2. Push den Tag (triggert GitHub Actions)
git push origin v1.0.0

# 3. Fertig! 
#    → GitHub Actions lädt automatisch zu Curseforge
#    → Addon ist in 2-3 Minuten live
```

## 📋 Was passiert automatisch?

Nach `git push origin v1.0.0`:

1. ✅ GitHub erkennt Tag
2. ✅ release.yml Workflow startet
3. ✅ Addon-Package wird erstellt
4. ✅ Version wird in .toc File aktualisiert
5. ✅ GitHub Release wird erstellt
6. ✅ Package wird zu Curseforge uploaded
7. ✅ Addon ist live

**Dauer: 2-3 Minuten**

## 🔍 Status überwachen

```bash
# GitHub Actions öffnen
# https://github.com/[dein-username]/SlowedDownInviteTool/actions

# Oder über Terminal (falls git hub CLI installiert):
# gh run list --workflow=release.yml
```

## 📝 Versioning Schema

```
v1.0.0  = Erste Hauptversion
v1.0.1  = Bugfix (Patch erhöht)
v1.1.0  = Neue Features (Minor erhöht)
v2.0.0  = Breaking Changes (Major erhöht)
```

## ⚠️ Vorsicht

```bash
# FALSCH - würde keine Release triggern:
git tag 1.0.0           # Fehlt "v" Präfix
git tag v1.0            # Fehlt Patch-Version
git tag version-1.0.0   # Falsches Format

# RICHTIG - triggert Release:
git tag v1.0.0
git tag v1.0.1
git tag v2.0.0
```

## ❌ Tag löschen (falls nötig)

```bash
# Lokal löschen
git tag -d v1.0.0

# Remote löschen
git push origin :v1.0.0
```

## 🧪 Test-Release

Bevor produktive Releases durchführst, teste die Pipeline:

```bash
# Test-Tag erstellen
git tag v1.0.0-rc1

# Pushen und testen
git push origin v1.0.0-rc1

# Logs überprüfen → GitHub Actions
# Falls erfolgreich: GitHub Release anschauen
# Falls erfolgreich: Curseforge prüfen

# Nach Test: Tag wieder löschen
git tag -d v1.0.0-rc1
git push origin :v1.0.0-rc1
```

## 📊 Checklist vor Release

- [ ] Alle Commits auf main
- [ ] Tests lokal durchgeführt
- [ ] Version in Changelog aktualisiert
- [ ] Keine Breaking Changes ohne Major Version Bump
- [ ] GitHub Secrets konfiguriert (einmalig)

## 🆘 Troubleshooting

### "Release schlägt fehl"
→ Logs im GitHub Actions Tab anschauen

### "Curseforge Upload fehlgeschlagen"
→ Token korrekt? (Prüfe GitHub Secrets)

### "Falsche Version im .toc File"
→ Workflow aktualisiert automatisch, nächster Release behebt es

## 📚 Weitere Infos

- [Vollständiger Deployment Guide](DEPLOYMENT_GUIDE.md)
- [GitHub Repository Setup](GITHUB_REPO_SETUP.md)
- [Secrets Konfiguration](GITHUB_SECRETS_SETUP.md)

---

**Die Automatisierung spart ~1 Stunde Zeit pro Release!** ⏱️
