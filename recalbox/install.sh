#!/bin/sh
# Install HyperLED onto Recalbox (/recalbox/share/system/hyperled)
set -eu

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_DIR="/recalbox/share/system/hyperled"
CUSTOM_SH="/recalbox/share/system/custom.sh"

if [ -x "$TARGET_DIR/custom.sh" ]; then
    "$TARGET_DIR/custom.sh" stop || true
fi

mkdir -p "$TARGET_DIR" "/recalbox/share/system/configs/hyperled"
rm -rf "$TARGET_DIR/bin" "$TARGET_DIR/py_modules"
cp -a "$SRC_DIR/bin" "$SRC_DIR/py_modules" "$SRC_DIR/batocera.py" "$SRC_DIR/custom.sh" "$SRC_DIR/package.json" "$SRC_DIR/LICENSE" "$TARGET_DIR/"
chmod +x "$TARGET_DIR/batocera.py" "$TARGET_DIR/custom.sh" "$TARGET_DIR/bin/hyperled-bridge"
[ -f "$TARGET_DIR/bin/HyperHDR-custom/AppRun" ] && chmod +x "$TARGET_DIR/bin/HyperHDR-custom/AppRun"

touch "$CUSTOM_SH"
chmod +x "$CUSTOM_SH"
if ! grep -qF "$TARGET_DIR/custom.sh" "$CUSTOM_SH"; then
    printf '\n# HyperLED ambient lighting\n%s/custom.sh start\n' "$TARGET_DIR" >> "$CUSTOM_SH"
fi

"$TARGET_DIR/custom.sh" start
echo "HyperLED installed on Recalbox! Open http://recalbox.local:8095 to configure your LEDs."
