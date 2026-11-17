#!/bin/bash
# ClipVault — Universal (Intel x86_64 + Apple Silicon arm64) build & bundle script
# Works with Command Line Tools only (no full Xcode needed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="ClipVault"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"

# Development builds must not unexpectedly request access to a private key.
# Release signing is explicit; never silently downgrade a requested identity.
IDENTITY="${CODESIGN_IDENTITY:--}"
if [ "$IDENTITY" != "-" ]; then
  if ! security find-identity -p codesigning 2>/dev/null | grep -Fq "\"$IDENTITY\""; then
    echo "Signing identity '$IDENTITY' not found. Use CODESIGN_IDENTITY=- for development only." >&2
    exit 1
  fi
  CERT_SHA1="$(security find-certificate -c "$IDENTITY" -Z 2>/dev/null | awk '/^SHA-1 hash:/{print $3}' | head -1)"
  if [[ ! "$CERT_SHA1" =~ ^[[:xdigit:]]{40}$ ]]; then
    echo "Could not resolve the certificate for '$IDENTITY'." >&2
    exit 1
  fi
fi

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

# Signing identity. A stable identity (self-signed is fine) keeps the designated
# requirement constant across builds, so macOS Accessibility permission survives
# updates. Ad-hoc ("-") changes every build and resets the permission.
if [ "$IDENTITY" != "-" ]; then
  # Pin the designated requirement to the certificate, so local and CI builds (and
  # any codesign version) produce the exact requirement that TCC stores.
  REQ="=designated => identifier \"com.clipvault.app\" and certificate root = H\"$CERT_SHA1\""
  echo "==> Code signing with identity: $IDENTITY (certificate $CERT_SHA1)"
  codesign --force --deep -s "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework"
  codesign --force -s "$IDENTITY" -r "$REQ" "$APP"
else
  echo "==> Development-only ad-hoc signing (no Keychain access). Do not replace a stable-signed installation with this build."
  codesign --force --deep -s - "$APP/Contents/Frameworks/Sparkle.framework"
  codesign --force -s - "$APP"
fi
codesign -d -r- "$APP" 2>&1 | grep designated || true
codesign --verify --deep --strict --verbose=2 "$APP" 2>&1 | tail -2

echo "==> Done: $APP"
lipo -info "$APP/Contents/MacOS/$APP_NAME"
