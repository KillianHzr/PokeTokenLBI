#!/bin/bash
# Renders the app icon at every size with generate-icon.py (needs Pillow): assets/AppIcon.icns, icon_1024.png, and
# icon.png for the READMEs. The 16 and 32 px sizes have their own simpler drawing.
set -euo pipefail
cd "$(dirname "$0")/.."

ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"; mkdir -p "$ICONSET"

gen() { python3 scripts/generate-icon.py "$ICONSET/$1" "$2"; }
gen icon_16x16.png        16
gen icon_16x16@2x.png     32
gen icon_32x32.png        32
gen icon_32x32@2x.png     64
gen icon_128x128.png     128
gen icon_128x128@2x.png  256
gen icon_256x256.png     256
gen icon_256x256@2x.png  512
gen icon_512x512.png     512
gen icon_512x512@2x.png 1024

iconutil -c icns "$ICONSET" -o assets/AppIcon.icns
python3 scripts/generate-icon.py assets/icon_1024.png 1024
python3 scripts/generate-icon.py assets/icon.png 512
rm -rf "$ICONSET"
echo "done: assets/AppIcon.icns, assets/icon_1024.png, assets/icon.png"
