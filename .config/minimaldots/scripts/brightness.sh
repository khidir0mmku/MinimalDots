#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Adjust screen brightness and send a notification
# Usage: brightness.sh up|down [step]

ACTION="${1:-}"
STEP="${2:-5%}"

if ! command -v brightnessctl >/dev/null 2>&1; then
  command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "'brightnessctl' is not installed." 2>/dev/null || true
  exit 1
fi

case "$ACTION" in
  up)
    brightnessctl -q set "${STEP}+"
    ;;
  down)
    brightnessctl -q set "${STEP}-"
    ;;
  *)
    echo "Usage: $(basename "$0") up|down [step]" >&2
    exit 1
    ;;
esac

# Read current brightness percentage
pct="$(brightnessctl -m | awk -F, '{gsub(/%/, "", $4); print $4; exit}')"
pct="${pct:-0}"

if (( pct <= 33 )); then
  icon="󰃞"
elif (( pct <= 66 )); then
  icon="󰃟"
else
  icon="󰃠"
fi

if command -v notify-send >/dev/null 2>&1; then
  notify-send \
    -a "MinimalDots" \
    -u low \
    -t 1500 \
    -h string:x-canonical-private-synchronous:brightness \
    -h int:value:"$pct" \
    "${icon}  Brightness" \
    "${pct}%" 2>/dev/null || true
fi
