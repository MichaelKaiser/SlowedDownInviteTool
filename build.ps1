#!/usr/bin/env pwsh
# Build script for Slowed Down Tools
# Erstellt ein Addon-Package für Release und Curseforge Deployment
# Der Ordner im Paket heißt weiterhin SlowedDownInviteTool, damit gespeicherte Daten erhalten bleiben.

param(
    [string]$Version = "0.0.0",
    [switch]$IncludeTests = $false,
    [switch]$IncludeDocs = $false
)

function Write-Header {
    param([string]$Message)
    Write-Host ""
    Write-Host "=" * 60 -ForegroundColor Cyan
    Write-Host $Message -ForegroundColor Cyan
    Write-Host "=" * 60 -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-Error {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

# Start
Write-Header "Slowed Down Tools Build Script"
Write-Host "Version: $Version" -ForegroundColor Yellow
Write-Host "Include Tests: $IncludeTests" -ForegroundColor Yellow
Write-Host "Include Docs: $IncludeDocs" -ForegroundColor Yellow

# Check if we're in the right directory
if (-not (Test-Path "SlowedDownInviteTool.toc")) {
    Write-Error "SlowedDownInviteTool.toc not found. Please run from project root."
    exit 1
}

Write-Success "Project root verified"

# Create build directory
Write-Header "Preparing Build Directory"
if (Test-Path "build") {
    Remove-Item -Recurse -Force "build" -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Path "build/SlowedDownInviteTool" -Force | Out-Null
Write-Success "Build directory created"

# Copy main addon files
Write-Header "Copying Addon Files"
$filesToCopy = @(
    "SlowedDownInviteTool.toc",
    "main.lua",
    "README.md",
    "CHANGELOG.md"
)

foreach ($file in $filesToCopy) {
    if (Test-Path $file) {
        Copy-Item -Path $file -Destination "build/SlowedDownInviteTool/"
        Write-Success "Copied: $file"
    } else {
        Write-Host "⚠️  Skipped (not found): $file" -ForegroundColor Yellow
    }
}

# Copy source directory
if (Test-Path "src") {
    Copy-Item -Recurse -Path "src" -Destination "build/SlowedDownInviteTool/"
    Write-Success "Copied: src/ directory"
} else {
    Write-Error "src/ directory not found"
    exit 1
}

# Bundled libraries and game-ready textures (the source PNGs are not loadable by WoW)
Copy-Item -Recurse -Path "libs" -Destination "build/SlowedDownInviteTool/"
New-Item -ItemType Directory -Path "build/SlowedDownInviteTool/assets" -Force | Out-Null
Copy-Item -Path "assets/*.tga" -Destination "build/SlowedDownInviteTool/assets/"
Copy-Item -Recurse -Path "assets/fonts" -Destination "build/SlowedDownInviteTool/assets/"
Write-Success "Copied: libs/, assets/*.tga and assets/fonts/"

# Optional: Copy tests
if ($IncludeTests -and (Test-Path "tests")) {
    Copy-Item -Recurse -Path "tests" -Destination "build/SlowedDownInviteTool/"
    Write-Success "Copied: tests/ directory"
}

# Optional: Copy documentation
if ($IncludeDocs -and (Test-Path "doc")) {
    Copy-Item -Recurse -Path "doc" -Destination "build/SlowedDownInviteTool/"
    Write-Success "Copied: doc/ directory"
}

# Update version in .toc file if specified
if ($Version -ne "0.0.0") {
    Write-Header "Updating Version"
    $tocPath = "build/SlowedDownInviteTool/SlowedDownInviteTool.toc"
    $content = Get-Content $tocPath -Raw
    $content = $content -replace '## Version: .*', "## Version: $Version"
    Set-Content -Path $tocPath -Value $content
    Write-Success "Version updated to: $Version"
}

# Validate structure
Write-Header "Validating Structure"
# Everything the TOC lists must be in the package, plus the files the code and the libraries load
$requiredFiles = @(Get-Content "SlowedDownInviteTool.toc" | Where-Object { $_ -match '\S' -and $_ -notmatch '^#' }) + @(
    "SlowedDownInviteTool.toc",
    "libs/LibStub/LibStub.lua",
    "assets/addon_icon.tga",
    "assets/minimap_icon.tga",
    "assets/role_tank.tga",
    "assets/role_heal.tga",
    "assets/role_dps.tga",
    "assets/alert_warning.tga",
    "assets/alert_stop.tga",
    "assets/alert_question.tga",
    "assets/alert_info.tga",
    "assets/alert_badge.tga",
    "assets/fonts/OldStandard-Regular.ttf",
    "assets/fonts/OldStandard-Bold.ttf",
    "assets/fonts/OldStandard-Italic.ttf",
    "assets/fonts/UnifrakturMaguntia-Book.ttf"
)

foreach ($file in $requiredFiles) {
    if (-not (Test-Path "build/SlowedDownInviteTool/$($file.Trim())")) {
        Write-Error "Missing required file: $file"
        exit 1
    }
}
Write-Success "Found all $($requiredFiles.Count) required files"

# Count files
Write-Header "Build Statistics"
$sourceFiles = Get-ChildItem -Path "build/SlowedDownInviteTool" -Recurse -File | Measure-Object
Write-Host "Total files: $($sourceFiles.Count)" -ForegroundColor Yellow

$sourceSize = (Get-ChildItem -Path "build/SlowedDownInviteTool" -Recurse -File | Measure-Object -Property Length -Sum).Sum / 1KB
Write-Host "Total size: $([Math]::Round($sourceSize, 2)) KB" -ForegroundColor Yellow

# Create zip file
Write-Header "Creating Package"
$zipName = if ($Version -ne "0.0.0") { "SlowedDownTools-$Version.zip" } else { "SlowedDownTools.zip" }
$zipPath = "build/$zipName"

# Remove existing zip if present
if (Test-Path $zipPath) {
    Remove-Item $zipPath -Force
}

# Create zip using PowerShell's built-in compression. The last argument keeps the addon folder in
# the archive; .NET resolves relative paths against the process directory, so pass full paths.
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory(
    (Join-Path $PWD "build/SlowedDownInviteTool"), (Join-Path $PWD $zipPath),
    [System.IO.Compression.CompressionLevel]::Optimal, $true)

if (Test-Path $zipPath) {
    $zipSize = (Get-Item $zipPath).Length / 1KB
    Write-Success "Package created: $zipName ($([Math]::Round($zipSize, 2)) KB)"
} else {
    Write-Error "Failed to create zip file"
    exit 1
}

# Create release notes
Write-Header "Creating Release Notes"
$notesPath = "build/RELEASE_NOTES.txt"
$notes = @"
Slowed Down Tools $Version
==============================

Release Date: $(Get-Date -Format 'yyyy-MM-dd')
Package: $zipName

Installation:
1. Extract to: World of Warcraft/_retail_/Interface/AddOns/ (folder SlowedDownInviteTool)
2. Restart World of Warcraft
3. Enable addon if needed
4. Use command: /sdtools

For more information, see README.md

Build Details:
- Total Files: $($sourceFiles.Count)
- Package Size: $([Math]::Round($zipSize, 2)) KB
- Included Tests: $IncludeTests
- Included Docs: $IncludeDocs
"@

Set-Content -Path $notesPath -Value $notes
Write-Success "Release notes created"

# Summary
Write-Header "Build Complete! 🎉"
Write-Host ""
Write-Host "Package: $zipPath" -ForegroundColor Green
Write-Host "Size: $([Math]::Round($zipSize, 2)) KB" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Upload to Curseforge or GitHub Releases"
Write-Host "2. Create git tag: git tag v$Version"
Write-Host "3. Push tag: git push origin v$Version"
