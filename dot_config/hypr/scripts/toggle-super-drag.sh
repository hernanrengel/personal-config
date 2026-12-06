#!/usr/bin/env bash
# Toggle SUPER+mouse:272 movewindow for Hyprland (writes state file)
STATE_FILE="$HOME/.config/hypr/scripts/.super_drag_disabled"

BIND_KEYS="SUPER + mouse:272"
BIND_FULL="$BIND_KEYS (window.drag)"

unbind_move() { hyprctl eval "hl.unbind('$BIND_KEYS')" >/dev/null 2>&1 || true; }
bind_move()   { hyprctl eval "hl.bind('$BIND_KEYS', hl.dsp.window.drag(), { mouse = true })" >/dev/null 2>&1 || true; }

if [ -f "$STATE_FILE" ]; then
  # currently disabled -> enable
  bind_move
  rm -f "$STATE_FILE"
  notify-send "Hyprland" "SUPER+drag: ACTIVADO"
else
  # currently enabled -> disable
  mkdir -p "$(dirname "$STATE_FILE")"
  echo "$BIND_FULL" > "$STATE_FILE"
  unbind_move
  notify-send "Hyprland" "SUPER+drag: DESACTIVADO"
fi

pkill -RTMIN+6 waybar || true
