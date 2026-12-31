#!/bin/bash
# Builds build/Aureole.app (and a zip beside it).
# Usage: scripts/build-app.sh [--no-zip]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
BUNDLE_ID="${BUNDLE_ID:-app.aureole.logo}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"

echo "==> Building Aureole $VERSION (SDK $SDK_VERSION)"
# Keep SwiftPM and the compiler caches inside the project. This also makes the build work in
# sandboxed build environments where the normal per-user caches are not writable.
CACHE_ROOT="${AUREOLE_BUILD_CACHE:-$ROOT/.buildcache}"
mkdir -p "$CACHE_ROOT/tmp" "$CACHE_ROOT/clang" "$CACHE_ROOT/module-cache" \
    "$CACHE_ROOT/swiftpm/cache" "$CACHE_ROOT/swiftpm/config" "$CACHE_ROOT/swiftpm/security"
SWIFTPM_FLAGS=(--disable-sandbox --manifest-cache local --scratch-path "$ROOT/.build"
    --cache-path "$CACHE_ROOT/swiftpm/cache" --config-path "$CACHE_ROOT/swiftpm/config"
    --security-path "$CACHE_ROOT/swiftpm/security")
export TMPDIR="$CACHE_ROOT/tmp"
export CLANG_MODULE_CACHE_PATH="$CACHE_ROOT/clang"
export SWIFT_MODULE_CACHE_PATH="$CACHE_ROOT/module-cache"
swift build -c release --product Aureole "${SWIFTPM_FLAGS[@]}" \
    -Xlinker -platform_version -Xlinker macos -Xlinker 14.0 -Xlinker "$SDK_VERSION"
BIN="$(swift build -c release --product Aureole --show-bin-path "${SWIFTPM_FLAGS[@]}")/Aureole"

if [ ! -f Resources/AppIcon.icns ]; then
    echo "==> AppIcon.icns is missing; run 'swift scripts/make-icon.swift' first" >&2
    exit 1
fi

APP="build/Aureole.app"
STAGING="build/staging/Aureole.app"
rm -rf "$APP" build/staging
mkdir -p "$STAGING/Contents/MacOS" "$STAGING/Contents/Resources"
cp "$BIN" "$STAGING/Contents/MacOS/Aureole"
chmod 755 "$STAGING/Contents/MacOS/Aureole"

sed -e "s/\$(BUNDLE_ID)/$BUNDLE_ID/g" \
    -e "s/\$(VERSION)/$VERSION/g" \
    -e "s/\$(BUILD_NUMBER)/$BUILD_NUMBER/g" \
    Resources/Info.plist > "$STAGING/Contents/Info.plist"
plutil -lint "$STAGING/Contents/Info.plist" >/dev/null

cp Resources/AppIcon.icns "$STAGING/Contents/Resources/AppIcon.icns"
cp LICENSE-LogoLightCore.txt "$STAGING/Contents/Resources/LogoLightCore-LICENSE.txt"
if [ -f THIRD_PARTY_NOTICES.md ]; then
    cp THIRD_PARTY_NOTICES.md "$STAGING/Contents/Resources/THIRD_PARTY_NOTICES.md"
fi

echo "==> Signing ($SIGN_IDENTITY)"
if [ "$SIGN_IDENTITY" = "-" ]; then
    codesign --force --sign - --options runtime --timestamp=none "$STAGING"
else
    codesign --force --sign "$SIGN_IDENTITY" --options runtime --timestamp "$STAGING"
fi
codesign --verify --strict --deep "$STAGING"

mv "$STAGING" "$APP"
rmdir build/staging
echo "==> Built $APP"

if [ "${1:-}" != "--no-zip" ]; then
    ZIP="build/Aureole-$VERSION.zip"
    rm -f "$ZIP"
    # --norsrc keeps AppleDouble metadata out of the archive, so it contains only the app.
    ditto -c -k --norsrc --keepParent "$APP" "$ZIP"
    echo "==> Packaged $ZIP"
fi
