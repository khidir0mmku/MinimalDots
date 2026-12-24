#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Adjust volume / mute and send a notification
# Usage: volume.sh up|down|mute|mic-mute [step]

ACTION="${1:-}"
STEP="${2:-5%}"

if ! command -v wpctl >/dev/null 2>&1; then
  command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "'wpctl' (wireplumber) is not installed." 2>/dev/null || true
  exit 1
fi

case "$ACTION" in
  up)
    wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ "${STEP}+"
    ;;
  down)
    wpctl set-volume @DEFAULT_AUDIO_SINK@ "${STEP}-"
    ;;
  mute)
    wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
    ;;
  mic-mute)
    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
    ;;
  *)
    echo "Usage: $(basename "$0") up|down|mute|mic-mute [step]" >&2
    exit 1
    ;;
esac

if ! command -v notify-send >/dev/null 2>&1; then
  exit 0
fi

if [[ "$ACTION" == "mic-mute" ]]; then
  mic_out="$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null || echo "Volume: 0.00")"
  pct="$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$mic_out")"
  if [[ "$mic_out" == *"[MUTED]"* ]]; then
    icon="󰍭"
    body="Muted"
  else
    icon="󰍬"
    body="Active (${pct}%)"
  fi
  notify-send \
    -a "MinimalDots" \
    -u low \
    -t 1500 \
    -h string:x-canonical-private-synchronous:mic \
    "${icon}  Microphone" \
    "$body" 2>/dev/null || true
  exit 0
fi

vol_out="$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo "Volume: 0.00")"
pct="$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$vol_out")"

if [[ "$vol_out" == *"[MUTED]"* ]]; then
  icon="󰝟"
  body="Muted (${pct}%)"
elif (( pct == 0 )); then
  icon="󰕿"
  body="0%"
elif (( pct <= 50 )); then
  icon="󰖀"
  body="${pct}%"
else
  icon="󰕾"
  body="${pct}%"
fi

notify-send \
  -a "MinimalDots" \
  -u low \
  -t 1500 \
  -h string:x-canonical-private-synchronous:volume \
  -h int:value:"$pct" \
  "${icon}  Volume" \
  "$body" 2>/dev/null || true
