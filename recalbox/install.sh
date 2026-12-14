#!/bin/bash
# Install HyperLED onto Recalbox (/recalbox/share/system/hyperled)
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="/recalbox/share/system/hyperled"
CUSTOM_SH="/recalbox/share/system/custom.sh"

mkdir -p "$TARGET_DIR" "/recalbox/share/system/configs/hyperled"
cp -a "$SRC_DIR/bin" "$SRC_DIR/py_modules" "$SRC_DIR/batocera.py" "$SRC_DIR/custom.sh" "$SRC_DIR/package.json" "$SRC_DIR/LICENSE" "$TARGET_DIR/"
chmod +x "$TARGET_DIR/batocera.py" "$TARGET_DIR/custom.sh" "$TARGET_DIR/bin/hyperled-bridge"
[ -f "$TARGET_DIR/bin/HyperHDR-custom/AppRun" ] && chmod +x "$TARGET_DIR/bin/HyperHDR-custom/AppRun"

touch "$CUSTOM_SH"
chmod +x "$CUSTOM_SH"
if ! grep -q "$TARGET_DIR/custom.sh" "$CUSTOM_SH"; then
    printf '\n# HyperLED ambient lighting\n%s/custom.sh start\n' "$TARGET_DIR" >> "$CUSTOM_SH"
fi

"$TARGET_DIR/custom.sh" start
echo "HyperLED installed on Recalbox! Open http://recalbox.local:8095 to configure your LEDs."
