#!/bin/bash
# Prints the versioned tools directory to stdout; progress goes to stderr.
# The release archive's SHA-256 is pinned independently of transport security.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SPARKLE_VERSION="2.10.1"
SPARKLE_SHA256="1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27"
TOOLS_ROOT="$ROOT/.tools/Sparkle-$SPARKLE_VERSION"

if [ ! -x "$TOOLS_ROOT/bin/sign_update" ]; then
  mkdir -p "$ROOT/.tools"
  TEMP="$(mktemp -d "$ROOT/.tools/download.XXXXXX")"
  trap 'rm -rf "$TEMP"' EXIT
  echo "==> Fetching verified Sparkle $SPARKLE_VERSION tools..." >&2
  curl --fail --location --retry 3 --connect-timeout 15 \
    -o "$TEMP/sparkle.tar.xz" \
    "https://github.com/sparkle-project/Sparkle/releases/download/$SPARKLE_VERSION/Sparkle-$SPARKLE_VERSION.tar.xz"
  ACTUAL="$(shasum -a 256 "$TEMP/sparkle.tar.xz" | awk '{print $1}')"
  if [ "$ACTUAL" != "$SPARKLE_SHA256" ]; then
    echo "Sparkle archive checksum mismatch — refusing to run downloaded tools." >&2
    exit 1
  fi
  mkdir "$TEMP/unpacked"
  tar -xf "$TEMP/sparkle.tar.xz" -C "$TEMP/unpacked"
  [ -x "$TEMP/unpacked/bin/sign_update" ] || { echo "Sparkle signing tool missing" >&2; exit 1; }
  mv "$TEMP/unpacked" "$TOOLS_ROOT"
fi
printf '%s\n' "$TOOLS_ROOT/bin"
