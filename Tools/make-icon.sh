#!/usr/bin/env bash
#
# Regenerates Resources/AppIcon.icns from Tools/RenderIcon.swift.
# Run from the repo root:  ./Tools/make-icon.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MASTER="$(mktemp -d)/icon-1024.png"
ICONSET="$(mktemp -d)/DailyFrame.iconset"
OUT="$ROOT/Resources/AppIcon.icns"

echo "==> Rendering master 1024×1024…"
swift "$ROOT/Tools/RenderIcon.swift" "$MASTER"

echo "==> Building iconset…"
mkdir -p "$ICONSET"
make() { sips -z "$1" "$1" "$MASTER" --out "$ICONSET/$2" >/dev/null; }
make 16   icon_16x16.png
make 32   icon_16x16@2x.png
make 32   icon_32x32.png
make 64   icon_32x32@2x.png
make 128  icon_128x128.png
make 256  icon_128x128@2x.png
make 256  icon_256x256.png
make 512  icon_256x256@2x.png
make 512  icon_512x512.png
cp "$MASTER" "$ICONSET/icon_512x512@2x.png"

echo "==> Packing .icns…"
mkdir -p "$ROOT/Resources"
iconutil -c icns "$ICONSET" -o "$OUT"

echo "✅ Wrote $OUT"
