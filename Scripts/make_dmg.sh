#!/bin/bash
# Packages dist/ClipVault.app into dist/ClipVault-<version>.dmg
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP="dist/ClipVault.app"
[ -d "$APP" ] || { echo "Run Scripts/build.sh first ($APP missing)" >&2; exit 1; }

VERSION="$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")"
DMG="dist/ClipVault-$VERSION.dmg"
STAGE="dist/dmg-stage"

echo "==> Packaging $DMG ..."
rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

hdiutil create -volname "ClipVault $VERSION" -srcfolder "$STAGE" -ov -fs HFS+ -format UDZO -quiet "$DMG"
rm -rf "$STAGE"

echo "==> Done: $DMG ($(du -h "$DMG" | cut -f1 | tr -d ' '))"
