#!/bin/bash
# Builds dist/Aureole-<VERSION>.dmg and dist/SHA256SUMS.txt.
# Environment: VERSION, BUILD_NUMBER, BUNDLE_ID, SIGN_IDENTITY (see build-app.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${VERSION:-$(tr -d '[:space:]' < "$ROOT/VERSION" 2>/dev/null || true)}"
if [ -z "$VERSION" ]; then
    echo "error: VERSION is missing or empty" >&2
    exit 1
fi

"$ROOT/scripts/build-app.sh"

APP="$ROOT/build/Aureole.app"
DIST="$ROOT/dist"
STAGE="$ROOT/build/dmg"
DMG="$DIST/Aureole-$VERSION.dmg"

rm -rf "$STAGE"
mkdir -p "$STAGE" "$DIST"
ditto "$APP" "$STAGE/Aureole.app"
ln -s /Applications "$STAGE/Applications"

cat > "$STAGE/Read Me.txt" <<'READ_ME'
Aureole
=======

1. Drag Aureole.app into your Applications folder.
2. Open Aureole from Applications. Its menu-bar icon appears at the top of the screen.
3. On first launch, macOS may warn that the developer cannot be verified because this
   build is ad-hoc signed and not notarized. In Finder, Control-click Aureole and
   choose Open, then confirm.
4. To enable Music Pulse, choose the Music effect and allow "Screen & System Audio
   Recording" when macOS asks. Audio is only measured for loudness, never recorded.

Requires macOS 14.0 or later (Music Pulse requires macOS 14.2 or later) and a
MacBook Pro with a PROLED XDR display and an illuminated lid logo.

Not affiliated with Apple Inc. See the project's README, PRIVACY.md and
THIRD_PARTY_NOTICES.md for details and licenses.
READ_ME

rm -f "$DMG"
echo "==> Creating $DMG"
hdiutil create \
    -volname "Aureole $VERSION" \
    -srcfolder "$STAGE" \
    -ov \
    -format UDZO \
    -fs HFS+ \
    "$DMG" >/dev/null
rm -rf "$STAGE"

hdiutil verify "$DMG" >/dev/null
( cd "$DIST" && shasum -a 256 "Aureole-$VERSION.dmg" > SHA256SUMS.txt )

echo "==> Packaged $DMG"
echo "==> Checksum dist/SHA256SUMS.txt"
