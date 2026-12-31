#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Screenshot utility (grim + slurp + hyprpicker/wayfreeze + wl-clipboard + satty)
# Usage:
#   screenshot.sh                                                -> Fuzzel menu (Area / Fullscreen / Delay / Edit in Satty)
#   screenshot.sh [--delay N] [--freeze|--no-freeze] --area      -> Capture selected region (save + copy)
#   screenshot.sh [--delay N] --fullscreen                       -> Capture fullscreen (save + copy)
#   screenshot.sh [--delay N] [--freeze|--no-freeze] --edit      -> Capture selected region and open in Satty
#   screenshot.sh [--delay N] --edit-full                        -> Capture fullscreen and open in Satty
# Env:
#   SCREENSHOT_FREEZE=0 disables screen freeze during area selection

SAVE_DIR="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
mkdir -p "$SAVE_DIR"

DELAY=0
ACTION=""
FREEZE="${SCREENSHOT_FREEZE:-1}"
FREEZE_PID=""
FREEZE_MISSING=0
SELECTED_GEOM=""
FREEZE_PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/minimaldots-screenshot-freeze.pid"
TMP_FILES=()

unfreeze_screen() {
  if [[ -n "$FREEZE_PID" ]]; then
    local pid="$FREEZE_PID"
    FREEZE_PID=""
    kill "$pid" 2>/dev/null || true
    local i
    for ((i = 1; i <= 25; i++)); do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.02
    done
    if kill -0 "$pid" 2>/dev/null; then
      kill -9 "$pid" 2>/dev/null || true
    fi
    wait "$pid" 2>/dev/null || true
    if [[ -f "$FREEZE_PID_FILE" ]] && [[ "$(cat "$FREEZE_PID_FILE" 2>/dev/null || true)" == "$pid" ]]; then
      rm -f "$FREEZE_PID_FILE" 2>/dev/null || true
    fi
  fi
}

cleanup() {
  unfreeze_screen
  if [[ "${#TMP_FILES[@]}" -gt 0 ]]; then
    rm -f "${TMP_FILES[@]}" 2>/dev/null || true
  fi
}

trap cleanup EXIT
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM

cancel_active_freeze_if_running() {
  [[ -f "$FREEZE_PID_FILE" ]] || return 0
  local prev_pid
  prev_pid="$(tr -d '[:space:]' < "$FREEZE_PID_FILE" 2>/dev/null || true)"
  if [[ "$prev_pid" =~ ^[0-9]+$ ]] && kill -0 "$prev_pid" 2>/dev/null; then
    local comm
    comm="$(ps -p "$prev_pid" -o comm= 2>/dev/null | tr -d '[:space:]' || true)"
    if [[ "$comm" == "hyprpicker" || "$comm" == "wayfreeze" ]]; then
      pkill -x slurp 2>/dev/null || true
      kill "$prev_pid" 2>/dev/null || true
      rm -f "$FREEZE_PID_FILE"
      exit 0
    fi
  fi
  rm -f "$FREEZE_PID_FILE"
}

notify() {
  local urgency="$1"
  local msg="$2"
  local timeout="${3:-}"
  if command -v notify-send >/dev/null 2>&1; then
    if [[ -n "$timeout" ]]; then
      notify-send -u "$urgency" -t "$timeout" "Screenshot" "$msg" 2>/dev/null || true
    else
      notify-send -u "$urgency" "Screenshot" "$msg" 2>/dev/null || true
    fi
  fi
}

require_cmd() {
  local cmd="$1"
  local pkg="${2:-$1}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    notify critical "'$cmd' not found. Please install '$pkg'."
    exit 1
  fi
}

