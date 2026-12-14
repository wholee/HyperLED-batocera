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
mkdir -p \
  "$PKG_ROOT/system/hyperled/bin" \
  "$PKG_ROOT/system/hyperled/py_modules" \
  "$PKG_ROOT/system/services" \
  "$PKG_ROOT/system/configs/emulationstation/scripts/game-start" \
  "$PKG_ROOT/system/configs/emulationstation/scripts/game-end" \
  "$PKG_ROOT/system/configs/emulationstation/scripts/screensaver-start" \
  "$PKG_ROOT/roms/ports"

cp -a "$STAGE_IN/py_modules/." "$PKG_ROOT/system/hyperled/py_modules/"
cp -a "$STAGE_IN/bin/." "$PKG_ROOT/system/hyperled/bin/"
cp "$ROOT_DIR/batocera/batocera.py" "$PKG_ROOT/system/hyperled/batocera.py"
cp "$ROOT_DIR/package.json" "$PKG_ROOT/system/hyperled/package.json"
cp "$ROOT_DIR/LICENSE" "$PKG_ROOT/system/hyperled/LICENSE"
cp "$ROOT_DIR/batocera/services/hyperled" "$PKG_ROOT/system/services/hyperled"
cp "$ROOT_DIR/batocera/scripts/game-start/hyperled.sh" "$PKG_ROOT/system/configs/emulationstation/scripts/game-start/hyperled.sh"
cp "$ROOT_DIR/batocera/scripts/game-end/hyperled.sh" "$PKG_ROOT/system/configs/emulationstation/scripts/game-end/hyperled.sh"
cp "$ROOT_DIR/batocera/scripts/screensaver-start/hyperled.sh" "$PKG_ROOT/system/configs/emulationstation/scripts/screensaver-start/hyperled.sh"
cp "$ROOT_DIR/batocera/ports/HyperLED.sh" "$PKG_ROOT/roms/ports/HyperLED.sh"

chmod +x \
  "$PKG_ROOT/system/hyperled/batocera.py" \
  "$PKG_ROOT/system/hyperled/bin/hyperled-bridge" \
  "$PKG_ROOT/system/services/hyperled" \
  "$PKG_ROOT/system/configs/emulationstation/scripts/game-start/hyperled.sh" \
  "$PKG_ROOT/system/configs/emulationstation/scripts/game-end/hyperled.sh" \
  "$PKG_ROOT/system/configs/emulationstation/scripts/screensaver-start/hyperled.sh" \
  "$PKG_ROOT/roms/ports/HyperLED.sh"

mkdir -p "$OUT_DIR"

# 1. Portable Batocera tarball (extracts into /userdata/)
tar -C "$PKG_ROOT" -czf "$OUT_DIR/HyperLED-batocera-${VERSION}-linux-${ARCH}.tar.gz" system roms

# 2. Batocera Store pacman package (.pkg.tar.zst)
INSTALLED_SIZE="$(du -sb "$PKG_ROOT" | awk '{print $1}')"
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
tar -C "$PKG_ROOT" --zstd -cf "$PKG_FILE" .PKGINFO .INSTALL system roms
echo "Built: $PKG_FILE"
