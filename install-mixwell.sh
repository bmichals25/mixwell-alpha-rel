#!/bin/bash
set -euo pipefail

APP_NAME="Mixwell"
BASE_URL="${1:-}"   # optional; can be passed from .command
DMG_NAME="Mixwell-1.0.0-arm64.dmg"
DMG_URL="${BASE_URL:-}"  # if BASE_URL provided, will be used
DMG_PATH="/tmp/${APP_NAME}.dmg"
APP_PATH="/Applications/${APP_NAME}.app"

# If no BASE_URL, try to infer from script location
if [[ -z "$DMG_URL" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
  if [[ -f "$SCRIPT_DIR/$DMG_NAME" ]]; then
    DMG_URL="file://$SCRIPT_DIR/$DMG_NAME"
  else
    # Fallback to same directory path without scheme
    DMG_URL="$SCRIPT_DIR/$DMG_NAME"
  fi
fi

echo "�� Installing $APP_NAME..."

# 1) Fetch DMG (supports file:// or https://)
if [[ "$DMG_URL" =~ ^https?:// ]]; then
  echo "📥 Downloading $DMG_NAME..."
  curl -L -o "$DMG_PATH" "$DMG_URL"
else
  echo "📄 Using local DMG at $DMG_URL"
  cp -f "$DMG_URL" "$DMG_PATH"
fi

# 2) Mount DMG
echo "💿 Mounting DMG..."
MOUNT_POINT=$(hdiutil attach "$DMG_PATH" -nobrowse | awk '/\/Volumes\// {print $3; exit}')
if [[ -z "$MOUNT_POINT" ]]; then
  echo "❌ Failed to mount DMG" >&2
  exit 1
fi

echo "📂 Mounted at: $MOUNT_POINT"

# 3) Replace existing app
if [[ -d "$APP_PATH" ]]; then
  echo "🗑️  Removing old version..."
  sudo rm -rf "$APP_PATH"
fi

# 4) Copy app
echo "📋 Installing to Applications..."
cp -R "$MOUNT_POINT/$APP_NAME.app" /Applications/

# 5) Unmount
echo "🧹 Unmounting..."
hdiutil detach "$MOUNT_POINT" >/dev/null || true

# 6) Remove quarantine and allow
if command -v xattr >/dev/null 2>&1; then
  echo "🔓 Removing quarantine..."
  sudo xattr -r -d com.apple.quarantine "$APP_PATH" || true
fi
if command -v spctl >/dev/null 2>&1; then
  echo "🔐 Registering app with spctl..."
  sudo spctl --add "$APP_PATH" || true
fi

echo "✅ $APP_NAME installed. Launch from Applications."
