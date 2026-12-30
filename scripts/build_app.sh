#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

DO_INSTALL=false
DO_DMG=false
DO_UNIVERSAL=false
for arg in "$@"; do
    case "$arg" in
        --install)   DO_INSTALL=true ;;
        --dmg)       DO_DMG=true ;;
        --universal) DO_UNIVERSAL=true ;;
        --all)       DO_INSTALL=true; DO_DMG=true ;;
    esac
done

APP_NAME="LucidShot"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT_DIR/Resources/Info.plist" 2>/dev/null || echo '1.3.0')"

if [ "$DO_UNIVERSAL" = true ]; then
    echo "==> 1. Building Universal Release binary (arm64 + x86_64) with SwiftPM..."
    swift build -c release --arch arm64 --arch x86_64
    BUILD_PRODUCTS_DIR="$ROOT_DIR/.build/apple/Products/Release"
else
    echo "==> 1. Building Release binary with SwiftPM..."
    swift build -c release
    BUILD_PRODUCTS_DIR="$ROOT_DIR/.build/release"
fi

BIN_PATH="$BUILD_PRODUCTS_DIR/${APP_NAME}"
if [ ! -f "$BIN_PATH" ]; then
    echo "❌ Built binary not found at: $BIN_PATH" >&2
    exit 1
fi
echo "    Architectures: $(lipo -info "$BIN_PATH")"

APP_DIR="$ROOT_DIR/build/${APP_NAME}.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RES_DIR"

echo "==> 2. Assembling ${APP_NAME}.app bundle..."
cp "$BIN_PATH" "$MACOS_DIR/${APP_NAME}"
chmod +x "$MACOS_DIR/${APP_NAME}"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
if [ -d "$ROOT_DIR/Sources/LucidShotCore/Resources/Locales" ]; then
    cp -R "$ROOT_DIR/Sources/LucidShotCore/Resources/Locales" "$RES_DIR/Locales"
fi
for bundle in "$BUILD_PRODUCTS_DIR"/*.bundle; do
    if [ -d "$bundle" ]; then
        cp -R "$bundle" "$RES_DIR/"
    fi
done

echo "==> 3. Generating AppIcon.icns..."
ICONSET_DIR="$ROOT_DIR/build/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
swift "$ROOT_DIR/scripts/generate_icon.swift" "$ICONSET_DIR"
iconutil -c icns "$ICONSET_DIR" -o "$RES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR"

echo "==> 4. Signing ${APP_NAME}.app..."
SIGN_ID="${LUCIDSHOT_SIGN_IDENTITY:-}"
if [ -n "$SIGN_ID" ] && security find-identity -v -p codesigning 2>/dev/null | grep -Fq "\"${SIGN_ID}\""; then
    echo "    Using signing identity: ${SIGN_ID}"
    codesign --force --deep --sign "${SIGN_ID}" "$APP_DIR"
else
    if [ -n "$SIGN_ID" ]; then
        echo "    Signing identity '${SIGN_ID}' not found in Keychain; falling back to ad-hoc signing (-)"
    else
        echo "    Using ad-hoc signing (-) — set LUCIDSHOT_SIGN_IDENTITY to preserve TCC permissions across rebuilds"
    fi
    codesign --force --deep --sign - "$APP_DIR"
fi
codesign --verify --deep --strict "$APP_DIR"

if [ "$DO_DMG" = true ]; then
    echo "==> 5. Packaging DMG: dist/${APP_NAME}-${VERSION}.dmg..."
    DIST_DIR="$ROOT_DIR/dist"
    DMG_STAGE="$ROOT_DIR/build/dmg_stage"
    DMG_PATH="$DIST_DIR/${APP_NAME}-${VERSION}.dmg"
    rm -rf "$DMG_STAGE" "$DMG_PATH"
    mkdir -p "$DIST_DIR" "$DMG_STAGE"
    cp -R "$APP_DIR" "$DMG_STAGE/${APP_NAME}.app"
    ln -s /Applications "$DMG_STAGE/Applications"
    hdiutil create -volname "${APP_NAME}" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null
    rm -rf "$DMG_STAGE"
    echo "    Created DMG: $DMG_PATH"
fi

if [ "$DO_INSTALL" = true ]; then
    echo "==> 6. Installing to /Applications/${APP_NAME}.app..."
    pkill -x "${APP_NAME}" 2>/dev/null || true
    sleep 0.4
    rm -rf "/Applications/${APP_NAME}.app"
    ditto "$APP_DIR" "/Applications/${APP_NAME}.app"
    rm -rf "$APP_DIR"
    xattr -cr "/Applications/${APP_NAME}.app" 2>/dev/null || true
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/${APP_NAME}.app" 2>/dev/null || true
    echo "    Installed: /Applications/${APP_NAME}.app"
fi

echo ""
echo "✅ Build complete!"
