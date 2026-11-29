# 🚀 Quick Reference: Release Process

## Nächstes Release - Schritt für Schritt

### ✅ Vorbereitung (vor Release)
- [ ] Feature-Branch erstellt & gepusht
- [ ] PR zu main erstellt
- [ ] CI Checks alle ✅ grün
- [ ] Code reviewd & approved
- [ ] PR zu main gemergt
- [ ] `git pull origin main` - Local aktuell

### 🏷️ Release durchführen (3 Minuten)

```powershell
# Ein Befehl - das ist alles!
.\release-helper.ps1 -Version v1.1.0
```

**Das Skript macht automatisch:**
1. ✅ Prüft Voraussetzungen
2. ✅ Erstellt Tag
3. ✅ Pusht zu GitHub
4. ✅ Startet GitHub Actions

### 🤖 Nach dem Release (Automatisch!)

| Schritt | Zeit | Status |
|---------|------|--------|
| Build & Test | 2 min | ✅ Automatisch |
| GitHub Release | 1 min | ✅ Automatisch |
| CurseForge Deploy | 2-3 min | ✅ Automatisch |

**Total:** ~5-10 Minuten bis CurseForge Update verfügbar

---

## 🧪 Test-Modus (Sicher!)

Vor echtem Release können Sie testen:

```powershell
# Test ohne zu pushen
.\release-helper.ps1 -Version v1.1.0 -Test
```

---

## 📝 Wichtig: Version Format

**Semantic Versioning!**

```
✅ Richtig:   v1.0.0, v1.1.0, v1.0.1, v2.0.0
❌ Falsch:    1.0.0, v1.0, 1.0.0-beta, release-v1
```

---

## 🔗 Wichtige Links

| Was | Link |
|-----|------|
| Repository | https://github.com/MichaelKaiser/SlowedDownInviteTool |
| GitHub Actions | https://github.com/MichaelKaiser/SlowedDownInviteTool/actions |
| Releases | https://github.com/MichaelKaiser/SlowedDownInviteTool/releases |
| CurseForge Addon | https://www.curseforge.com/wow/addons/sloweddowninvitetool |

---

## ⚠️ Häufige Probleme

| Problem | Lösung |
|---------|--------|
| "Version format ungültig" | Nutze v1.0.0 Format, nicht v1.0 oder 1.0.0 |
| "Nicht auf main branch" | `git checkout main && git pull origin main` |
| "Uncommitted changes" | `git status` und `git commit` oder `git stash` |
| "CurseForge Upload failed" | Token gecheck? Regeneriere auf https://www.curseforge.com/account/api-tokens |
| "Actions startet nicht" | Tag-Format korrekt? Prüfe https://github.com/MichaelKaiser/SlowedDownInviteTool/actions |

---

## 📞 Weitere Hilfe

```powershell
# Hilfe für release-helper
.\release-helper.ps1 -Help

# Vollständige Dokumentation
# Siehe: RELEASE_WORKFLOW.md
```

---

**Das ist alles, was Sie wissen müssen!** 🎉

Mehr Details: `RELEASE_WORKFLOW.md`
