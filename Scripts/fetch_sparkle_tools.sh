#!/bin/bash
# Downloads the Sparkle CLI tools (sign_update etc.) into .tools/ if missing.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SPARKLE_VERSION="2.9.5"

if [ -x "$ROOT/.tools/bin/sign_update" ]; then
  exit 0
fi

echo "==> Fetching Sparkle $SPARKLE_VERSION tools..."
mkdir -p "$ROOT/.tools"
cd "$ROOT/.tools"
curl -sL -o sparkle.tar.xz "https://github.com/sparkle-project/Sparkle/releases/download/$SPARKLE_VERSION/Sparkle-$SPARKLE_VERSION.tar.xz"
tar -xf sparkle.tar.xz
echo "==> Sparkle tools ready: $ROOT/.tools/bin"
