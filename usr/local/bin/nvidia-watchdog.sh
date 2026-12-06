#!/usr/bin/env bash
# Vigila el kernel por "pciehp: Slot(0-2): Link Down" (la RTX 5070 Ti cayéndose del bus,
# https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1415). Al detectarlo:
#   1. avisa al usuario,
#   2. intenta recuperarla reescaneando el bus PCIe,
#   3. bloquea la suspensión mientras tanto (suspender con la GPU caída cuelga la máquina)
#      y solo la libera si la GPU vuelve.
# Los cambios de modo de supergfxd quitan la GPU por sysfs y no generan "Link Down".
set -uo pipefail

GPU="0000:64:00.0"
USER_NAME="brosso3d"
USER_ID="$(id -u "$USER_NAME")"

notify() {
    local urgency="$1" title="$2" body="$3"
    runuser -u "$USER_NAME" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$USER_ID/bus" \
        notify-send -u "$urgency" -a "NVIDIA" "$title" "$body" 2>/dev/null || true
}

gpu_ok() {
    [ -e "/sys/bus/pci/devices/$GPU" ] && timeout 15 nvidia-smi -L >/dev/null 2>&1
}

recover() {
    if [ "$(supergfxctl -g 2>/dev/null)" = "Integrated" ]; then
        echo "Link Down en modo Integrated: se ignora (la NVIDIA debe estar apagada)"
        return 0
    fi
    echo "Link Down detectado: intentando recuperar $GPU"
    # Bloquear la suspensión ANTES de tocar nada: si un paso se traba en el kernel
    # (procesos en estado D por la GPU caída), la protección ya quedó puesta.
    systemd-inhibit --what=sleep --who="nvidia-watchdog" --why="NVIDIA caída del bus: reinicia" \
        sleep infinity &
    local inhibit_pid=$!
    notify critical "La NVIDIA se cayó del bus" "Tu sesión sigue bien. Intentando recuperarla…"
    sleep 3
    for attempt in 1 2 3; do
        [ -e "/sys/bus/pci/devices/$GPU" ] && echo 1 > "/sys/bus/pci/devices/$GPU/remove" 2>/dev/null
        sleep 2
        echo 1 > /sys/bus/pci/rescan
        sleep 5
        if gpu_ok; then
            echo "Recuperada en el intento $attempt"
            pkill -P "$inhibit_pid" 2>/dev/null; kill "$inhibit_pid" 2>/dev/null
            notify normal "NVIDIA recuperada" "Volvió sin reiniciar (intento $attempt)."
            return 0
        fi
    done
    echo "No se pudo recuperar; la suspensión queda bloqueada hasta reiniciar"
    notify critical "NVIDIA sin recuperar" "Guarda tu trabajo y reinicia cuando puedas. La suspensión queda bloqueada (con la GPU caída se colgaría)."
    return 1
}

journalctl -k -f -n 0 -o cat | while read -r line; do
    case "$line" in
        *"pciehp: Slot(0-2): Link Down"*) recover ;;
    esac
done
