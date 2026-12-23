#!/bin/zsh
# Baut Photo_sort im Release-Modus und verpackt es als build/Photo_sort.app
# SIGN_IDENTITY="Developer ID Application: …" signiert für die Weitergabe (sonst nur für diesen Mac).
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" ]]; then
  if [[ -d "/Applications/Xcode.app/Contents/Developer" ]]; then
    export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
  else
    export DEVELOPER_DIR="$(xcode-select -p 2>/dev/null || echo /Library/Developer/CommandLineTools)"
  fi
fi

swift build -c release --product Photo_sort
VERSION=${VERSION:-$(cat VERSION 2>/dev/null || echo 0.1)}
# Apple verlangt eine steigende Zahl; das Git-Kürzel steht zusätzlich in PhotoSortCommit.
BUILD=$(git rev-list --count HEAD 2>/dev/null || echo 1)
COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo unbekannt)
# SHOW_SUPPORT=true zeigt den Menüpunkt „Kaffee spendieren …“ (nur für die veröffentlichte Fassung, siehe make-release.sh).
SHOW_SUPPORT="${SHOW_SUPPORT:-false}"; [[ "$SHOW_SUPPORT" == true || "$SHOW_SUPPORT" == false ]] || { echo "SHOW_SUPPORT: true oder false" >&2; exit 1; }
# APP="build/test/Photo_sort Test.app" baut eine Testfassung neben der normalen App.
APP="${APP:-build/Photo_sort.app}"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Photo_sort "$APP/Contents/MacOS/Photo_sort"
# Debug-Symbole enthalten die Ordnerpfade des Entwicklers; das Original bleibt in .build für Absturzberichte.
strip -S -x "$APP/Contents/MacOS/Photo_sort" 2>/dev/null
# Übersetzungen; Entwicklungssprache ist Englisch, damit Macs in anderen Sprachen Englisch zeigen.
cp -R Localization/*.lproj "$APP/Contents/Resources/"
./scripts/build-help.sh
cp -R build/PhotoSort.help "$APP/Contents/Resources/PhotoSort.help"
# App-Icon aus scripts/make-icon.swift erzeugen
ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"; mkdir -p "$ICONSET"
swift scripts/make-icon.swift build/AppIcon-1024.png >/dev/null
for s in 16 32 128 256 512; do
  sips -z $s $s build/AppIcon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) build/AppIcon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Photo_sort</string>
  <key>CFBundleIdentifier</key><string>io.github.nashxx300.PhotoSort</string>
  <key>CFBundleExecutable</key><string>Photo_sort</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>PhotoSortCommit</key><string>$COMMIT</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.photography</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>de</string></array>
  <key>NSDesktopFolderUsageDescription</key><string>Photo_sort zeigt und ordnet Fotos in den Ordnern, die Sie öffnen.</string>
  <key>NSDocumentsFolderUsageDescription</key><string>Photo_sort zeigt und ordnet Fotos in den Ordnern, die Sie öffnen.</string>
  <key>NSDownloadsFolderUsageDescription</key><string>Photo_sort zeigt und ordnet Fotos in den Ordnern, die Sie öffnen.</string>
  <key>NSRemovableVolumesUsageDescription</key><string>Photo_sort liest Fotos von Speicherkarten und externen Laufwerken.</string>
  <key>NSNetworkVolumesUsageDescription</key><string>Photo_sort liest und ordnet Fotos auf Netzlaufwerken.</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 nashxx300 · MIT License</string>
  <key>PhotoSortShowSupport</key><$SHOW_SUPPORT/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"
echo "Fertig: $APP ($VERSION, Build $BUILD, $COMMIT)"
