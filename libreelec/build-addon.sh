#!/usr/bin/env bash
# Build LibreELEC x86_64 Kodi Service Add-on zip (service.hyperled-<ver>-x86_64.zip)
set -euo pipefail

VERSION="${1:?version required}"
STAGE_IN="${2:?input staging dir with bin/ and py_modules/ required}"
OUT_DIR="${3:?output dir required}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

ADDON_ROOT="$WORK/service.hyperled"
mkdir -p "$ADDON_ROOT/bin" "$ADDON_ROOT/py_modules"

cp -a "$STAGE_IN/py_modules/." "$ADDON_ROOT/py_modules/"
cp -a "$STAGE_IN/bin/." "$ADDON_ROOT/bin/"
cp "$ROOT_DIR/batocera/batocera.py" "$ADDON_ROOT/batocera.py"
cp "$ROOT_DIR/libreelec/service.hyperled/addon.xml" "$ADDON_ROOT/addon.xml"
cp "$ROOT_DIR/libreelec/service.hyperled/service.py" "$ADDON_ROOT/service.py"
cp "$ROOT_DIR/package.json" "$ADDON_ROOT/package.json"
cp "$ROOT_DIR/LICENSE" "$ADDON_ROOT/LICENSE"

sed -i "s/version=\"[^\"]*\" provider-name=/version=\"${VERSION}\" provider-name=/" "$ADDON_ROOT/addon.xml"
chmod +x "$ADDON_ROOT/batocera.py" "$ADDON_ROOT/bin/hyperled-bridge"
[ -f "$ADDON_ROOT/bin/HyperHDR-custom/AppRun" ] && chmod +x "$ADDON_ROOT/bin/HyperHDR-custom/AppRun"

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
ZIP_OUT="$OUT_DIR/service.hyperled-${VERSION}-x86_64.zip"
(cd "$WORK" && zip -qr "$ZIP_OUT" service.hyperled)
echo "Built: $ZIP_OUT"
