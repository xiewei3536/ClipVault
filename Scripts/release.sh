#!/bin/bash
# ClipVault release helper.
#
#   ./Scripts/release.sh 1.2.3           # bump version, commit, tag & push → GitHub Actions builds and publishes
#   ./Scripts/release.sh 1.2.3 --local   # additionally build, package and publish the release from this machine
#
# The --local path needs `gh` authenticated and the Sparkle key in the login Keychain.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${1:?usage: release.sh <version> [--local]}"
MODE="${2:-ci}"
BUILD="$(date +%Y%m%d%H%M)"

echo "==> Bumping version to $VERSION ($BUILD)..."
plutil -replace CFBundleShortVersionString -string "$VERSION" Resources/Info.plist
plutil -replace CFBundleVersion -string "$BUILD" Resources/Info.plist

git add Resources/Info.plist
git commit -m "Release $VERSION" || true
git tag "v$VERSION"

if [ "$MODE" = "--local" ]; then
  ./Scripts/build.sh
  ./Scripts/make_dmg.sh
  ./Scripts/gen_appcast.sh
  git push origin HEAD --tags
  echo "==> Creating GitHub release v$VERSION ..."
  gh release create "v$VERSION" "dist/ClipVault-$VERSION.dmg" dist/appcast.xml \
    --title "ClipVault $VERSION" --generate-notes
else
  git push origin HEAD --tags
  echo "==> Tag v$VERSION pushed — GitHub Actions will build and publish the release."
fi
