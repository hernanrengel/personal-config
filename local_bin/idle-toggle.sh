#!/usr/bin/env bash
# idle-toggle.sh — Modo cafeína: evita que la pantalla se atenúe/apague en reposo.
#   brosso3d: desactiva hypridle por completo (tampoco bloquea).
#   otros (work, BYOD): solo mantiene el bloqueo a los 10 min (hypridle-lock-only.conf).
# Uso: idle-toggle.sh --toggle | --status   (status imprime "on" u "off")

STATE="${XDG_RUNTIME_DIR:-/tmp}/idle-inhibit"
LOCK_ONLY_CONF="$HOME/.config/hypr/hypridle-lock-only.conf"

start_hypridle() {
    pkill -x -u "$USER" hypridle
    sleep 0.3
    setsid -f hypridle "$@" >/dev/null 2>&1 < /dev/null
}

case "$1" in
    --status)
        [ -f "$STATE" ] && echo on || echo off
        ;;
    --toggle)
        if [ -f "$STATE" ]; then
            rm -f "$STATE"
            start_hypridle
            notify-send -a "Reposo" "󰾪  Cafeína desactivada" "La pantalla vuelve a atenuarse y apagarse en reposo"
        else
            touch "$STATE"
            if [ "$USER" = "brosso3d" ]; then
                pkill -x -u "$USER" hypridle
                notify-send -a "Reposo" "󰅶  Cafeína activada" "Sin atenuar, apagar ni bloquear la pantalla"
            else
                start_hypridle -c "$LOCK_ONLY_CONF"
                notify-send -a "Reposo" "󰅶  Cafeína activada" "La pantalla no se apaga; el bloqueo a los 10 min se mantiene"
            fi
        fi
        ;;
    *)
        echo "Uso: $0 --toggle | --status" >&2
        exit 1
        ;;
esac
