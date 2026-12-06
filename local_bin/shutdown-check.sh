#!/usr/bin/env bash
# Detecta si la batería se vació mientras la laptop "estaba apagada".
# Lee el registro que deja /usr/lib/systemd/system-shutdown/debug-shutdown.sh
# y lo compara con el arranque actual. Corre solo al iniciar sesión
# (shutdown-check.service) o a mano: shutdown-check.sh
set -euo pipefail

GREEN='\033[0;32m'; BLUE='\033[0;34m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

SHUT_LOG=/var/log/shutdown-debug.log
STATE_DIR="$HOME/.local/state"
REPORT_LOG="$STATE_DIR/shutdown-check.log"
BAT=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1)
mkdir -p "$STATE_DIR"

now=$(date +%s)
up=$(cut -d. -f1 /proc/uptime)
boot_ts=$(( now - up ))
cap_now=$(cat "$BAT/capacity")
ac_now=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo "?")

problems=()
lines=()

# 1) ¿Se reinició el reloj interno (RTC)? => la batería llegó a 0%
rtc_date=$(journalctl -k -b 0 --no-pager -o cat 2>/dev/null | grep -m1 -oP 'PM: RTC time: .*date: \K[0-9-]+' || true)
rtc_reset=no
if [[ -n "$rtc_date" ]]; then
    rtc_ts=$(date -d "$rtc_date" +%s)
    if (( boot_ts - rtc_ts > 2*86400 )); then
        rtc_reset=si
        problems+=("La batería llegó a 0% (el reloj interno se reinició a $rtc_date)")
    fi
fi

# 2) ¿El último apagado llegó al final? Comparar el fin del arranque anterior con el registro
prev_end=$(journalctl -b -1 -n1 --no-pager -o short-unix 2>/dev/null | tail -n1 | cut -d. -f1 || true)
hook_ran=desconocido
cap_off=""
usb_powered=no
if [[ ! -r "$SHUT_LOG" ]]; then
    lines+=("Aún no hay registro de apagados ($SHUT_LOG)")
else
    last_block=$(awk '/^=== INICIO/{b=""} {b=b $0 "\n"} END{printf "%s", b}' "$SHUT_LOG")
    start_iso=$(printf '%s' "$last_block" | grep -m1 -oP '^=== INICIO \K\S+' || true)
    start_ts=$( [[ -n "$start_iso" ]] && date -d "$start_iso" +%s || echo 0)
    if [[ -n "$prev_end" ]] && (( start_ts > 0 )) && (( prev_end - start_ts < 300 && start_ts - prev_end < 300 )); then
        if printf '%s' "$last_block" | grep -q '^=== FIN'; then
            hook_ran=si
        else
            hook_ran=incompleto
        fi
        cap_off=$(printf '%s' "$last_block" | grep -m1 -oP '^bateria: \K[0-9]+' || true)
        printf '%s' "$last_block" | grep -qE 'power_role=\[source\].*dispositivo_conectado=si' && usb_powered=si
    else
        hook_ran=no
    fi
fi

case "$hook_ran" in
    si)         lines+=("El apagado anterior llegó hasta el final") ;;
    incompleto) problems+=("El apagado anterior se cortó mientras escribía el registro") ;;
    no)         problems+=("El apagado anterior NO llegó al final (se colgó o se cortó la energía antes)") ;;
esac

# 3) Cuánto bajó la batería y en cuánto tiempo
if [[ -n "$prev_end" ]]; then
    off_min=$(( (boot_ts - prev_end) / 60 ))
    off_h=$(awk -v m="$off_min" 'BEGIN{printf "%.1f", m/60}')
    lines+=("Tiempo apagada: ${off_h} h")
    if [[ -n "$cap_off" ]]; then
        drop=$(( cap_off - cap_now ))
        lines+=("Batería al apagar: ${cap_off}%  ·  ahora: ${cap_now}% (cargador: $ac_now)")
        if (( off_min > 60 )); then
            rate=$(awk -v d="$drop" -v m="$off_min" 'BEGIN{printf "%.1f", d/(m/60)}')
            lines+=("Consumo apagada: ${rate}%/h (lo normal es < 0.1%/h)")
            if awk -v r="$rate" 'BEGIN{exit !(r > 1)}'; then
                problems+=("Bajó ${drop}% en ${off_h} h: la laptop siguió encendida o algo consumió energía")
            fi
        fi
    fi
fi
[[ "$usb_powered" == si ]] && lines+=("Al apagar, el USB-C estaba dando energía a un dispositivo (hub)")

# Informe
{
    echo "=== $(date -Is)"
    for l in "${lines[@]}"; do echo "  $l"; done
    for p in "${problems[@]}"; do echo "  PROBLEMA: $p"; done
} >> "$REPORT_LOG"

echo -e "${BLUE}== Revisión del último apagado ==${NC}"
for l in "${lines[@]}"; do echo -e "  ${GREEN}·${NC} $l"; done
if (( ${#problems[@]} == 0 )); then
    echo -e "  ${GREEN}Sin problemas detectados${NC}"
else
    for p in "${problems[@]}"; do echo -e "  ${RED}✗${NC} $p"; done
    if [[ "$rtc_reset" == si || "$hook_ran" == no ]]; then
        if [[ "$hook_ran" == desconocido ]]; then
            hint="No hay registro de ese apagado: no se puede saber la causa."
        elif [[ "$hook_ran" == no ]]; then
            hint="Probable causa: el apagado se colgó."
        elif [[ "$usb_powered" == si ]]; then
            hint="El apagado terminó bien; sospechoso: el hub USB-C conectado."
        else
            hint="El apagado terminó bien y sin hub: se encendió sola o la laptop no cortó la energía."
        fi
        echo -e "  ${YELLOW}$hint${NC}"
        problems+=("$hint")
    fi
    if command -v notify-send >/dev/null; then
        notify-send -u critical -i battery-caution "Problema con el último apagado" \
            "$(printf '%s\n' "${problems[@]}")" || true
    fi
fi
