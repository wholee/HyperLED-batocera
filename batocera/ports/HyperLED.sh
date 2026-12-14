#!/bin/bash
# /userdata/roms/ports/HyperLED.sh — EmulationStation Ports companion screen
# Displays a scannable ASCII QR code + LAN URL + 6-digit fallback PIN, or opens
# a Flatpak browser in kiosk mode if installed.

set -u
export TERM="${TERM:-xterm-256color}"

python3 - << 'PY'
import json
import sys
import urllib.request
from pathlib import Path

sys.path.insert(0, "/userdata/system/hyperled/py_modules")

def _find_pin_file():
    import os
    try:
        with urllib.request.urlopen("http://127.0.0.1:8095/api/auth/status", timeout=3) as resp:
            status = json.loads(resp.read().decode("utf-8", errors="replace") or "{}")
            hint = str(status.get("pin_hint_path") or "").strip()
            if hint and Path(hint).is_file():
                return Path(hint)
    except Exception:
        pass
    candidates = []
    xdg_rt = os.environ.get("XDG_RUNTIME_DIR", "").strip()
    if xdg_rt:
        candidates.append(Path(xdg_rt) / "hyperled" / "webui-pin.txt")
    candidates.append(Path(f"/tmp/hyperled-{os.getuid()}") / "webui-pin.txt")
    candidates.append(Path("/tmp/hyperled-0/webui-pin.txt"))
    for cand in candidates:
        if cand.is_file():
            return cand
    return None

def fetch_qr():
    pin_file = _find_pin_file()
    if not pin_file:
        return None
    pin = pin_file.read_text(encoding="utf-8").strip()
    import http.cookiejar
    cj = http.cookiejar.CookieJar()
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
    req = urllib.request.Request(
        "http://127.0.0.1:8095/api/auth/pin",
        data=json.dumps({"pin": pin}).encode(),
        headers={"Content-Type": "application/json", "Origin": "http://127.0.0.1:8095"},
    )
    op.open(req, timeout=3)
    rpc = urllib.request.Request(
        "http://127.0.0.1:8095/api/rpc",
        data=json.dumps({"method": "get_web_ui_qr_info", "args": ["led-hardware", True]}).encode(),
        headers={"Content-Type": "application/json", "Origin": "http://127.0.0.1:8095"},
    )
    return json.loads(op.open(rpc, timeout=3).read()).get("result")

try:
    info = fetch_qr()
except Exception as e:
    print(f"HyperLED service not reachable on http://127.0.0.1:8095 ({e})")
    print("Enable 'hyperled' in System Settings -> Services first.")
    sys.exit(0)

if not info:
    print("HyperLED PIN file not found. Is the hyperled service running?")
    sys.exit(0)

from hyperled_core import generate_qr_matrix
mat = generate_qr_matrix(info["lan_url"])
print("\n  HyperLED Web UI — Scan with your phone on the same Wi-Fi:\n")
# Render compact UTF-8 half-block QR code for terminal/TV readability
pad = 2
size = len(mat)
padded = [[False] * (size + 2 * pad) for _ in range(size + 2 * pad)]
for r in range(size):
    for c in range(size):
        padded[r + pad][c + pad] = mat[r][c]
for r in range(0, len(padded), 2):
    row1 = padded[r]
    row2 = padded[r + 1] if r + 1 < len(padded) else [False] * len(row1)
    line = []
    for a, b in zip(row1, row2):
        # Inverted (white background on dark terminal)
        if not a and not b:
            line.append("█")
        elif not a and b:
            line.append("▀")
        elif a and not b:
            line.append("▄")
        else:
            line.append(" ")
    print("  " + "".join(line))
print(f"\n  URL: {info['base_url']}")
print(f"  Fallback 6-digit PIN: {info['pin']}")
print("  Press Enter or Ctrl+C to return to EmulationStation.\n")
PY

read -r -t 60 _ || true
