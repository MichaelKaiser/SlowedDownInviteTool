# GitHub Secrets Setup - VISUELLER GUIDE

Schritt-für-Schritt Anleitung zum Hinzufügen der GitHub Secrets.

## 🎯 Ziel: 2 Secrets hinzufügen

- CURSEFORGE_TOKEN
- CURSEFORGE_PROJECT_ID

---

## SCHRITT 1: Settings öffnen

**URL in Browser:**
```
https://github.com/MichaelKaiser/SlowedDownInviteTool/settings
```

Du solltest folgende Seite sehen:
```
MichaelKaiser / SlowedDownInviteTool
├─ General
├─ Access
├─ Code security and analysis
├─ Secrets and variables  ← HIER KLICKEN!
├─ Actions
└─ ...
```

---

## SCHRITT 2: "Secrets and variables" öffnen

**Linkes Menü:**
Klicke auf: **Secrets and variables**

Du siehst Submenu:
```
├─ Actions  ← HIER KLICKEN!
├─ Dependabot
└─ Codespaces
```

**Klicke: Actions**

---

## SCHRITT 3: Aktuelle Secrets anschauen

Oben solltest du einen grünen Button sehen:
```
[+ New repository secret]
```

Eventuell schon existierende Secrets:
```
GITHUB_TOKEN (●●●●●●●●) - Standard
```

---

## SCHRITT 4: Secret #1 - CURSEFORGE_TOKEN

**Klicke:** "New repository secret"

**Formular:**

```
Name: *
[CURSEFORGE_TOKEN____________]

Secret: *
[62913f7c-8996-46e7-ac86-0addcd610742________________]
```

**Wichtig:**
- **Name genau schreiben:** `CURSEFORGE_TOKEN` (Großbuchstaben, kein Unterschied bei Copy-Paste)
- **Secret kopieren:** `62913f7c-8996-46e7-ac86-0addcd610742`
- **Nichts verändern!**

**Klick:** [Add secret]

Du siehst Bestätigung:
```
✅ Secret created
```

---

## SCHRITT 5: Secret #2 - CURSEFORGE_PROJECT_ID

**Klicke wieder:** "New repository secret"

**Formular:**

```
Name: *
[CURSEFORGE_PROJECT_ID____________]

Secret: *
[1839477_________________]
```

**Wichtig:**
- **Name genau schreiben:** `CURSEFORGE_PROJECT_ID` (Großbuchstaben)
- **Secret:** `1839477` (nur Zahlen!)
- Keine Leerzeichen!

**Klick:** [Add secret]

Du siehst Bestätigung:
```
✅ Secret created
```

---

## SCHRITT 6: Verifikation

Oben auf der "Actions secrets" Seite sollte jetzt stehen:

```
Repository secrets

CURSEFORGE_PROJECT_ID
Updated less than a minute ago    [🔄]

CURSEFORGE_TOKEN
Updated less than a minute ago    [🔄]
```

**Perfekt! Beide Secrets sind installiert!** ✅

---

## 🎯 Nächster Schritt: CI Pipeline überprüfen

Nach dem Hinzufügen der Secrets:

**URL:**
```
https://github.com/MichaelKaiser/SlowedDownInviteTool/actions
```

Du solltest sehen:
```
Workflows

🟡 CI - Continuous Integration
   test-ci.txt commit... started X minutes ago

Workflow runs

test: CI pipeline verification
Phase-15-CI-CD  •  less than a minute ago
```

**Klicke** auf den laufenden Workflow um Logs zu sehen.

---

## ✅ Fertig!

Nach erfolgreicher Verifikation:
1. ✅ GitHub Secrets konfiguriert
2. ✅ CI Pipeline lädt Secrets
3. ✅ Release-Pipeline kann Curseforge nutzen
4. ✅ Automatische Releases aktiviert

---

## ⚠️ Häufige Fehler

### "Secret not found"
❌ FALSCH: `curseforge_token` (Kleinbuchstaben)
✅ RICHTIG: `CURSEFORGE_TOKEN` (Großbuchstaben)

### "Invalid token"
❌ FALSCH: `62913f7c-8996-46e7-ac86` (Unvollständig)
✅ RICHTIG: `62913f7c-8996-46e7-ac86-0addcd610742` (Komplett)

### "Secret löschen/ändern"
1. Klick auf Secret
2. Oben rechts: [Delete]
3. Bestätige: "I understand..."
4. Neuanlage mit korrektem Wert

---

## 🔐 SICHERHEIT

✅ Secrets sind verschlüsselt
✅ Nicht sichtbar in Logs
✅ Nicht im Git Repository
✅ Nur GitHub Actions kann zugreifen

**Niemals**:
- ❌ Token in Code schreiben
- ❌ Token in Dokumentation einfügen
- ❌ Token im Commit Message einfügen

---

**Wenn alles fertig: CI Pipeline sollte in 5-10 Minuten durchlaufen!** ✅
