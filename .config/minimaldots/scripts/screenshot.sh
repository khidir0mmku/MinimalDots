#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Screenshot utility (grim + slurp + wl-clipboard + satty)
# Usage:
#   screenshot.sh                           -> Fuzzel menu (Area / Fullscreen / Delay / Edit in Satty)
#   screenshot.sh [--delay N] --area        -> Capture selected region (save + copy)
#   screenshot.sh [--delay N] --fullscreen  -> Capture fullscreen (save + copy)
#   screenshot.sh [--delay N] --edit        -> Capture selected region and open in Satty
#   screenshot.sh [--delay N] --edit-full   -> Capture fullscreen and open in Satty

SAVE_DIR="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
mkdir -p "$SAVE_DIR"

DELAY=0
ACTION=""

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

capture_save_copy() {
  local mode="$1"
  local out="$SAVE_DIR/screenshot-$(date +%Y-%m-%d_%H-%M-%S).png"

  if [[ "$mode" == "area" ]]; then
    require_cmd slurp slurp
    local geom
    geom="$(slurp 2>/dev/null || true)"
    [[ -z "$geom" ]] && exit 0
    wait_delay "$DELAY"
    grim -g "$geom" "$out"
  else
    wait_delay "$DELAY"
    grim "$out"
  fi

  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy --type image/png < "$out"
    notify normal "Saved & copied to clipboard:\n$(basename "$out")"
  else
    notify normal "Saved:\n$(basename "$out")"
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
    require_cmd slurp slurp
    local geom
    geom="$(slurp 2>/dev/null || true)"
    [[ -z "$geom" ]] && exit 0
    wait_delay "$DELAY"
    grim -g "$geom" - | satty -f - --output-filename "$out"
  else
    wait_delay "$DELAY"
    grim - | satty -f - --output-filename "$out"
  fi
}

require_cmd grim grim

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
      echo "Usage: screenshot.sh [--delay N] [--area | --fullscreen | --edit | --edit-full]" >&2
      exit 1
      ;;
  esac
done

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
