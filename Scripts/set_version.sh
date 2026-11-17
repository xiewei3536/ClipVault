#!/bin/bash
# Writes CFBundleShortVersionString and a *deterministic* CFBundleVersion into Info.plist.
#
#   set_version.sh 1.2.3          # build number = author date (UTC, YYYYMMDDHHMM) of HEAD
#   set_version.sh 1.2.3 --now    # build number = current time (local dev builds only)
#
# Local release.sh and CI both derive the build number from the tagged commit, so the
# same version always gets the same build number. (Previously local and CI used
# different timestamps, which made Sparkle offer the *same* version as an update and
# — because the binary changed — reset the Accessibility permission.)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:?usage: set_version.sh <version> [--now]}"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Version must have the form x.y.z" >&2
  exit 1
fi
if [ "${2:-}" = "--now" ]; then
  BUILD="$(date -u +%Y%m%d%H%M)"
else
  BUILD="$(cd "$ROOT" && TZ=UTC git log -1 --format=%ad --date=format-local:%Y%m%d%H%M)"
fi
plutil -replace CFBundleShortVersionString -string "$VERSION" "$ROOT/Resources/Info.plist"
plutil -replace CFBundleVersion -string "$BUILD" "$ROOT/Resources/Info.plist"
echo "version $VERSION build $BUILD"
