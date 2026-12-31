#!/bin/bash
# Builds build/Aureole.app. The release installer is produced by scripts/build-dmg.sh.
#
# Optional environment variables:
#   VERSION         overrides the value in ./VERSION
#   BUILD_NUMBER    overrides the git commit count
#   BUNDLE_ID       defaults to app.aureole.logo
#   SIGN_IDENTITY   defaults to "-" (ad-hoc)
#   AUREOLE_BUILD_CACHE      defaults to ./.buildcache
#   AUREOLE_DISABLE_SWIFTPM_SANDBOX=1  for hosts that disallow SwiftPM's own sandbox
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${VERSION:-$(tr -d '[:space:]' < "$ROOT/VERSION" 2>/dev/null || true)}"
if [ -z "$VERSION" ]; then
    echo "error: VERSION is missing or empty" >&2
    exit 1
fi

if [ -z "${BUILD_NUMBER:-}" ]; then
    BUILD_NUMBER="$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null | tr -d '[:space:]' || true)"
    BUILD_NUMBER="${BUILD_NUMBER:-1}"
fi

BUNDLE_ID="${BUNDLE_ID:-app.aureole.logo}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"

echo "==> Building Aureole $VERSION (build $BUILD_NUMBER, SDK $SDK_VERSION)"

# Keep SwiftPM and compiler caches inside the project. This keeps CI builds isolated and
# avoids depending on per-user cache directories.
CACHE_ROOT="${AUREOLE_BUILD_CACHE:-$ROOT/.buildcache}"
mkdir -p "$CACHE_ROOT/tmp" "$CACHE_ROOT/clang" "$CACHE_ROOT/module-cache" \
    "$CACHE_ROOT/swiftpm/cache" "$CACHE_ROOT/swiftpm/config" "$CACHE_ROOT/swiftpm/security"
SWIFTPM_FLAGS=(--manifest-cache local --scratch-path "$ROOT/.build"
    --cache-path "$CACHE_ROOT/swiftpm/cache" --config-path "$CACHE_ROOT/swiftpm/config"
    --security-path "$CACHE_ROOT/swiftpm/security")
if [ "${AUREOLE_DISABLE_SWIFTPM_SANDBOX:-0}" = "1" ]; then
    SWIFTPM_FLAGS+=(--disable-sandbox)
fi
export TMPDIR="$CACHE_ROOT/tmp"
export CLANG_MODULE_CACHE_PATH="$CACHE_ROOT/clang"
export SWIFT_MODULE_CACHE_PATH="$CACHE_ROOT/module-cache"

swift build -c release --product Aureole "${SWIFTPM_FLAGS[@]}" \
    -Xlinker -platform_version -Xlinker macos -Xlinker 14.0 -Xlinker "$SDK_VERSION"
BIN="$(swift build -c release --product Aureole --show-bin-path "${SWIFTPM_FLAGS[@]}")/Aureole"

if [ ! -f Resources/AppIcon.icns ]; then
    echo "error: Resources/AppIcon.icns is missing" >&2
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
cp THIRD_PARTY_NOTICES.md "$STAGING/Contents/Resources/THIRD_PARTY_NOTICES.md"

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
