# GitHub Secrets Setup - Anleitung

Diese Anleitung erklärt, wie man die erforderlichen GitHub Secrets für die automatisierte Curseforge-Veröffentlichung einrichtet.

## Voraussetzungen

- GitHub Repository mit Admin-Zugriff
- Curseforge Credentials:
  - **Project ID**: 1839477
  - **API Token**: 62913f7c-8996-46e7-ac86-0addcd610742

## Schritt 1: GitHub Repository öffnen

1. Gehe zu: https://github.com/[dein-username]/SlowedDownInviteTool
2. Klicke auf **Settings** (Zahnradsymbol oben rechts)

## Schritt 2: Secrets-Bereich öffnen

1. Im linken Menü wähle: **Secrets and variables** → **Actions**
2. Du sieht den Button **New repository secret** (grün)

## Schritt 3: Ersten Secret hinzufügen (CURSEFORGE_TOKEN)

1. Klicke auf **New repository secret**
2. Fülle folgendes aus:
   ```
   Name: CURSEFORGE_TOKEN
   Secret: 62913f7c-8996-46e7-ac86-0addcd610742
   ```
3. Klicke auf **Add secret**

## Schritt 4: Zweiten Secret hinzufügen (CURSEFORGE_PROJECT_ID)

1. Klicke erneut auf **New repository secret**
2. Fülle folgendes aus:
   ```
   Name: CURSEFORGE_PROJECT_ID
   Secret: 1839477
   ```
3. Klicke auf **Add secret**

## Verification

Nach dem Hinzufügen sollten beide Secrets im Bereich "Repository secrets" angezeigt werden:
- ✅ CURSEFORGE_TOKEN (●●●●●●●●●●●●●●●●●●●●●●●●●●●●●●)
- ✅ CURSEFORGE_PROJECT_ID (●●●●●●●●)

Die Secrets sind nun für GitHub Actions verfügbar!

## Workflow-Verwendung

Die Workflows greifen auf diese Secrets automatisch zu:

```yaml
# In release.yml:
env:
  CURSEFORGE_TOKEN: ${{ secrets.CURSEFORGE_TOKEN }}
  CURSEFORGE_PROJECT_ID: ${{ secrets.CURSEFORGE_PROJECT_ID }}
```

## Sicherheitshinweise

⚠️ **WICHTIG**:
- Secrets sind von außen nicht einsehbar (auch nicht in Logs)
- Nur GitHub Actions können darauf zugreifen
- Wenn der Token compromised ist, kann er in Curseforge regeneriert werden
- Niemals Secrets in Code oder Dokumentation festschreiben

## Troubleshooting

### Secret funktioniert nicht

**Problem**: Workflow schlägt bei Curseforge-Upload fehl

**Lösung**:
1. Überprüfe, dass beide Secrets vorhanden sind
2. Starte einen manuellen Workflow-Run
3. Schau die Logs an: **Actions** → Workflow → **Run logs**

### Token aktualisieren

Falls der Token wechseln muss:

1. Gehe zu **Settings** → **Secrets and variables** → **Actions**
2. Klicke neben CURSEFORGE_TOKEN auf **...** (Menü)
3. Wähle **Update secret**
4. Gib den neuen Token ein und speichern

## Nächster Schritt

Nach dem Einrichten der Secrets:

1. Erstelle einen Git Tag (z.B. `v1.0.0`)
2. Push den Tag zu GitHub
3. GitHub Actions startet automatisch den Release-Workflow
4. Prüfe den **Actions** Tab um den Fortschritt zu sehen

Beispiel:
```bash
git tag v1.0.0
git push origin v1.0.0
```

## Weitere Ressourcen

- [GitHub Secrets Dokumentation](https://docs.github.com/en/actions/security-guides/using-secrets-in-github-actions)
- [Curseforge API Dokumentation](https://support.curseforge.com/en/articles/4432223)
