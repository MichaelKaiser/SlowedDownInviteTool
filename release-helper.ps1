#!/usr/bin/env pwsh
# Release Helper - Vereinfachte Release-Workflow für SlowedDownInviteTool

param(
    [string]$Version = "",
    [switch]$Test = $false,
    [switch]$Help = $false
)

function Show-Help {
    Write-Host @"
📦 SlowedDownInviteTool Release Helper

USAGE:
  .\release-helper.ps1 -Version v1.1.0
  .\release-helper.ps1 -Version v1.1.0 -Test

OPTIONS:
  -Version    Version to release (e.g., v1.1.0, v2.0.0)
  -Test       Test-Modus: Alles prüfen aber nichts pushen
  -Help       Diese Hilfe anzeigen

BEISPIELE:
  # Normale Release
  .\release-helper.ps1 -Version v1.1.0

  # Test-Modus (sicher!)
  .\release-helper.ps1 -Version v1.1.0 -Test

WORKFLOW:
  1. Feature-Branch → PR → Merge zu main
  2. `.\release-helper.ps1 -Version v1.1.0`
  3. ✅ GitHub Actions übernimmt
  4. 🚀 CurseForge Deploy

"@
}

function Test-Version {
    param([string]$Ver)
    
    if ($Ver -notmatch '^v\d+\.\d+\.\d+$') {
        Write-Host "❌ Invalid version format: $Ver" -ForegroundColor Red
        Write-Host "✅ Correct format: v1.0.0, v1.1.0, v2.0.0, etc." -ForegroundColor Green
        return $false
    }
    return $true
}

function Check-Prerequisites {
    Write-Host "🔍 Prüfe Voraussetzungen..." -ForegroundColor Cyan
    
    # Git installiert?
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host "❌ Git nicht gefunden!" -ForegroundColor Red
        return $false
    }
    Write-Host "✅ Git" -ForegroundColor Green
    
    # In Repository?
    if (-not (Test-Path .git)) {
        Write-Host "❌ Nicht im Git-Repository!" -ForegroundColor Red
        return $false
    }
    Write-Host "✅ Im Git-Repository" -ForegroundColor Green
    
    # On main branch?
    $branch = & git rev-parse --abbrev-ref HEAD
    if ($branch -ne "main") {
        Write-Host "❌ Nicht auf 'main' Branch (aktuell: $branch)" -ForegroundColor Red
        Write-Host "   Führe aus: git checkout main && git pull origin main" -ForegroundColor Yellow
        return $false
    }
    Write-Host "✅ Auf 'main' Branch" -ForegroundColor Green
    
    # Working directory clean?
    $status = & git status --porcelain
    if ($status) {
        Write-Host "❌ Uncommitted changes vorhanden!" -ForegroundColor Red
        Write-Host $status -ForegroundColor Yellow
        Write-Host "   Führe aus: git status" -ForegroundColor Yellow
        return $false
    }
    Write-Host "✅ Keine ungespeicherten Änderungen" -ForegroundColor Green
    
    # Main is up-to-date?
    & git fetch origin main --quiet
    $local = & git rev-parse main
    $remote = & git rev-parse origin/main
    if ($local -ne $remote) {
        Write-Host "⚠️  Local main ist nicht up-to-date mit remote" -ForegroundColor Yellow
        Write-Host "   Führe aus: git pull origin main" -ForegroundColor Yellow
        return $false
    }
    Write-Host "✅ Local main ist up-to-date" -ForegroundColor Green
    
    return $true
}

function Create-Release-Tag {
    param([string]$Ver)
    
    Write-Host ""
    Write-Host "📝 Release-Tag wird erstellt..." -ForegroundColor Cyan
    
    # Extrahiere reine Version (ohne 'v')
    $pureVer = $Ver.Substring(1)
    
    # Tag-Message
    $tagMessage = @"
Release $Ver - SlowedDownInviteTool

For detailed changes, see:
https://github.com/MichaelKaiser/SlowedDownInviteTool/blob/main/CHANGELOG.md

GitHub Release: https://github.com/MichaelKaiser/SlowedDownInviteTool/releases/tag/$Ver
CurseForge: https://www.curseforge.com/wow/addons/sloweddowninvitetool

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>
"@
    
    # Erstelle annotated Tag
    & git tag -a $Ver -m $tagMessage
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Tag $Ver erstellt" -ForegroundColor Green
        return $true
    } else {
        Write-Host "❌ Tag-Erstellung fehlgeschlagen" -ForegroundColor Red
        return $false
    }
}

function Push-Release-Tag {
    param([string]$Ver)
    
    Write-Host ""
    Write-Host "🚀 Push Tag zu origin..." -ForegroundColor Cyan
    
    if ($Test) {
        Write-Host "⏭️  Test-Modus: Push übersprungen" -ForegroundColor Yellow
        Write-Host "   Befehl: git push origin $Ver" -ForegroundColor Gray
        return $true
    }
    
    & git push origin $Ver
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Tag gepusht" -ForegroundColor Green
        return $true
    } else {
        Write-Host "❌ Push fehlgeschlagen" -ForegroundColor Red
        return $false
    }
}

function Show-Next-Steps {
    param([string]$Ver)
    
    Write-Host ""
    Write-Host "════════════════════════════════════════════" -ForegroundColor Green
    Write-Host "✅ RELEASE $Ver VORBEREITET!" -ForegroundColor Green
    Write-Host "════════════════════════════════════════════" -ForegroundColor Green
    Write-Host ""
    Write-Host "🤖 GitHub Actions startet jetzt automatisch:" -ForegroundColor Yellow
    Write-Host "   1. Build & Validierung" -ForegroundColor Gray
    Write-Host "   2. GitHub Release erstellen" -ForegroundColor Gray
    Write-Host "   3. CurseForge Upload" -ForegroundColor Gray
    Write-Host ""
    Write-Host "📊 Status prüfen:" -ForegroundColor Cyan
    Write-Host "   👉 https://github.com/MichaelKaiser/SlowedDownInviteTool/actions" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "🎉 In ~5 Minuten verfügbar auf:" -ForegroundColor Green
    Write-Host "   👉 https://www.curseforge.com/wow/addons/sloweddowninvitetool" -ForegroundColor Green
    Write-Host ""
}

# Main

if ($Help) {
    Show-Help
    exit 0
}

if (-not $Version) {
    Write-Host "❌ Version erforderlich!" -ForegroundColor Red
    Write-Host "   Beispiel: .\release-helper.ps1 -Version v1.1.0" -ForegroundColor Yellow
    Show-Help
    exit 1
}

if (-not (Test-Version $Version)) {
    exit 1
}

if (-not (Check-Prerequisites)) {
    exit 1
}

if (-not (Create-Release-Tag $Version)) {
    exit 1
}

if (-not (Push-Release-Tag $Version)) {
    # Cleanup: Lösche lokalen Tag wenn Push fehlschlägt
    & git tag -d $Version
    exit 1
}

Show-Next-Steps $Version

Write-Host "✅ Fertig! Release-Prozess gestartet." -ForegroundColor Green
