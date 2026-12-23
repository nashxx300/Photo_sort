#!/bin/zsh
# Baut das Archiv für die Weitergabe: build/Photo_sort-VERSION.zip samt SHA-256. Lädt nichts auf GitHub hoch.
#
# Ohne weitere Angaben ist die App nur ad hoc signiert; Empfänger müssen sie beim ersten Start in den
# Systemeinstellungen unter „Datenschutz & Sicherheit“ freigeben.
# Mit Apple Developer Program:
#   SIGN_IDENTITY="Developer ID Application: …" NOTARY_PROFILE=profil ./scripts/make-release.sh
# (Profil einmalig anlegen: xcrun notarytool store-credentials profil; schickt die App zur Prüfung an Apple.)
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -n "${NOTARY_PROFILE:-}" && -z "${SIGN_IDENTITY:-}" ]]; then
  echo "NOTARY_PROFILE braucht auch SIGN_IDENTITY." >&2; exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Hinweis: Es gibt nicht committete Änderungen; das Archiv passt zu keinem Commit." >&2
fi
SHOW_SUPPORT=true ./scripts/make-app.sh
VERSION=${VERSION:-$(cat VERSION)}
APP="build/Photo_sort.app"
ZIP="build/Photo_sort-$VERSION.zip"
ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"
fi
./scripts/check-privat.sh "$APP"
(cd build && shasum -a 256 "${ZIP:t}" | tee "${ZIP:t}.sha256")
