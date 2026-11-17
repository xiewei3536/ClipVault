#!/bin/bash
# Generates dist/appcast.xml for the DMG in dist/, signed with the Sparkle EdDSA key.
# Key source: $SPARKLE_KEY_FILE if set (CI), otherwise the login Keychain (local).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REPO_URL="https://github.com/xiewei3536/ClipVault"

APP="dist/ClipVault.app"
VERSION="$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")"
BUILD="$(plutil -extract CFBundleVersion raw "$APP/Contents/Info.plist")"
DMG="dist/ClipVault-$VERSION.dmg"
[ -f "$DMG" ] || { echo "Run Scripts/make_dmg.sh first ($DMG missing)" >&2; exit 1; }

TOOLS_DIR="$(./Scripts/fetch_sparkle_tools.sh)"

echo "==> Signing $DMG ..."
# Output looks like: sparkle:edSignature="…" length="…"
if [ -n "${SPARKLE_KEY_FILE:-}" ]; then
  SIGNATURE_ATTRS="$("$TOOLS_DIR/sign_update" --ed-key-file "$SPARKLE_KEY_FILE" "$DMG")"
else
  SIGNATURE_ATTRS="$("$TOOLS_DIR/sign_update" "$DMG")"
fi

PUB_DATE="$(LC_ALL=en_US.UTF-8 date -u "+%a, %d %b %Y %H:%M:%S +0000")"

cat > dist/appcast.xml <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>ClipVault</title>
    <link>$REPO_URL</link>
    <item>
      <title>ClipVault $VERSION</title>
      <pubDate>$PUB_DATE</pubDate>
      <sparkle:version>$BUILD</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <sparkle:releaseNotesLink>$REPO_URL/releases/tag/v$VERSION</sparkle:releaseNotesLink>
      <enclosure
        url="$REPO_URL/releases/download/v$VERSION/ClipVault-$VERSION.dmg"
        $SIGNATURE_ATTRS
        type="application/octet-stream"/>
    </item>
  </channel>
</rss>
EOF

echo "==> Done: dist/appcast.xml"
grep edSignature dist/appcast.xml | sed 's/^ *//'
