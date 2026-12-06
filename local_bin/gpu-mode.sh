#!/usr/bin/env bash
# Alterna la GPU entre Integrated (NVIDIA apagada, uso diario) y Hybrid (para jugar).
# En Integrated el HDMI no funciona (va por la NVIDIA): conecta el monitor por USB-C.
# Motivo: la RTX 5070 Ti se cae del bus PCIe al azar en Hybrid
# (https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1415).
set -euo pipefail

current="$(supergfxctl -g)"
case "${1:-toggle}" in
    integrated) target="Integrated" ;;
    hybrid)     target="Hybrid" ;;
    toggle)     [ "$current" = "Integrated" ] && target="Hybrid" || target="Integrated" ;;
    *) echo "uso: $(basename "$0") [integrated|hybrid|toggle]" >&2; exit 1 ;;
esac

if [ "$current" = "$target" ]; then
    notify-send -t 3000 "Modo GPU" "Ya estás en $target"
    exit 0
fi

# supergfxd solo espera 30 s a que se cierre la sesión (fijo en su código); si no,
# cancela el cambio. Por eso, tras confirmar, se cierra la sesión enseguida.
if [ "$target" = "Hybrid" ]; then
    info="NVIDIA activa (para jugar)"
else
    info="NVIDIA apagada (uso diario)"
fi
answer="$(printf 'Cerrar sesión y cambiar\nCancelar\n' | wofi --dmenu --prompt "GPU: $current → $target · $info" 2>/dev/null || true)"
[ "$answer" = "Cerrar sesión y cambiar" ] || exit 0

supergfxctl -m "$target"
notify-send -u critical -t 3000 "Modo GPU: $current → $target" "Cerrando sesión… vuelve a entrar al aparecer el login."
sleep 2
hyprctl dispatch "hl.dsp.exit()" >/dev/null
