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
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Version must have the form x.y.z" >&2
  exit 1
fi
MODE="${2:-ci}"
case "$MODE" in
  ci|--local) ;;
  *) echo "Unknown release mode: $MODE" >&2; exit 1 ;;
esac
if [ "$MODE" = "--local" ] && { [ -z "${CODESIGN_IDENTITY:-}" ] || [ "$CODESIGN_IDENTITY" = "-" ]; }; then
  echo "Local releases require an explicit stable CODESIGN_IDENTITY; use the default CI release to avoid local Keychain prompts." >&2
  exit 1
fi
if git rev-parse "v$VERSION" >/dev/null 2>&1; then
  echo "Tag v$VERSION already exists" >&2
  exit 1
fi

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
  ./Scripts/check.sh --snapshots
  ./Scripts/build.sh
  ./Scripts/make_dmg.sh
  ./Scripts/gen_appcast.sh
  git push --atomic origin HEAD "v$VERSION"
  echo "==> Creating GitHub release v$VERSION ..."
  gh release create "v$VERSION" "dist/ClipVault-$VERSION.dmg" dist/appcast.xml \
    --title "ClipVault $VERSION" --generate-notes
else
  git push --atomic origin HEAD "v$VERSION"
  echo "==> Tag v$VERSION pushed — GitHub Actions will build and publish the release."
fi
