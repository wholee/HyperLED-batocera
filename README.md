# HyperLED for Batocera, Recalbox & LibreELEC

Zero-copy DRM/KMS ambient lighting for bare-metal retro-gaming and media Linux appliances (`x86_64` & `aarch64`), pairing [`wholee/HyperLED-core`](https://github.com/wholee/HyperLED-core) (Local Web UI `:8095` & wrapper daemon) and [`wholee/HyperLED-bridge`](https://github.com/wholee/HyperLED-bridge) (`hyperled-bridge-kms`) with the stripped-down headless **HyperHDR** engine in [`wholee/HyperLED-hyperhdr`](https://github.com/wholee/HyperLED-hyperhdr) (derived from upstream [HyperHDR](https://github.com/awawa-dev/HyperHDR)).

> For full documentation, LED hardware setup, FAQ, screenshots, and bug reports, see the **[HyperLED Master Hub](https://github.com/wholee/HyperLED)**.

## Batocera Linux Installation

### Option 1: Custom Batocera Store (`pacman` / Content Downloader)
Add the `[hyperled]` repository via SSH/F1 terminal:
```bash
curl -fsSL https://wholee.github.io/HyperLED-batocera/batocera/add-repo.sh | bash
```
Or append to `\\BATOCERA\share\system\pacman\pacman.conf`:
```ini
[hyperled]
SigLevel = Optional TrustAll
Server = https://wholee.github.io/HyperLED-batocera/batocera/$arch
```
Then open **Main Menu → Updates & Downloads → Content Downloader → HyperLED → Install**, and enable **`hyperled`** under **System Settings → Services**.

### Option 2: Portable Tarball
Extract `HyperLED-batocera-<ver>-linux-<arch>.tar.gz` into `/userdata/` and enable the service (`batocera-services enable hyperled && batocera-services start hyperled`).

Open **`http://batocera.local:8095`** from your phone or PC, or launch **Ports → HyperLED** on your TV to scan the QR code.

## Recalbox Installation (`x86_64` & `aarch64`)
Extract `HyperLED-recalbox-<ver>-linux-<arch>.tar.gz` and run `./install.sh` (installs under `/recalbox/share/system/hyperled` and hooks `/recalbox/share/system/custom.sh`).

## LibreELEC Installation (`x86_64`)
Download `service.hyperled-<ver>-x86_64.zip` from [Releases](https://github.com/wholee/HyperLED-batocera/releases) and install via **Kodi → Add-ons → Install from zip file**. Includes DRM video overlay plane capture for Kodi DRM Prime playback.

## Hardware Compatibility
- **Tier 1:** `x86_64` with Mesa / DRM-KMS (Mini PCs, HTPCs, Steam Deck, handhelds).
- **Tier 2:** `aarch64` with mainline Mesa DRM/KMS (Raspberry Pi 4/5, RK3588, Odroid).
- **Unsupported:** 32-bit ARM (`armv7l`) and proprietary Mali/Amlogic BSP kernels (CoreELEC).
