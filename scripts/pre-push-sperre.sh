# Sperre vor dem Hochladen der öffentlichen Fassung; github-fassung.sh richtet sie als pre-push-Hook ein.
# Lehnt ab, wenn ein Commit oder Tag nicht auf das Pseudonym läuft oder Persönliches in Nachrichten,
# Dateinamen oder Dateien steht. Geprüft wird alles, was der hochgeladene Stand neu mitbringt, Namen im ganzen Verlauf.

set -uo pipefail
ERLAUBT="nashxx300 <180079256+nashxx300@users.noreply.github.com>"
# Die ersten beiden Commits tragen noch die kurze Form derselben neutralen Adresse.
FRUEHER="nashxx300 <nashxx300@users.noreply.github.com>"
ablehnen() { echo "NICHT HOCHGELADEN: $1" >&2; exit 1; }
[ -s "$WOERTER" ] || ablehnen "Die Wortliste $WOERTER fehlt (Laufwerk nicht angeschlossen?)."

while read -r ref neu zielref alt; do
    case "$neu" in *[!0]*) ;; *) continue ;; esac   # nur Nullen = Löschen eines Branches
    if [ "$(git cat-file -t "$neu")" = tag ]; then
        git cat-file tag "$neu" | grep -q "^tagger $ERLAUBT " || ablehnen "Tag $ref läuft nicht auf das Pseudonym."
        git cat-file tag "$neu" | grep -iE -f "$WOERTER" >&2 && ablehnen "In der Nachricht von $ref steht Persönliches."
    fi
    namen="$(git log --format='%an <%ae>%n%cn <%ce>' "$neu")" || ablehnen "Verlauf von $ref nicht lesbar."
    fremd="$(printf '%s\n' "$namen" | sort -u | grep -vxF -e "$ERLAUBT" -e "$FRUEHER")"
    [ -z "$fremd" ] || ablehnen "Commits in $ref laufen auf: $fremd"

    commits="$(git rev-list "$neu" --not --remotes)" || ablehnen "Neue Commits von $ref nicht lesbar."
    for c in $commits; do
        git log -1 --format=%B "$c" | grep -v '^Co-Authored-By: Claude ' | grep -iE -f "$WOERTER" >&2 \
            && ablehnen "In der Nachricht von $c steht Persönliches."
        git ls-tree -r --name-only "$c" | grep -iE -f "$WOERTER" >&2 && ablehnen "Dateinamen in $c enthalten Persönliches."
        git grep -noaiE -f "$WOERTER" "$c" >&2; ergebnis=$?
        [ "$ergebnis" = 1 ] || ablehnen "Dateien in $c enthalten Persönliches oder waren nicht lesbar."
    done
done
exit 0
