#!/bin/bash
# EmulationStation game-start hook: notifies HyperLED of active system & ROM.
SYSTEM="${1:-}"
ROM="${2:-}"
ROMNAME="${3:-$ROM}"
PAYLOAD=$(python3 -c 'import json,sys; print(json.dumps({"event":"game-start","system":sys.argv[1],"rom":sys.argv[2],"romname":sys.argv[3]}))' "$SYSTEM" "$ROM" "$ROMNAME" 2>/dev/null || true)
[ -n "$PAYLOAD" ] && curl -sf --max-time 1 -X POST -H "Content-Type: application/json" -d "$PAYLOAD" "http://127.0.0.1:8095/api/batocera_event" >/dev/null 2>&1 || true
exit 0
