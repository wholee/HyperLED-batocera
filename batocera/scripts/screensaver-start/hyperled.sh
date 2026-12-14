#!/bin/bash
# EmulationStation screensaver-start hook: restores Global profile.
curl -sf --max-time 1 -X POST -H "Content-Type: application/json" -d '{"event":"screensaver-start"}' "http://127.0.0.1:8095/api/batocera_event" >/dev/null 2>&1 || true
exit 0
