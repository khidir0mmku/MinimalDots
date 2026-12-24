#!/usr/bin/env bash
set -euo pipefail

options=(
  "󰌾  Lock"
  "󰜉  Restart"
  "󰐥  Shutdown"
  "󰍃  Logout"
  "󰤄  Sleep"
)

choice="$(printf '%s\n' "${options[@]}" | fuzzel --dmenu --prompt "Power ❯ " --lines "${#options[@]}" --width 24 || true)"
[[ -z "$choice" ]] && exit 0

case "$choice" in
  *"Lock"*)
    hyprlock
    ;;
  *"Restart"*|*"Reboot"*)
    systemctl reboot
    ;;
  *"Shutdown"*)
    systemctl poweroff
    ;;
  *"Logout"*)
    hyprctl dispatch "hl.dsp.exit()" || loginctl terminate-session "${XDG_SESSION_ID:-}"
    ;;
  *"Sleep"*)
    if ! pidof hypridle >/dev/null 2>&1 && command -v hyprlock >/dev/null 2>&1; then
      if ! pidof hyprlock >/dev/null 2>&1; then
        nohup hyprlock >/dev/null 2>&1 &
        for _ in $(seq 1 15); do
          pidof hyprlock >/dev/null 2>&1 && break
          sleep 0.1
        done
      fi
    fi
    systemctl suspend
    ;;
esac
