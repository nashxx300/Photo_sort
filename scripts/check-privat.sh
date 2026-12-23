#!/bin/zsh
# Sucht Persönliches in allen Dateien des Repositorys (auch Binärdateien und Dateinamen) und, falls angegeben, in einer App.
# Aufruf: scripts/check-privat.sh [App]
# Die gesuchten Wörter stehen nicht hier, sondern je Zeile in <git-Ordner>/info/privat.txt; diese Datei wird nie hochgeladen.
# Dazu kommen von selbst: Benutzername, Rechnername, E-Mail-Adressen, private Server.
set -euo pipefail
cd "$(dirname "$0")/.."
LIST="$(git rev-parse --git-common-dir)/info/privat.txt"
[[ -s "$LIST" ]] || { echo "Es fehlt $LIST (ein Wort je Zeile, z. B. der Nachname)." >&2; exit 1; }
HOST=$(scutil --get LocalHostName 2>/dev/null || hostname -s)
WORDS=("${(@f)$(grep -v '^$' "$LIST")}" "$USER" "$HOST")
PATTERN="${(j:|:)WORDS}|[a-z0-9._-]+@(icloud|me|gmail|gmx)[.]|192[.]168[.]|[.]internal/"
found=0
if git ls-files | grep -iE "$PATTERN"; then found=1; fi
if git grep --untracked -aoniE ".{0,30}($PATTERN)" -- .; then found=1; fi
# Bei Programmdateien erst suchen und die Stelle nur bei einem Treffer zeigen; mit Umgebung dauert die Suche Minuten.
if [[ -n "${1:-}" ]] && LC_ALL=C grep -raoiE "$PATTERN" "$1"; then found=1; fi
if (( found )); then echo "Abbruch: Die Stellen oben gehören nicht in die Öffentlichkeit." >&2; exit 1; fi
echo "✓ Nichts Persönliches gefunden"
