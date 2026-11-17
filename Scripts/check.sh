#!/bin/bash
# Local and CI quality gate. Tests require Swift 6+ (Swift Testing).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

for script in Scripts/*.sh; do bash -n "$script"; done
plutil -lint Resources/Info.plist
swift test

if [ "${1:-}" = "--snapshots" ]; then
  TEMP="$(mktemp -d "${TMPDIR:-/tmp}/clipvault-check.XXXXXX")"
  trap 'rm -rf "$TEMP"' EXIT
  mkdir "$TEMP/existing-data"
  printf 'snapshot must not touch this database\n' > "$TEMP/existing-data/index.json"
  cp "$TEMP/existing-data/index.json" "$TEMP/sentinel"
  CLIPVAULT_DATA_DIR="$TEMP/existing-data" .build/debug/ClipVault --snapshot "$TEMP/shots" --language en
  cmp "$TEMP/sentinel" "$TEMP/existing-data/index.json"
  [ "$(find "$TEMP/existing-data" -type f | wc -l | tr -d ' ')" = "1" ]
  for image in panel-dark panel-light panel-paused panel-search panel-empty settings-dark; do
    [ -s "$TEMP/shots/$image.png" ] || { echo "Missing snapshot: $image" >&2; exit 1; }
    sips --getProperty pixelWidth "$TEMP/shots/$image.png" >/dev/null
  done
  echo "Snapshot smoke test passed; existing database was untouched."
fi
