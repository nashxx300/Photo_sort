#!/bin/zsh
# Erzeugt das Apple Help Book build/PhotoSort.help aus docs/Benutzerhandbuch.md und docs/UserGuide.en.md.
#
# hiutil-Aufruf (hiutil 2.0, geprüft mit `hiutil -h`):
#   hiutil -I corespotlight -Caf PhotoSort.cshelpindex -a de.lproj
# -I corespotlight  Index-Format für aktuelle macOS-Versionen
# -C                Index erzeugen
# -a                auch Anker (<a name>) indizieren
# -f <datei>        Ausgabedatei (bei corespotlight mit Endung .cshelpindex)
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" ]]; then
  if [[ -d "/Applications/Xcode.app/Contents/Developer" ]]; then
    export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
  else
    export DEVELOPER_DIR="$(xcode-select -p 2>/dev/null || echo /Library/Developer/CommandLineTools)"
  fi
fi

typeset -A SOURCES=(de docs/Benutzerhandbuch.md en docs/UserGuide.en.md)
HELP="build/PhotoSort.help"
VERSION=${VERSION:-$(cat VERSION 2>/dev/null || echo 0.1)}
# Zeitstempel als Build-Nummer: jede Fassung ist neu für helpd (Zwischenspeicher).
HELPBUILD=$(date +%Y%m%d%H%M%S)

# 1. Jede von der App angesteuerte Kennung muss im Handbuch existieren.
missing=0
while IFS= read -r id; do
  [[ -z "$id" || "$id" == \#* ]] && continue
  for SRC in $SOURCES; do
    if ! grep -q -F "{#$id}" "$SRC"; then
      echo "FEHLER: Hilfe-Kennung '$id' (scripts/help-anchors.txt) fehlt als {#$id} in $SRC" >&2
      missing=1
    fi
  done
done < scripts/help-anchors.txt
# 1a. Beide Sprachen haben dieselben Abschnitte in derselben Reihenfolge.
anchors() { grep -oE '\{#[a-z0-9-]+\}' "$1"; }
if ! diff <(anchors $SOURCES[de]) <(anchors $SOURCES[en]) >&2; then
  echo "FEHLER: Abschnitte in $SOURCES[de] und $SOURCES[en] unterscheiden sich" >&2
  missing=1
fi
# 1b. HelpAnchor.swift und help-anchors.txt müssen übereinstimmen, und jedes `HelpCenter.open(.fall)` im Code
#     muss einen Fall in HelpAnchor haben (sonst fehlt der Anker -> Fehler schon hier statt erst beim Übersetzen).
ANCHOR_SWIFT="Sources/PhotoSortUI/Help/HelpAnchor.swift"
swift_ids=$(grep -E '^[[:space:]]*case [a-zA-Z]+ = "' "$ANCHOR_SWIFT" | sed -E 's/.*= "([^"]+)".*/\1/')
for id in ${(f)swift_ids}; do
  if ! grep -q -x -F "$id" scripts/help-anchors.txt; then
    echo "FEHLER: HelpAnchor '$id' fehlt in scripts/help-anchors.txt" >&2
    missing=1
  fi
done
used=$(grep -rhoE 'HelpCenter\.open\(\.[a-zA-Z]+\)' Sources | sed -E 's/.*\(\.([a-zA-Z]+)\)/\1/' | sort -u)
for c in ${(f)used}; do
  if ! grep -qE "^[[:space:]]*case $c = \"" "$ANCHOR_SWIFT"; then
    echo "FEHLER: HelpCenter.open(.$c) im Code, aber kein Fall '$c' in HelpAnchor.swift" >&2
    missing=1
  fi
done
(( missing == 0 )) || exit 1

# 2. Markdown -> HTML
rm -rf "$HELP"
for lang in de en; do
  LPROJ="$HELP/Contents/Resources/$lang.lproj"
  mkdir -p "$LPROJ"
  swift scripts/md2help.swift "$SOURCES[$lang]" "$LPROJ" $lang
  pics=docs/bilder; [[ $lang == en ]] && pics=docs/bilder-en
  cp -R $pics "$LPROJ/bilder"
  for f in $(grep -hoE 'src="bilder/[^"]+"' "$LPROJ"/*.html | sed -E 's/src="(.*)"/\1/' | sort -u); do
    [[ -f "$LPROJ/$f" ]] || { echo "FEHLER: $f fehlt in $pics" >&2; exit 1; }
  done
done

# 3. Info.plist des Help Books
cat > "$HELP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleIdentifier</key><string>io.github.nashxx300.PhotoSort.help</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>Photo_sort Help</string>
  <key>CFBundlePackageType</key><string>BNDL</string>
  <key>CFBundleSignature</key><string>hbwr</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$HELPBUILD</string>
  <key>HPDBookAccessPath</key><string>index.html</string>
  <key>HPDBookIndexPath</key><string>PhotoSort.cshelpindex</string>
  <key>HPDBookTitle</key><string>Photo_sort Help</string>
  <key>HPDBookType</key><string>3</string>
</dict></plist>
PLIST

# 4. Suchindex
for lang in de en; do
  ( cd "$HELP/Contents/Resources/$lang.lproj" && hiutil -I corespotlight -Caf PhotoSort.cshelpindex -a . )
done
print -r -- '"HPDBookTitle" = "Photo_sort-Hilfe"; "CFBundleName" = "Photo_sort-Hilfe";' > "$HELP/Contents/Resources/de.lproj/InfoPlist.strings"
print -r -- '"HPDBookTitle" = "Photo_sort Help"; "CFBundleName" = "Photo_sort Help";' > "$HELP/Contents/Resources/en.lproj/InfoPlist.strings"
plutil -lint "$HELP/Contents/Info.plist" >/dev/null
echo "Help Book fertig: $HELP (Build $HELPBUILD)"
