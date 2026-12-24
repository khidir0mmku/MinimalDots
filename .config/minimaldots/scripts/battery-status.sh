#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Compact battery status for Hyprlock (prints nothing if no battery)
cap="$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1 || true)"
stat="$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1 || true)"
[[ -z "$cap" ]] && exit 0

if [[ "$stat" == "Charging" ]]; then
  icon="󰂄"
elif (( cap >= 90 )); then
  icon="󰁹"
elif (( cap >= 60 )); then
  icon="󰂀"
elif (( cap >= 30 )); then
  icon="󰁽"
else
  icon="󰁺"
fi

printf '%s  %s%%' "$icon" "$cap"
