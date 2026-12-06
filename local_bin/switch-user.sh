#!/usr/bin/env bash
# switch-user.sh — Locks the current session and shows the SDDM greeter to log in as another user.

LOG="${XDG_RUNTIME_DIR:-/tmp}/switch-user.log"
exec >>"$LOG" 2>&1
echo "[$(date '+%F %T')] switch requested"

pidof hyprlock >/dev/null || setsid -f hyprlock >/dev/null 2>&1
sleep 1

dbus-send --system --print-reply --dest=org.freedesktop.DisplayManager \
    /org/freedesktop/DisplayManager/Seat0 org.freedesktop.DisplayManager.Seat.SwitchToGreeter
