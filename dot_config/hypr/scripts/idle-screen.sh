#!/usr/bin/env bash
# idle-screen.sh — acciones de pantalla para hypridle que solo aplican sin monitor externo.
# Con un monitor externo activo no se atenúa ni se apaga nada (el bloqueo sigue en hypridle.conf).
# Uso: idle-screen.sh dim | off | resume

INTERNAL="eDP-1"
FLAG="${XDG_RUNTIME_DIR:-/tmp}/idle-screen-dimmed"

has_external() {
    hyprctl monitors -j | jq -e --arg INTERNAL "$INTERNAL" '
        any(.[]; .name != $INTERNAL and .name != "FALLBACK" and (.name | startswith("HEADLESS") | not))
    ' >/dev/null
}

case "$1" in
    dim)
        has_external && exit 0
        brightnessctl -sd 'amdgpu_bl*' set 10% && touch "$FLAG"
        ;;
    off)
        has_external && exit 0
        hyprctl dispatch "hl.dsp.dpms({ action = 'off' })"
        ;;
    resume)
        hyprctl dispatch "hl.dsp.dpms({ action = 'on' })"
        # restaurar solo si fuimos nosotros quienes atenuamos (evita aplicar un brillo guardado viejo)
        if [ -f "$FLAG" ]; then
            brightnessctl -rd 'amdgpu_bl*'
            rm -f "$FLAG"
        fi
        ;;
    *)
        echo "Uso: $0 dim | off | resume" >&2
        exit 1
        ;;
esac
