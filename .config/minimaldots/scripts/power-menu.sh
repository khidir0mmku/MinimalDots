#!/usr/bin/env bash
set -euo pipefail

options=(
  "󰌾  Lock"
  "󰐥  Shutdown"
  "󰍃  Logout"
  "󰤄  Sleep"
)

choice="$(printf '%s\n' "${options[@]}" | fuzzel --dmenu --prompt "Power ❯ " --lines 4 --width 24 || true)"
[[ -z "$choice" ]] && exit 0

case "$choice" in
  *"Lock"*)
    hyprlock
    ;;
  *"Shutdown"*)
    systemctl poweroff
    ;;
  *"Logout"*)
    hyprctl dispatch "hl.dsp.exit()" || loginctl terminate-session "${XDG_SESSION_ID:-}"
    ;;
  *"Sleep"*)
    if command -v hyprlock >/dev/null 2>&1; then
      pidof hyprlock >/dev/null 2>&1 || (nohup hyprlock >/dev/null 2>&1 &)
      sleep 0.3
    fi
    systemctl suspend
    ;;
esac