wait_delay() {
  local sec="${1:-0}"
  if [[ "$sec" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v s="$sec" 'BEGIN { exit !(s > 0) }'; then
    if command -v notify-send >/dev/null 2>&1 && awk -v s="$sec" 'BEGIN { exit !(s >= 2) }'; then
      notify low "Taking screenshot in ${sec}s..." 1200
    fi
    sleep "$sec"
  fi
}

wait_layer_gone() {
  local ns="$1"
  local max_tries="${2:-15}"
  local interval="${3:-0.02}"
  if command -v hyprctl >/dev/null 2>&1; then
    local i
    for ((i = 1; i <= max_tries; i++)); do
      hyprctl layers 2>/dev/null | grep -q "$ns" || break
      sleep "$interval"
    done
  else
    sleep 0.05
  fi
}

freeze_screen() {
  [[ "$FREEZE" == "1" ]] || return 0

  if command -v wayfreeze >/dev/null 2>&1; then
    local wf_help wf_args=()
    wf_help="$(wayfreeze --help 2>&1 || true)"
    if [[ "$wf_help" == *"--hide-cursor"* ]]; then
      wf_args+=(--hide-cursor)
    fi
    if [[ "$wf_help" == *"--after-freeze-cmd"* ]]; then
      local ready_file
      ready_file="$(mktemp /tmp/minimaldots-wf-ready-XXXXXX)"
      rm -f "$ready_file"
      TMP_FILES+=("$ready_file")
      wf_args+=(--after-freeze-cmd "touch '$ready_file'")
      wayfreeze "${wf_args[@]}" >/dev/null 2>&1 &
      FREEZE_PID=$!
      printf '%s\n' "$FREEZE_PID" > "$FREEZE_PID_FILE"
      local i
      for ((i = 1; i <= 75; i++)); do
        if ! kill -0 "$FREEZE_PID" 2>/dev/null; then
          wait "$FREEZE_PID" 2>/dev/null || true
          FREEZE_PID=""
          rm -f "$FREEZE_PID_FILE"
          return 0
        fi
        if [[ -f "$ready_file" ]]; then
          sleep 0.03
          break
        fi
        sleep 0.02
      done
    else
      wayfreeze "${wf_args[@]}" >/dev/null 2>&1 &
      FREEZE_PID=$!
      printf '%s\n' "$FREEZE_PID" > "$FREEZE_PID_FILE"
      sleep 0.15
    fi
    return 0
  fi

  if command -v hyprpicker >/dev/null 2>&1; then
    hyprpicker -r -z >/dev/null 2>&1 &
    FREEZE_PID=$!
    printf '%s\n' "$FREEZE_PID" > "$FREEZE_PID_FILE"
    if command -v hyprctl >/dev/null 2>&1; then
      local i
      for ((i = 1; i <= 50; i++)); do
        if ! kill -0 "$FREEZE_PID" 2>/dev/null; then
          wait "$FREEZE_PID" 2>/dev/null || true
          FREEZE_PID=""
          rm -f "$FREEZE_PID_FILE"
          return 0
        fi
        if hyprctl layers 2>/dev/null | grep -q "hyprpicker"; then
          break
        fi
        sleep 0.02
      done
      sleep 0.05
    else
      sleep 0.15
    fi
    return 0
  fi

  FREEZE_MISSING=1
  return 0
}

# Call directly (not inside $(...)) so FREEZE_PID remains tracked in the main shell
select_area_frozen() {
  require_cmd slurp slurp
  wait_delay "$DELAY"
  freeze_screen
  SELECTED_GEOM="$(slurp 2>/dev/null || true)"
  if [[ -z "$SELECTED_GEOM" ]]; then
    unfreeze_screen
    exit 0
  fi
  wait_layer_gone "selection" 15 0.02
  sleep 0.03
}

capture_save_copy() {
  local mode="$1"
  local out="$SAVE_DIR/screenshot-$(date +%Y-%m-%d_%H-%M-%S).png"

  if [[ "$mode" == "area" ]]; then
    select_area_frozen
    grim -g "$SELECTED_GEOM" "$out"
    unfreeze_screen
  else
    wait_delay "$DELAY"
    grim "$out"
  fi

  local tip=""
  if [[ "$FREEZE_MISSING" == "1" ]]; then
    tip="\nTip: install 'hyprpicker' to freeze screen during selection."
  fi

  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy --type image/png < "$out"
    notify normal "Saved & copied to clipboard:\n$(basename "$out")${tip}"
  else
    notify normal "Saved:\n$(basename "$out")${tip}"
  fi
}

capture_satty() {
  local mode="$1"
  local out="$SAVE_DIR/screenshot-$(date +%Y-%m-%d_%H-%M-%S).png"

  if ! command -v satty >/dev/null 2>&1; then
    notify low "'satty' not installed; saving & copying directly instead."
    capture_save_copy "$mode"
    exit 0
  fi

  if [[ "$mode" == "area" ]]; then
    select_area_frozen
    local tmp_img
    tmp_img="$(mktemp /tmp/minimaldots-screenshot-XXXXXX.png)"
    TMP_FILES+=("$tmp_img")
    grim -g "$SELECTED_GEOM" "$tmp_img"
    unfreeze_screen
    if [[ "$FREEZE_MISSING" == "1" ]]; then
      notify low "Install 'hyprpicker' to freeze screen during selection." 3000
    fi
    satty -f "$tmp_img" --output-filename "$out"
  else
    wait_delay "$DELAY"
    grim - | satty -f - --output-filename "$out"
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--delay)
      if [[ -z "${2:-}" || ! "${2:-}" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "Error: --delay requires a non-negative number of seconds." >&2
        exit 1
      fi
      DELAY="$2"
      shift 2
      ;;
    --freeze)
      FREEZE=1
      shift
      ;;
    --no-freeze)
      FREEZE=0
      shift
      ;;
    --area)
      ACTION="area"
      shift
      ;;
    --fullscreen|--full)
      ACTION="full"
      shift
      ;;
    --edit)
      ACTION="edit"
      shift
      ;;
    --edit-full)
      ACTION="edit-full"
      shift
      ;;
    *)
      echo "Usage: screenshot.sh [--delay N] [--freeze | --no-freeze] [--area | --fullscreen | --edit | --edit-full]" >&2
      exit 1
      ;;
  esac
