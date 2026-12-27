# Eine Version veröffentlichen

Der Ablauf ist auf jedem Mac derselbe. Veröffentlicht wird immer nur von einem Mac zur selben Zeit.

## Einmal je Mac

1. Xcode und `gh` installieren, dann `gh auth login` als `nashxx300`.
2. Projekt vom eigenen Git-Server holen und `./scripts/mac-einrichten.sh` starten. Das Skript holt die Wortliste für `check-privat.sh` (Branch `intern`, nur auf dem eigenen Server) und die GitHub-Fassung nach `build/github` und nennt, was noch fehlt.

Der Branch `intern` kommt nie in `main` und nie auf GitHub. Neue Wörter dort eintragen und hochladen, danach auf jedem Mac das Skript noch einmal starten.

## Vor der Arbeit

`git pull --ff-only`. Die Build-Nummer zählt die Commits; ohne den aktuellen Stand wäre sie falsch.

## Version bauen

1. Alle Tests und die Prüfskripte `check-l10n.sh`, `check-tooltips.sh --strict`, `check-design.sh --strict` und `check-privat.sh` laufen lassen.
2. `VERSION` erhöhen und `docs/releases/X.Y.Z.md` schreiben: Englisch, `---`, Deutsch. Beides committen.
3. `./scripts/github-fassung.sh` legt den Stand als einen Commit unter dem Pseudonym in `build/github` ab.
4. `./scripts/make-release.sh` baut `build/Photo_sort-X.Y.Z.zip` samt SHA-256.
5. Das Archiv auspacken und die App daraus einmal starten.

## Hochladen

Erst nach ausdrücklicher Freigabe:

```sh
V=$(cat VERSION)

# Eigener Git-Server
git tag "$V"
git push --atomic origin main:main "refs/tags/$V"

# GitHub: Code, dann die Version als Entwurf
git -C build/github -c credential.helper= -c credential.helper='!gh auth git-credential' push origin main
gh release create "$V" "build/Photo_sort-$V.zip" "build/Photo_sort-$V.zip.sha256" -R nashxx300/Photo_sort \
  --target "$(git -C build/github rev-parse HEAD)" --title "Photo_sort $V" --notes-file "docs/releases/$V.md" --draft
```

Den Entwurf mit `gh release download` in einen leeren Ordner laden und mit dem gebauten Archiv vergleichen. Stimmt er überein:

```sh
gh release edit "$V" -R nashxx300/Photo_sort --draft=false --latest
```

Nach GitHub geht nur der Ordner `build/github`, nie das Projekt selbst.
