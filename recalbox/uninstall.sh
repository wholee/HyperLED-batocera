#!/bin/bash
# Uninstall HyperLED from Recalbox (pass --purge to also remove configs/profiles)
set -euo pipefail

TARGET_DIR="/recalbox/share/system/hyperled"
CUSTOM_SH="/recalbox/share/system/custom.sh"

[ -x "$TARGET_DIR/custom.sh" ] && "$TARGET_DIR/custom.sh" stop || true
if [ -f "$CUSTOM_SH" ]; then
    grep -v "$TARGET_DIR/custom.sh" "$CUSTOM_SH" > "${CUSTOM_SH}.tmp" || true
    mv "${CUSTOM_SH}.tmp" "$CUSTOM_SH"
    chmod +x "$CUSTOM_SH"
fi
rm -rf "$TARGET_DIR"
if [ "${1:-}" = "--purge" ]; then
    rm -rf "/recalbox/share/system/configs/hyperled"
fi
echo "HyperLED uninstalled from Recalbox."
