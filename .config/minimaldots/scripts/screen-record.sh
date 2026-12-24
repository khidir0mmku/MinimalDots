#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Screen Recorder toggle (wf-recorder + slurp + pactl)
# Usage:
#   screen-record.sh                    -> Stop if recording, else 2-step Fuzzel menu
#   screen-record.sh --fullscreen       -> Record fullscreen (no sound)
#   screen-record.sh --area             -> Record selected area (no sound)
#   screen-record.sh --fullscreen-audio -> Record fullscreen (internal audio)
#   screen-record.sh --area-audio       -> Record selected area (internal audio)
#   screen-record.sh --stop             -> Stop active recording

SAVE_DIR="${RECORDING_DIR:-$HOME/Videos/Recordings}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
STATE_FILE="$STATE_DIR/recording-file"
MODULES_FILE="$STATE_DIR/recording-modules"
mkdir -p "$SAVE_DIR" "$STATE_DIR"

notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "Screen Recorder" "$msg" 2>/dev/null || true
  fi
}

cleanup_audio_modules() {
  if [[ ! -f "$MODULES_FILE" ]]; then
    return 0
  fi
  if command -v pactl >/dev/null 2>&1; then
    local id
    while IFS= read -r id; do
      [[ -n "$id" ]] && pactl unload-module "$id" >/dev/null 2>&1 || true
    done < "$MODULES_FILE"
  fi
  rm -f "$MODULES_FILE"
}

get_default_sink_monitor() {
  local sink
  sink="$(pactl get-default-sink 2>/dev/null || true)"
  [[ -n "$sink" ]] && printf '%s.monitor\n' "$sink"
}

get_default_mic_source() {
  local src
  src="$(pactl get-default-source 2>/dev/null || true)"
  if [[ -z "$src" || "$src" == *.monitor ]]; then
    src="$(pactl list short sources 2>/dev/null | awk '$2 !~ /\.monitor$/ {print $2; exit}' || true)"
  fi
  [[ -n "$src" ]] && printf '%s\n' "$src"
}

stop_recording() {
  if ! pgrep -x wf-recorder >/dev/null 2>&1; then
    rm -f "$STATE_FILE"
    cleanup_audio_modules
    notify low "No active recording."
    return 0
  fi

  pkill -INT -x wf-recorder || true
  for _ in $(seq 1 30); do
    pgrep -x wf-recorder >/dev/null 2>&1 || break
    sleep 0.1
  done

  cleanup_audio_modules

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
  local audio_mode="$2"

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

  cleanup_audio_modules

  local audio_note=""
  case "$audio_mode" in
    none)
      audio_note=" (no sound)"
      ;;
    internal)
      if command -v pactl >/dev/null 2>&1; then
        local monitor
        monitor="$(get_default_sink_monitor)"
        if [[ -z "$monitor" ]]; then
          notify critical "No default internal audio output found."
          exit 1
        fi
        args+=(--audio="$monitor")
      else
        args+=(-a)
      fi
      audio_note=" (internal audio)"
      ;;
    mic)
      if command -v pactl >/dev/null 2>&1; then
        local mic
        mic="$(get_default_mic_source)"
        if [[ -z "$mic" ]]; then
          notify critical "No microphone input found."
          exit 1
        fi
        args+=(--audio="$mic")
      else
        notify critical "'pactl' not found. Cannot select microphone."
        exit 1
      fi
      audio_note=" (microphone)"
      ;;
    both)
      if ! command -v pactl >/dev/null 2>&1; then
        notify critical "'pactl' not found. Cannot mix internal audio and microphone."
        exit 1
      fi
      local monitor mic
      monitor="$(get_default_sink_monitor)"
      mic="$(get_default_mic_source)"
      if [[ -z "$monitor" || -z "$mic" ]]; then
        notify critical "Both internal audio output and microphone are required."
        exit 1
      fi
      local mix_sink="minimaldots_rec_mix"
      local m_null m_sys m_mic
      m_null="$(pactl load-module module-null-sink "sink_name=${mix_sink}" "sink_properties=device.description=MinimalDots_Recorder_Mix" 2>/dev/null || true)"
      if [[ -z "$m_null" ]]; then
        notify critical "Failed to create audio mix sink."
        exit 1
      fi
      m_sys="$(pactl load-module module-loopback "source=${monitor}" "sink=${mix_sink}" "latency_msec=20" 2>/dev/null || true)"
      m_mic="$(pactl load-module module-loopback "source=${mic}" "sink=${mix_sink}" "latency_msec=20" 2>/dev/null || true)"
      printf '%s\n' "$m_mic" "$m_sys" "$m_null" > "$MODULES_FILE"
      if [[ -z "$m_sys" || -z "$m_mic" ]]; then
        cleanup_audio_modules
        notify critical "Failed to link internal audio and microphone."
        exit 1
      fi
      args+=(--audio="${mix_sink}.monitor")
      audio_note=" (internal + microphone)"
      ;;
  esac

  local out="$SAVE_DIR/recording-$(date +%Y-%m-%d_%H-%M-%S).mp4"
  args+=(-f "$out")

  echo "$out" > "$STATE_FILE"
  nohup setsid wf-recorder "${args[@]}" </dev/null >/dev/null 2>&1 &
  disown || true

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
    start_recording area none
    exit 0
    ;;
  --fullscreen|--full)
    start_recording full none
    exit 0
    ;;
  --area-audio)
    start_recording area internal
    exit 0
    ;;
  --fullscreen-audio|--full-audio)
    start_recording full internal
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
  start_recording full none
  exit 0
fi

mode_options=(
  "󰹑  Full Screen"
  "󰩭  Area"
)

mode_choice="$(printf '%s\n' "${mode_options[@]}" | fuzzel --dmenu --prompt "Screen Recorder ❯ " --lines "${#mode_options[@]}" --width 30 || true)"
[[ -z "$mode_choice" ]] && exit 0

case "$mode_choice" in
  "󰹑  Full Screen")
    selected_mode="full"
    ;;
  "󰩭  Area")
    selected_mode="area"
    ;;
  *)
    exit 0
    ;;
esac

audio_options=(
  "󰝟  No sound"
  "󰓃  Internal"
  "󰍬  Microphone"
  "󰋋  Keduanya"
)

audio_choice="$(printf '%s\n' "${audio_options[@]}" | fuzzel --dmenu --prompt "Audio ❯ " --lines "${#audio_options[@]}" --width 30 || true)"
[[ -z "$audio_choice" ]] && exit 0

case "$audio_choice" in
  "󰝟  No sound")
    start_recording "$selected_mode" none
    ;;
  "󰓃  Internal")
    start_recording "$selected_mode" internal
    ;;
  "󰍬  Microphone")
    start_recording "$selected_mode" mic
    ;;
  "󰋋  Keduanya")
    start_recording "$selected_mode" both
    ;;
esac
