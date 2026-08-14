#!/bin/bash
# ClipVault — Universal (Intel x86_64 + Apple Silicon arm64) build & bundle script
# Works with Command Line Tools only (no full Xcode needed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="ClipVault"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"

echo "==> Building arm64 slice..."
swift build -c release --triple arm64-apple-macosx13.0 --scratch-path .build/arm64

echo "==> Building x86_64 slice..."
swift build -c release --triple x86_64-apple-macosx13.0 --scratch-path .build/x86_64

BIN_ARM=".build/arm64/release/$APP_NAME"
BIN_X86=".build/x86_64/release/$APP_NAME"

mkdir -p "$DIST"
UNIVERSAL="$DIST/$APP_NAME-universal"
echo "==> Creating universal binary with lipo..."
lipo -create "$BIN_ARM" "$BIN_X86" -output "$UNIVERSAL"
lipo -info "$UNIVERSAL"

echo "==> Assembling $APP ..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$UNIVERSAL" "$APP/Contents/MacOS/$APP_NAME"
rm "$UNIVERSAL"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"

if [ -f "$ROOT/Resources/AppIcon.icns" ]; then
  cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

echo "==> Embedding Sparkle.framework..."
SPARKLE_FW="$(find .build/arm64/artifacts -type d -name "Sparkle.framework" -path "*macos*" | head -1)"
if [ -z "$SPARKLE_FW" ]; then
  echo "Sparkle.framework not found in build artifacts" >&2
  exit 1
fi
cp -R "$SPARKLE_FW" "$APP/Contents/Frameworks/"

echo "==> Ad-hoc code signing..."
codesign --force --deep -s - "$APP/Contents/Frameworks/Sparkle.framework"
codesign --force -s - "$APP"

echo "==> Done: $APP"
lipo -info "$APP/Contents/MacOS/$APP_NAME"
