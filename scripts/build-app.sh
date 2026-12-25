#!/usr/bin/env bash
# Builds build/Go2Shell.app (universal when possible), ad-hoc signs it and zips it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
OUT="$ROOT/build"
APP="$OUT/Go2Shell.app"

echo "==> Building release binary"
if swift build --disable-sandbox -c release --arch arm64 --arch x86_64; then
    BIN_DIR="$(swift build --disable-sandbox -c release --arch arm64 --arch x86_64 --show-bin-path)"
else
    echo "warning: universal build failed; falling back to native architecture" >&2
    swift build --disable-sandbox -c release
    BIN_DIR="$(swift build --disable-sandbox -c release --show-bin-path)"
fi

echo "==> Assembling $APP"
HELPER="$APP/Contents/MacOS/Go2ShellHelper.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
mkdir -p "$HELPER/Contents/MacOS" "$HELPER/Contents/Resources"
cp "$BIN_DIR/Go2Shell" "$APP/Contents/MacOS/Go2Shell"
cp "$BIN_DIR/Go2Shell" "$HELPER/Contents/MacOS/Go2ShellHelper"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD_NUMBER/" Resources/Info.plist > "$APP/Contents/Info.plist"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD_NUMBER/" Resources/Helper-Info.plist > "$HELPER/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
printf 'APPL????' > "$HELPER/Contents/PkgInfo"

echo "==> Generating icon"
ICON_WORK="$OUT/icon"
rm -rf "$ICON_WORK"
mkdir -p "$ICON_WORK/AppIcon.iconset"
if swift scripts/make-icon.swift "$ICON_WORK/icon_1024.png"; then
    for s in 16 32 128 256 512; do
        sips -z "$s" "$s" "$ICON_WORK/icon_1024.png" --out "$ICON_WORK/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
        d=$((s * 2))
        sips -z "$d" "$d" "$ICON_WORK/icon_1024.png" --out "$ICON_WORK/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
    done
    # Use a local TMPDIR: iconutil writes temp files and some environments restrict the default one.
    if TMPDIR="$ICON_WORK" iconutil -c icns "$ICON_WORK/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"; then
        cp "$APP/Contents/Resources/AppIcon.icns" "$HELPER/Contents/Resources/AppIcon.icns"
    else
        echo "warning: iconutil failed; continuing without icon" >&2
    fi
else
    echo "warning: icon generation failed; continuing without icon" >&2
fi

echo "==> Signing (ad-hoc, inside-out)"
codesign --force --sign - --identifier com.go2shell.native.helper "$HELPER"
codesign --force --sign - --identifier com.go2shell.native "$APP"
codesign --verify --strict --deep --verbose=1 "$APP"

echo "==> Packaging"
rm -f "$OUT/Go2Shell.zip"
ditto -c -k --keepParent "$APP" "$OUT/Go2Shell.zip"

echo "==> Done: $APP ($(lipo -archs "$APP/Contents/MacOS/Go2Shell"))"
