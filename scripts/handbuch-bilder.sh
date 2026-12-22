#!/bin/zsh
# Nimmt die Bildschirmfotos des Handbuchs neu auf (docs/bilder). Dabei öffnen sich kurz Testfenster.
# Voraussetzung: Das Terminal darf den Bildschirm aufnehmen (Systemeinstellungen → Datenschutz & Sicherheit).
# Aufruf: scripts/handbuch-bilder.sh [de|en] [Ausgabeordner]; Englisch landet in docs/bilder-en.
# Eigener, leerer Benutzerordner: weder Sammlungen noch Einstellungen oder Namen des Benutzers kommen ins Bild.
set -euo pipefail
cd "$(dirname "$0")/.."
SPRACHE="${1:-de}"
[[ "$SPRACHE" == de || "$SPRACHE" == en ]] || { echo "Sprache: de oder en" >&2; exit 2; }
OUT="${2:-$PWD/docs/bilder}"
[[ "$SPRACHE" == en && -z "${2:-}" ]] && OUT="$PWD/docs/bilder-en"
WORK=$(mktemp -d /tmp/handbuch-bilder.XXXXXX)
trap 'rm -rf "$WORK" "/tmp/Beispielfotos/Madeira 2026"; rmdir /tmp/Beispielfotos 2>/dev/null || true' EXIT
mkdir -p "$OUT" "$WORK/Library/Preferences"
swift build --build-tests
# Texte sucht macOS im Hauptprogramm. Darum läuft xctest als Kopie in einer App-Hülle mit unseren Übersetzungen.
RUNNER="$WORK/Runner.app/Contents"
mkdir -p "$RUNNER/MacOS" "$RUNNER/Resources"
XCTEST=$(xcrun -f xctest)
cp "$XCTEST" "$RUNNER/MacOS/xctest"
cp -R Localization/*.lproj "$RUNNER/Resources/"
plutil -create xml1 "$RUNNER/Info.plist"
plutil -insert CFBundleIdentifier -string io.github.nashxx300.PhotoSort.Handbuch "$RUNNER/Info.plist"
plutil -insert CFBundleExecutable -string xctest "$RUNNER/Info.plist"
plutil -insert CFBundlePackageType -string APPL "$RUNNER/Info.plist"
plutil -insert CFBundleDevelopmentRegion -string en "$RUNNER/Info.plist"
codesign --force --sign - "$WORK/Runner.app"
PLATFORM="$(xcrun --sdk macosx --show-sdk-platform-path)/Developer"
[[ "$SPRACHE" == en ]] && REGION=en_GB || REGION=de_AT
HANDBUCH_BILDER="$OUT" CFFIXED_USER_HOME="$WORK" \
  DYLD_FRAMEWORK_PATH="$PLATFORM/Library/Frameworks:$PLATFORM/Library/PrivateFrameworks:${XCTEST:h:h}/Library/Frameworks:${XCTEST:h:h}/Library/PrivateFrameworks:${XCTEST:h:h:h}/SharedFrameworks" \
  DYLD_LIBRARY_PATH="$PLATFORM/usr/lib" \
  "$RUNNER/MacOS/xctest" -AppleLanguages "($SPRACHE)" -AppleLocale "$REGION" \
  -XCTest PhotoSortUITests.HandbuchBilder .build/debug/PhotoSortUITests.xctest
ls -lh "$OUT"
