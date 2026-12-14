#!/bin/bash
# EmulationStation game-end hook: restores Global profile on exit to ES menu.
curl -sf --max-time 1 -X POST -H "Content-Type: application/json" -d '{"event":"game-end"}' "http://127.0.0.1:8095/api/batocera_event" >/dev/null 2>&1 || true
exit 0
