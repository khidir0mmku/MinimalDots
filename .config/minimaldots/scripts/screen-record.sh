#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Screen Recorder toggle (wf-recorder + slurp)
# Usage:
#   screen-record.sh                   -> Stop if recording, else Fuzzel menu
#   screen-record.sh --area            -> Toggle recording of selected region
#   screen-record.sh --fullscreen      -> Toggle recording of fullscreen
#   screen-record.sh --area-audio      -> Toggle recording of region with audio
#   screen-record.sh --fullscreen-audio -> Toggle recording of fullscreen with audio
#   screen-record.sh --stop            -> Stop active recording

SAVE_DIR="${RECORDING_DIR:-$HOME/Videos/Recordings}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
STATE_FILE="$STATE_DIR/recording-file"
mkdir -p "$SAVE_DIR" "$STATE_DIR"

notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "Screen Recorder" "$msg" 2>/dev/null || true
  fi
}

stop_recording() {
  if ! pgrep -x wf-recorder >/dev/null 2>&1; then
    rm -f "$STATE_FILE"
    notify low "No active recording."
    return 0
  fi

  pkill -INT -x wf-recorder || true
  for _ in $(seq 1 30); do
    pgrep -x wf-recorder >/dev/null 2>&1 || break
    sleep 0.1
  done

  local saved=""
  if [[ -f "$STATE_FILE" ]]; then
    saved="$(cat "$STATE_FILE" 2>/dev/null || true)"
    rm -f "$STATE_FILE"
  fi

  if [[ -n "$saved" && -f "$saved" ]]; then
    notify normal "Recording saved:\n$(basename "$saved")"
  else
    notify normal "Recording stopped."
  fi
}

start_recording() {
  local mode="$1"
  local with_audio="$2"

  if ! command -v wf-recorder >/dev/null 2>&1; then
    notify critical "'wf-recorder' not found. Please install 'wf-recorder'."
    exit 1
  fi

  local args=()
  if [[ "$mode" == "area" ]]; then
    if ! command -v slurp >/dev/null 2>&1; then
      notify critical "'slurp' not found. Please install 'slurp'."
      exit 1
    fi
    local geom
    geom="$(slurp 2>/dev/null || true)"
    [[ -z "$geom" ]] && exit 0
    args+=(-g "$geom")
  fi

  if [[ "$with_audio" == "yes" ]]; then
    args+=(-a)
  fi

  local out="$SAVE_DIR/recording-$(date +%Y-%m-%d_%H-%M-%S).mp4"
  args+=(-f "$out")

  echo "$out" > "$STATE_FILE"
  nohup setsid wf-recorder "${args[@]}" </dev/null >/dev/null 2>&1 &
  disown || true

  local audio_note=""
  [[ "$with_audio" == "yes" ]] && audio_note=" (with audio)"
  notify normal "Recording started${audio_note}.\nPress Shift+Print to stop."
}

if [[ "${1:-}" == "--stop" ]]; then
  stop_recording
  exit 0
fi

# Always act as a toggle when wf-recorder is already running
if pgrep -x wf-recorder >/dev/null 2>&1; then
  stop_recording
  exit 0
fi

case "${1:-}" in
  --area)
    start_recording area no
    exit 0
    ;;
  --fullscreen|--full)
    start_recording full no
    exit 0
    ;;
  --area-audio)
    start_recording area yes
    exit 0
    ;;
  --fullscreen-audio|--full-audio)
    start_recording full yes
    exit 0
    ;;
  "")
    ;;
  *)
    echo "Usage: screen-record.sh [--area | --fullscreen | --area-audio | --fullscreen-audio | --stop]" >&2
    exit 1
    ;;
esac

if ! command -v fuzzel >/dev/null 2>&1; then
  start_recording full no
  exit 0
fi

options=(
  "󰩭  Record Area"
  "󰹑  Record Fullscreen"
  "󰍬  Record Area (with Audio)"
  "󰍬  Record Fullscreen (with Audio)"
)

choice="$(printf '%s\n' "${options[@]}" | fuzzel --dmenu --prompt "Screen Recorder ❯ " --lines "${#options[@]}" --width 38 || true)"
[[ -z "$choice" ]] && exit 0

case "$choice" in
  "󰩭  Record Area")
    start_recording area no
    ;;
  "󰹑  Record Fullscreen")
    start_recording full no
    ;;
  "󰍬  Record Area (with Audio)")
    start_recording area yes
    ;;
  "󰍬  Record Fullscreen (with Audio)")
    start_recording full yes
    ;;
esac
