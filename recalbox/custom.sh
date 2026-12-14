#!/bin/sh
# Recalbox /recalbox/share/system/custom.sh launcher snippet for HyperLED
HYPERLED_DIR="/recalbox/share/system/hyperled"
CONFIG_DIR="/recalbox/share/system/configs/hyperled"
RUNTIME_DIR="/recalbox/share/system/configs/hyperled/runtime"
LOG_FILE="/recalbox/share/system/logs/hyperled.log"
PID_FILE="/var/run/hyperled.pid"

case "${1:-start}" in
    start)
        if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
            exit 0
        fi
        mkdir -p "$CONFIG_DIR" "$RUNTIME_DIR" "$(dirname "$LOG_FILE")"
        chmod 700 "$RUNTIME_DIR" 2>/dev/null || true
        export QT_QPA_PLATFORM="offscreen"
        python3 "$HYPERLED_DIR/batocera.py" \
            --plugin-dir "$HYPERLED_DIR" \
            --config-dir "$CONFIG_DIR" \
            --runtime-dir "$RUNTIME_DIR" \
            --appliance-conf "/recalbox/share/system/recalbox.conf" \
            --web-host "0.0.0.0" \
            >>"$LOG_FILE" 2>&1 &
        echo $! > "$PID_FILE"
        ;;
    stop)
        if [ -f "$PID_FILE" ]; then
            PID="$(cat "$PID_FILE")"
            if kill -0 "$PID" 2>/dev/null; then
                kill -TERM "$PID" 2>/dev/null || true
                i=0
                while [ "$i" -lt 80 ]; do
                    kill -0 "$PID" 2>/dev/null || break
                    sleep 0.1
                    i=$((i + 1))
                done
                if kill -0 "$PID" 2>/dev/null; then
                    pkill -KILL -P "$PID" 2>/dev/null || true
                    kill -KILL "$PID" 2>/dev/null || true
                fi
            fi
            rm -f "$PID_FILE"
        fi
        ;;
    restart)
        "$0" stop
        "$0" start
        ;;
esac
