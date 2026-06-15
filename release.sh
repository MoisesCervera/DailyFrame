#!/usr/bin/env bash
#
# Builds Daily Frame and packages it into a styled, drag-to-install disk image:
# dist/DailyFrame.dmg
#
# Usage:  ./release.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"

"$ROOT/build.sh" release
"$ROOT/Tools/make-dmg.sh"
