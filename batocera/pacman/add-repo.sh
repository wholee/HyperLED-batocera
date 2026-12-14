#!/bin/bash
# Add the HyperLED custom Batocera Store (pacman) repository and refresh.
set -euo pipefail

PACMAN_CONF="/userdata/system/pacman/pacman.conf"
mkdir -p "$(dirname "$PACMAN_CONF")"
touch "$PACMAN_CONF"

if grep -q '^\[hyperled\]' "$PACMAN_CONF"; then
    echo "HyperLED pacman repository is already configured in $PACMAN_CONF"
else
    cat >> "$PACMAN_CONF" << 'EOF'

[hyperled]
SigLevel = Optional TrustAll
Server = https://wholee.github.io/HyperLED-batocera/batocera/$arch
EOF
    echo "Added [hyperled] repository to $PACMAN_CONF"
fi

if command -v batocera-store >/dev/null 2>&1; then
    batocera-store refresh || true
fi
echo "Done! Open Main Menu -> Updates & Downloads -> Content Downloader to install HyperLED."
