#!/bin/zsh
# Richtet einen weiteren Mac zum Veröffentlichen ein: Wortliste für check-privat.sh und Ordner der GitHub-Fassung.
# Lädt nichts hoch und lässt sich beliebig oft aufrufen. Ablauf einer Veröffentlichung: docs/Veroeffentlichen.md
#
# Die Wortliste liegt nur auf dem eigenen Git-Server, im Branch „intern“ ohne gemeinsamen Verlauf mit main.
# Diesen Branch nie in main übernehmen und nie auf GitHub laden.
set -euo pipefail
cd "$(dirname "$0")/.."
LIST="$(git rev-parse --git-common-dir)/info/privat.txt"

# 1. Wortliste holen; Wörter, die nur auf diesem Mac stehen, bleiben
git fetch -q origin intern || { echo "Branch „intern“ nicht erreichbar. Zeigt origin auf den eigenen Git-Server?" >&2; exit 1; }
NEW="$(git show FETCH_HEAD:privat.txt)"
[[ -n "$NEW" ]] || { echo "Die Wortliste auf dem Server ist leer." >&2; exit 1; }
OLD=""; [[ -f "$LIST" ]] && OLD="$(cat "$LIST")"
mkdir -p "${LIST:h}"
printf '%s\n%s\n' "$NEW" "$OLD" | awk 'NF && !seen[$0]++' > "$LIST.neu"
mv "$LIST.neu" "$LIST"
echo "✓ Wortliste: $(grep -c . "$LIST") Einträge"
./scripts/check-privat.sh

# 2. GitHub-Fassung bereitlegen
./scripts/github-fassung.sh --holen

# 3. Was sich nicht über Git verteilen lässt
if [[ -d /Applications/Xcode.app ]]; then echo "✓ Xcode"; else echo "Fehlt: Xcode"; fi
if ! command -v gh >/dev/null; then echo "Fehlt: gh (https://cli.github.com)"
elif [[ "$(gh api user --jq .login 2>/dev/null)" == "${GITHUB_NAME:-nashxx300}" ]]; then echo "✓ Bei GitHub angemeldet"
else echo "Fehlt: Anmeldung bei GitHub als ${GITHUB_NAME:-nashxx300} (gh auth login)"; fi
