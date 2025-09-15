#!/bin/bash
# Double-clickable macOS launcher

set -euo pipefail

# Try to derive the host URL from the download metadata (Finder adds kMDItemWhereFroms)
SELF="$0"
WHERE_FROM=$(mdls -name kMDItemWhereFroms -raw "$SELF" 2>/dev/null || true)
BASE_URL=""
if [[ -n "$WHERE_FROM" ]]; then
  # Extract origin (protocol + host) if we can
  ORIG=$(echo "$WHERE_FROM" | sed -E 's/[\(\)]//g; s/\"//g' | awk '{print $1}')
  if [[ "$ORIG" =~ ^https?:// ]]; then
    BASE_URL=$(echo "$ORIG" | sed -E 's#(https?://[^/]+)/.*#\1#')
  fi
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
INSTALL_SH="$SCRIPT_DIR/install-mixwell.sh"

# Ensure underlying installer exists next to this .command
if [[ ! -f "$INSTALL_SH" ]]; then
  echo "❌ Missing install-mixwell.sh next to this .command"
  exit 1
fi

# Run installer, passing base URL if we derived it
chmod +x "$INSTALL_SH"
"$INSTALL_SH" "https://github.com/bmichals25/mixwell-alpha-rel/releases/latest/download/Mixwell-1.0.0-arm64.dmg"
