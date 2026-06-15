#!/usr/bin/env bash
#
# Builds a styled, drag-to-install DailyFrame.dmg: a window showing the app, an
# arrow, and the Applications folder. Run from the repo root after ./build.sh
# (or via ./release.sh, which does both).
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/DailyFrame.app"
VOL_NAME="Daily Frame"
DIST="$ROOT/dist"
DMG="$DIST/DailyFrame.dmg"

[ -d "$APP" ] || { echo "❌ $APP not found — run ./build.sh first."; exit 1; }

WORK="$(mktemp -d)"
RW="$WORK/rw.dmg"
BG="$WORK/bg.png"
MOUNT="/Volumes/$VOL_NAME"

echo "==> Rendering installer background…"
swift "$ROOT/Tools/RenderDMGBackground.swift" "$BG"

echo "==> Creating writable image…"
rm -rf "$DIST"; mkdir -p "$DIST"
hdiutil detach "$MOUNT" >/dev/null 2>&1 || true
hdiutil create -size 200m -fs HFS+ -volname "$VOL_NAME" -ov "$RW" >/dev/null

DEVICE="$(hdiutil attach "$RW" -noautoopen | egrep '^/dev/' | head -1 | awk '{print $1}')"

echo "==> Populating image…"
cp -R "$APP" "$MOUNT/"
ln -s /Applications "$MOUNT/Applications"
mkdir "$MOUNT/.background"
cp "$BG" "$MOUNT/.background/bg.png"
chflags hidden "$MOUNT/.background"

echo "==> Styling window with Finder…"
if ! osascript <<EOF
tell application "Finder"
    tell disk "$VOL_NAME"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        -- Outer window is ~600×420; content area ≈ 600×400.
        set the bounds of container window to {200, 120, 800, 540}
        set opts to the icon view options of container window
        set arrangement of opts to not arranged
        set icon size of opts to 128
        set text size of opts to 13
        set background picture of opts to file ".background:bg.png"
        set position of item "DailyFrame.app" of container window to {160, 200}
        set position of item "Applications" of container window to {440, 200}
        -- Tuck the hidden background folder into a corner so it doesn't clutter
        -- the layout for anyone who has "show hidden files" enabled.
        try
            set position of item ".background" of container window to {80, 360}
        end try
        update without registering applications
        delay 1
        close
    end tell
end tell
EOF
then
    echo "   ⚠️  Finder styling was skipped (automation not permitted)."
    echo "      The DMG still works; grant Finder control to System Events to style it."
fi

# Remove system cruft so it doesn't show inside the installer window.
rm -rf "$MOUNT/.fseventsd" "$MOUNT/.Trashes" "$MOUNT/.TemporaryItems" 2>/dev/null || true

sync
hdiutil detach "$DEVICE" >/dev/null

echo "==> Compressing…"
hdiutil convert "$RW" -format UDZO -imagekey zlib-level=9 -ov -o "$DMG" >/dev/null
rm -rf "$WORK"

SIZE="$(du -h "$DMG" | cut -f1)"
echo ""
echo "✅ Installer DMG: $DMG ($SIZE)"
echo "   Opens to a 'drag Daily Frame → Applications' window."
echo "   Ad-hoc signed: first launch needs right-click → Open"
echo "   (or:  xattr -dr com.apple.quarantine /Applications/DailyFrame.app)."
