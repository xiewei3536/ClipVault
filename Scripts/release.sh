#!/bin/bash
# ClipVault release helper.
#
#   ./Scripts/release.sh 1.2.3           # bump, commit, tag & push → GitHub Actions builds and publishes
#   ./Scripts/release.sh 1.2.3 --local   # additionally build, package and publish from this machine
#
# The build number is derived from the release commit's author date, so the CI build
# and a --local build of the same tag are identical in version terms.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${1:?usage: release.sh <version> [--local]}"
MODE="${2:-ci}"

if [ -n "$(git status --porcelain)" ]; then
  echo "Working tree is dirty — commit or stash first." >&2
  exit 1
fi

NOW="$(date +%s)"
BUILD="$(date -u -r "$NOW" +%Y%m%d%H%M)"
echo "==> Version $VERSION, build $BUILD"
plutil -replace CFBundleShortVersionString -string "$VERSION" Resources/Info.plist
plutil -replace CFBundleVersion -string "$BUILD" Resources/Info.plist
git add Resources/Info.plist
GIT_AUTHOR_DATE="@$NOW" GIT_COMMITTER_DATE="@$NOW" git commit -m "Release $VERSION"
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
