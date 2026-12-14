#!/usr/bin/env bash
# Package HyperLED for Batocera (.pkg.tar.zst + .tar.gz) from pre-fetched artifacts.
set -euo pipefail

VERSION="${1:?version required}"
ARCH="${2:?arch required (x86_64 or aarch64)}"
STAGE_IN="${3:?input staging dir with bin/ and py_modules/ required}"
OUT_DIR="${4:?output dir required}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PKG_ROOT="$WORK/pkg"
UD="$PKG_ROOT/userdata"
mkdir -p \
  "$UD/system/hyperled/bin" \
  "$UD/system/hyperled/py_modules" \
  "$UD/system/services" \
  "$UD/system/configs/emulationstation/scripts/game-start" \
  "$UD/system/configs/emulationstation/scripts/game-end" \
  "$UD/system/configs/emulationstation/scripts/screensaver-start" \
  "$UD/roms/ports"

cp -a "$STAGE_IN/py_modules/." "$UD/system/hyperled/py_modules/"
cp -a "$STAGE_IN/bin/." "$UD/system/hyperled/bin/"
cp "$ROOT_DIR/batocera/batocera.py" "$UD/system/hyperled/batocera.py"
cp "$ROOT_DIR/package.json" "$UD/system/hyperled/package.json"
cp "$ROOT_DIR/LICENSE" "$UD/system/hyperled/LICENSE"
cp "$ROOT_DIR/batocera/services/hyperled" "$UD/system/services/hyperled"
cp "$ROOT_DIR/batocera/scripts/game-start/hyperled.sh" "$UD/system/configs/emulationstation/scripts/game-start/hyperled.sh"
cp "$ROOT_DIR/batocera/scripts/game-end/hyperled.sh" "$UD/system/configs/emulationstation/scripts/game-end/hyperled.sh"
cp "$ROOT_DIR/batocera/scripts/screensaver-start/hyperled.sh" "$UD/system/configs/emulationstation/scripts/screensaver-start/hyperled.sh"
cp "$ROOT_DIR/batocera/ports/HyperLED.sh" "$UD/roms/ports/HyperLED.sh"

find "$UD" -type d -exec chmod 755 {} +
chmod +x \
  "$UD/system/hyperled/batocera.py" \
  "$UD/system/hyperled/bin/hyperled-bridge" \
  "$UD/system/services/hyperled" \
  "$UD/system/configs/emulationstation/scripts/game-start/hyperled.sh" \
  "$UD/system/configs/emulationstation/scripts/game-end/hyperled.sh" \
  "$UD/system/configs/emulationstation/scripts/screensaver-start/hyperled.sh" \
  "$UD/roms/ports/HyperLED.sh"

mkdir -p "$OUT_DIR"

# 1. Portable Batocera tarball (extracts into /userdata/)
tar -C "$UD" --owner=0 --group=0 -czf "$OUT_DIR/HyperLED-batocera-${VERSION}-linux-${ARCH}.tar.gz" system roms

# 2. Batocera Store pacman package (.pkg.tar.zst — Batocera pacman uses RootDir=/ with --overwrite 'userdata/*')
INSTALLED_SIZE="$(du -sb "$UD" | awk '{print $1}')"
BUILD_DATE="$(date +%s)"
cat > "$PKG_ROOT/.PKGINFO" << EOF
pkgname = hyperled
pkgver = ${VERSION}-1
pkgdesc = Zero-copy DRM/KMS ambilight capture and HyperHDR LED control for Batocera Linux
url = https://github.com/wholee/HyperLED
builddate = ${BUILD_DATE}
packager = HyperLED CI <noreply@github.com>
size = ${INSTALLED_SIZE}
arch = ${ARCH}
license = MIT
group = sys-services
EOF
cp "$ROOT_DIR/batocera/pacman/hyperled.install" "$PKG_ROOT/.INSTALL"

PKG_FILE="$OUT_DIR/hyperled-${VERSION}-1-${ARCH}.pkg.tar.zst"
tar -C "$PKG_ROOT" --owner=0 --group=0 --zstd -cf "$PKG_FILE" .PKGINFO .INSTALL userdata
echo "Built: $PKG_FILE"
