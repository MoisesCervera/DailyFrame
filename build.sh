#!/usr/bin/env bash
#
# Builds Daily Frame and packages it into a runnable DailyFrame.app bundle.
# Works with the Swift toolchain from Command Line Tools — no full Xcode needed.
#
# Usage:  ./build.sh           # release build
#         ./build.sh debug     # debug build
#
set -euo pipefail

APP_NAME="DailyFrame"
BUNDLE_ID="ai.cloudlabs.dailyframe"
CONFIG="${1:-release}"

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/$APP_NAME.app"

echo "==> Building ($CONFIG)…"
swift build -c "$CONFIG"
BIN="$(swift build -c "$CONFIG" --show-bin-path)/$APP_NAME"

echo "==> Assembling $APP_NAME.app…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"
if [ -f "$ROOT/Resources/AppIcon.icns" ]; then
    cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

echo "==> Ad-hoc code signing…"
codesign --force --deep --sign - "$APP"

echo ""
echo "✅ Built: $APP"
echo "   Run:   open \"$APP\""
echo "   Tip:   move it to /Applications for reliable Launch-at-login."