done

cancel_active_freeze_if_running
require_cmd grim grim

case "$ACTION" in
  area)
    capture_save_copy area
    exit 0
    ;;
  full)
    capture_save_copy full
    exit 0
    ;;
  edit)
    capture_satty area
    exit 0
    ;;
  edit-full)
    capture_satty full
    exit 0
    ;;
esac

if ! command -v fuzzel >/dev/null 2>&1; then
  capture_save_copy area
  exit 0
fi

fuzzel_menu() {
  local prompt="$1"
  local lines="$2"
  local width="$3"
  shift 3
  printf '%s\n' "$@" | fuzzel --dmenu --namespace fuzzel-screenshot --prompt "$prompt" --lines "$lines" --width "$width" || true
}

wait_fuzzel_closed() {
  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if command -v hyprctl >/dev/null 2>&1; then
      hyprctl layers 2>/dev/null | grep -q "fuzzel" || break
    else
      pgrep -x fuzzel >/dev/null 2>&1 || break
    fi
    sleep 0.05
  done
  sleep 0.6
}

options=(
  "󰩭  Area"
  "󰹑  Full"
  "󰏫  Area (Edit)"
  "󰏫  Full (Edit)"
)

choice="$(fuzzel_menu "Screenshot ❯ " "${#options[@]}" 26 "${options[@]}")"
[[ -z "$choice" ]] && exit 0

delay_options=(
  "󰔟  No Delay"
  "󰔟  3s"
  "󰔟  5s"
  "󰔟  10s"
)

delay_choice="$(fuzzel_menu "Delay (s) ❯ " "${#delay_options[@]}" 26 "${delay_options[@]}")"
[[ -z "$delay_choice" ]] && exit 0

case "$delay_choice" in
  "󰔟  No Delay"|0|0s|no|No|NO|n|N|tidak|Tidak|TIDAK)
    DELAY=0
    ;;
  "󰔟  3s")
    DELAY=3
    ;;
  "󰔟  5s")
    DELAY=5
    ;;
  "󰔟  10s")
    DELAY=10
    ;;
  *)
    custom_delay="${delay_choice%s}"
    custom_delay="${custom_delay// /}"
    if [[ "$custom_delay" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
      DELAY="$custom_delay"
    else
      notify critical "Invalid delay: '$delay_choice'. Use seconds (e.g. 3 or 1.5)."
      exit 1
    fi
    ;;
esac

# Tunggu layer Fuzzel benar-benar hilang dari compositor sebelum grim mengambil gambar
wait_fuzzel_closed

case "$choice" in
  "󰩭  Area")
    capture_save_copy area
    ;;
  "󰹑  Full")
    capture_save_copy full
    ;;
  "󰏫  Area (Edit)")
    capture_satty area
    ;;
  "󰏫  Full (Edit)")
    capture_satty full
    ;;
esac
