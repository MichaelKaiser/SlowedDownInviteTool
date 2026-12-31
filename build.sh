#!/bin/bash
# Build script for Slowed Down Tools (Linux/macOS compatible)
# Erstellt ein Addon-Package für Release und Curseforge Deployment
# Der Ordner im Paket heißt weiterhin SlowedDownInviteTool, damit gespeicherte Daten erhalten bleiben.

VERSION="${1:-0.0.0}"
INCLUDE_TESTS="${2:-false}"
INCLUDE_DOCS="${3:-false}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

function print_header() {
    echo ""
    echo -e "${CYAN}============================================================${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}============================================================${NC}"
}

function print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

function print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Start
print_header "Slowed Down Tools Build Script"
echo "Version: $VERSION"
echo "Include Tests: $INCLUDE_TESTS"
echo "Include Docs: $INCLUDE_DOCS"

# Check if we're in the right directory
if [ ! -f "SlowedDownInviteTool.toc" ]; then
    print_error "SlowedDownInviteTool.toc not found. Please run from project root."
    exit 1
fi

print_success "Project root verified"

# Create build directory
print_header "Preparing Build Directory"
rm -rf build
mkdir -p build/SlowedDownInviteTool
print_success "Build directory created"

# Copy main addon files
print_header "Copying Addon Files"
for file in "SlowedDownInviteTool.toc" "main.lua" "README.md" "CHANGELOG.md"; do
    if [ -f "$file" ]; then
        cp "$file" "build/SlowedDownInviteTool/"
        print_success "Copied: $file"
    else
        echo -e "${YELLOW}⚠️  Skipped (not found): $file${NC}"
    fi
done

# Copy source directory
if [ -d "src" ]; then
    cp -r "src" "build/SlowedDownInviteTool/"
    print_success "Copied: src/ directory"
else
    print_error "src/ directory not found"
    exit 1
fi

# Bundled libraries and game-ready textures (the source PNGs are not loadable by WoW)
cp -r libs "build/SlowedDownInviteTool/"
mkdir -p build/SlowedDownInviteTool/assets
cp assets/*.tga build/SlowedDownInviteTool/assets/
cp -r assets/fonts build/SlowedDownInviteTool/assets/
print_success "Copied: libs/, assets/*.tga and assets/fonts/"

# Optional: Copy tests
if [ "$INCLUDE_TESTS" = "true" ] && [ -d "tests" ]; then
    cp -r "tests" "build/SlowedDownInviteTool/"
    print_success "Copied: tests/ directory"
fi

# Optional: Copy documentation
if [ "$INCLUDE_DOCS" = "true" ] && [ -d "doc" ]; then
    cp -r "doc" "build/SlowedDownInviteTool/"
    print_success "Copied: doc/ directory"
fi

# Update version in .toc file if specified
if [ "$VERSION" != "0.0.0" ]; then
    print_header "Updating Version"
    TOC_PATH="build/SlowedDownInviteTool/SlowedDownInviteTool.toc"
    sed -i.bak "s/## Version: .*/## Version: $VERSION/" "$TOC_PATH"
    rm -f "$TOC_PATH.bak"
    print_success "Version updated to: $VERSION"
fi

# Validate structure
print_header "Validating Structure"
# Everything the TOC lists must be in the package, plus the files the code and the libraries load
required_files="$(grep -v '^#' SlowedDownInviteTool.toc | tr -d '\r' | grep .)
SlowedDownInviteTool.toc libs/LibStub/LibStub.lua assets/addon_icon.tga assets/minimap_icon.tga
assets/role_tank.tga assets/role_heal.tga assets/role_dps.tga
assets/alert_warning.tga assets/alert_stop.tga assets/alert_question.tga
assets/alert_info.tga assets/alert_badge.tga
assets/fonts/OldStandard-Regular.ttf assets/fonts/OldStandard-Bold.ttf
assets/fonts/OldStandard-Italic.ttf assets/fonts/UnifrakturMaguntia-Book.ttf"
for file in $required_files; do
    if [ ! -e "build/SlowedDownInviteTool/$file" ]; then
        print_error "Missing required file: $file"
        exit 1
    fi
done
print_success "Found all required files"

# Count files
print_header "Build Statistics"
file_count=$(find "build/SlowedDownInviteTool" -type f | wc -l)
echo "Total files: $file_count"

total_size=$(du -sh "build/SlowedDownInviteTool" | cut -f1)
echo "Total size: $total_size"

# Create zip file
print_header "Creating Package"
if [ "$VERSION" != "0.0.0" ]; then
    ZIP_NAME="SlowedDownTools-$VERSION.zip"
else
    ZIP_NAME="SlowedDownTools.zip"
fi

ZIP_PATH="build/$ZIP_NAME"

# Remove existing zip if present
rm -f "$ZIP_PATH"

# Create zip
cd build
zip -qr "$ZIP_NAME" SlowedDownInviteTool/
cd ..

if [ -f "$ZIP_PATH" ]; then
    zip_size=$(du -h "$ZIP_PATH" | cut -f1)
    print_success "Package created: $ZIP_NAME ($zip_size)"
else
    print_error "Failed to create zip file"
    exit 1
fi

# Create release notes
print_header "Creating Release Notes"
NOTES_PATH="build/RELEASE_NOTES.txt"
cat > "$NOTES_PATH" << EOF
Slowed Down Tools $VERSION
==============================

Release Date: $(date +%Y-%m-%d)
Package: $ZIP_NAME

Installation:
1. Extract to: World of Warcraft/_retail_/Interface/AddOns/ (folder SlowedDownInviteTool)
2. Restart World of Warcraft
3. Enable addon if needed
4. Use command: /sdtools

For more information, see README.md

Build Details:
- Total Files: $file_count
- Package Size: $zip_size
- Included Tests: $INCLUDE_TESTS
- Included Docs: $INCLUDE_DOCS
EOF

print_success "Release notes created"

# Summary
print_header "Build Complete! 🎉"
echo ""
echo -e "${GREEN}Package: $ZIP_PATH${NC}"
echo -e "${GREEN}Size: $zip_size${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Upload to Curseforge or GitHub Releases"
echo "2. Create git tag: git tag v$VERSION"
echo "3. Push tag: git push origin v$VERSION"
