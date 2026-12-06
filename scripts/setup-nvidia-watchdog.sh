#!/usr/bin/env bash
# Instala la protección contra la caída de la NVIDIA del bus PCIe (G14 GA403WR, bug
# https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1415):
#   - udev: /dev/dri/amd-igpu para que Hyprland use solo la Radeon (AQ_DRM_DEVICES)
#   - nvidia-watchdog.service: avisa, intenta recuperar la GPU y bloquea la suspensión si no vuelve
#   - systemd: 20 s máximo de espera al apagar si algo queda trabado
# Uso: sudo ./setup-nvidia-watchdog.sh
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

[ "$(id -u)" -eq 0 ] || { echo -e "${RED}Córrelo con sudo${NC}"; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"

install -Dm644 "$REPO/etc/udev/rules.d/61-amd-igpu.rules"            /etc/udev/rules.d/61-amd-igpu.rules
install -Dm644 "$REPO/etc/systemd/system.conf.d/10-stop-timeout.conf" /etc/systemd/system.conf.d/10-stop-timeout.conf
install -Dm644 "$REPO/etc/systemd/system/nvidia-watchdog.service"     /etc/systemd/system/nvidia-watchdog.service
install -Dm755 "$REPO/usr/local/bin/nvidia-watchdog.sh"               /usr/local/bin/nvidia-watchdog.sh
echo -e "${GREEN}Archivos instalados${NC}"

udevadm control --reload
udevadm trigger --subsystem-match=drm
sleep 1
if [ -e /dev/dri/amd-igpu ]; then
    echo -e "${GREEN}/dev/dri/amd-igpu -> $(readlink /dev/dri/amd-igpu)${NC}"
else
    echo -e "${RED}No se creó /dev/dri/amd-igpu (Hyprland seguirá usando ambas GPUs)${NC}"
fi

systemctl daemon-reload
systemctl enable --now nvidia-watchdog.service
systemctl is-active --quiet nvidia-watchdog.service \
    && echo -e "${GREEN}nvidia-watchdog activo${NC}" \
    || echo -e "${RED}nvidia-watchdog no arrancó: journalctl -u nvidia-watchdog${NC}"

echo -e "${YELLOW}Falta: volver a Hybrid con SUPER+SHIFT+G (cierra sesión) para que Hyprland use solo la Radeon.${NC}"
