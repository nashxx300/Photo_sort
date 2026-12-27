#!/bin/zsh
# Bereitet die öffentliche GitHub-Fassung vor: der aktuelle Commit als ein einziger Commit, ohne alte Historie.
# Lädt nichts hoch. Bei der nächsten Version kommt im selben Ordner ein weiterer Commit dazu.
# Aufruf: scripts/github-fassung.sh [Ordner]   (Standard: build/github)
#         scripts/github-fassung.sh --holen    holt nur den Stand von GitHub, z. B. auf einem neuen Mac
# MESSAGE="…" setzt den Commit-Text, wenn sich ohne neue Version etwas ändert.
set -euo pipefail
cd "$(dirname "$0")/.."
FETCH_ONLY=false; if [[ "${1:-}" == --holen ]]; then FETCH_ONLY=true; shift; fi
OUT="${1:-build/github}"
REPO="${GITHUB_REPO:-https://github.com/nashxx300/Photo_sort.git}"
VERSION=$(cat VERSION)
# Neutrale Absenderadresse von GitHub statt Rechnername oder privater Adresse.
NAME="${GITHUB_NAME:-nashxx300}"
MAIL="${GITHUB_MAIL:-180079256+nashxx300@users.noreply.github.com}"

$FETCH_ONLY || [[ -z "$(git status --porcelain)" ]] || { echo "Erst alles committen." >&2; exit 1; }

# 1. Nichts Persönliches in Dateien, Dateinamen und im fertigen Archiv
./scripts/check-privat.sh

# 2. Stand von GitHub holen: Der Verlauf muss dort anschließen, auch wenn zuletzt ein anderer Mac veröffentlicht hat
if [[ -e "$OUT" && ! -d "$OUT/.git" ]]; then echo "$OUT existiert und ist kein Git-Ordner." >&2; exit 1; fi
if [[ ! -d "$OUT/.git" ]]; then
  git clone -q "$REPO" "$OUT"
else
  [[ -z "$(git -C "$OUT" status --porcelain)" ]] || { echo "$OUT hat eigene Änderungen." >&2; exit 1; }
  git -C "$OUT" fetch -q origin
  git -C "$OUT" merge -q --ff-only origin/main || { echo "$OUT und GitHub sind auseinandergelaufen." >&2; exit 1; }
fi
if $FETCH_ONLY; then echo "✓ GitHub-Fassung: $(git -C "$OUT" log --format='%h %s' -1)"; exit 0; fi

# Inhalt ersetzen (nur, was Git dort kennt)
git -C "$OUT" rm -rqf --ignore-unmatch .
mkdir -p "$OUT"
git archive HEAD | tar -x -C "$OUT"

# 3. Nur unter dem Pseudonym; die Sperre prüft vor jedem Hochladen noch einmal
git -C "$OUT" config user.name "$NAME"
git -C "$OUT" config user.email "$MAIL"
git -C "$OUT" config user.useConfigOnly true
git -C "$OUT" config core.hooksPath .git/hooks
WORDS="$(cd "$(git rev-parse --git-common-dir)" && pwd)/info/privat.txt"
{ echo '#!/bin/bash'; printf 'WOERTER=%q\n' "$WORDS"; cat scripts/pre-push-sperre.sh; } > "$OUT/.git/hooks/pre-push"
chmod +x "$OUT/.git/hooks/pre-push"

# 4. Ein Commit
git -C "$OUT" add -A
if git -C "$OUT" diff --cached --quiet; then echo "Keine Änderungen seit dem letzten Mal."; exit 0; fi
git -C "$OUT" commit -q -m "${MESSAGE:-Photo_sort $VERSION}"
[[ "$(git -C "$OUT" rev-parse 'HEAD^{tree}')" == "$(git rev-parse 'HEAD^{tree}')" ]] || { echo "Inhalt weicht ab." >&2; exit 1; }
echo "Bereit: $OUT"
git -C "$OUT" log --format='%h %an <%ae> %s'
