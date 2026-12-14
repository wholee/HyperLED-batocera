#!/bin/bash
# EmulationStation game-start hook: notifies HyperLED of active system & ROM.
# batocera-emulationstation (FileData.cpp) passes: $1=rom_path $2=rom_basename $3=game_name
ROM="${1:-}"
BASENAME="${2:-}"
ROMNAME="${3:-$BASENAME}"
PAYLOAD=$(python3 -c '
import json, os, sys
rom, base, name = sys.argv[1], sys.argv[2], sys.argv[3]
parts = [p for p in os.path.normpath(rom).split("/") if p] if rom else []
system = ""
if "roms" in parts:
    idx = parts.index("roms")
    if idx + 1 < len(parts):
        system = parts[idx + 1]
elif len(parts) >= 2:
    system = parts[-2]
print(json.dumps({"event": "game-start", "system": system, "rom": rom, "romname": name or base or os.path.basename(rom)}))
' "$ROM" "$BASENAME" "$ROMNAME" 2>/dev/null || true)
[ -n "$PAYLOAD" ] && curl -sf --max-time 1 -X POST -H "Content-Type: application/json" -d "$PAYLOAD" "http://127.0.0.1:8095/api/batocera_event" >/dev/null 2>&1 || true
exit 0
