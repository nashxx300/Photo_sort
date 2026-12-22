#!/bin/zsh
# Prüft, ob jeder Text der Oberfläche übersetzt ist (Localization/en.lproj) und ob Übersetzungen übrig sind.
# Die Texte liefert der Swift-Compiler selbst; dafür wird in .build/l10n einmal eigens gebaut.
# --update schreibt de.lproj neu (Deutsch steht im Code); neue englische Texte von Hand in en.lproj ergänzen.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="$PWD/.build/l10n"
mkdir -p "$OUT/strings"
swift build --scratch-path "$OUT/build" -Xswiftc -emit-localized-strings \
  -Xswiftc -emit-localized-strings-path -Xswiftc "$OUT/strings" > "$OUT/build.log" 2>&1 || { grep "error:" "$OUT/build.log" | cut -c1-300 >&2; exit 1; }
python3 scripts/check-l10n.py "$OUT/strings" "$@"
