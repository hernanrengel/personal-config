#!/usr/bin/env bash
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/calendar_popup.pid"
if [ -f "$PIDFILE" ] && kill -0 "$(cat $PIDFILE)" 2>/dev/null; then
    kill "$(cat $PIDFILE)"
    rm -f "$PIDFILE"
else
    python3 ~/.local/bin/calendar_popup.py &
    echo $! > "$PIDFILE"
fi
