#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   workspace-jump.sh         -> switch to the selected/typed workspace
#   workspace-jump.sh --move  -> move the active window to that workspace

MODE="focus"
if [[ "${1:-}" == "--move" ]]; then
  MODE="move"
  PROMPT="Move to WS (1-30) ❯ "
else
  PROMPT="Workspace (1-30) ❯ "
fi

# Suggested list 1-30 (you can still type any positive number in Fuzzel)
suggestions="$(seq 1 30)"

input="$(printf '%s\n' "$suggestions" | fuzzel --dmenu --prompt "$PROMPT" --lines 10 --width 26 || true)"
input="${input//[[:space:]]/}"
[[ -z "$input" ]] && exit 0

if ! [[ "$input" =~ ^[1-9][0-9]*$ ]]; then
  command -v notify-send >/dev/null 2>&1 && notify-send -u low "MinimalDots" "Invalid workspace number: $input" 2>/dev/null || true
  exit 1
fi

if [[ "$MODE" == "move" ]]; then
  err="$(hyprctl dispatch "hl.dsp.window.move({ workspace = $input, follow = true })" 2>&1)" || {
    command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "Failed to move window to WS $input: $err" 2>/dev/null || true
    exit 1
  }
else
  err="$(hyprctl dispatch "hl.dsp.focus({ workspace = $input })" 2>&1)" || {
    command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "Failed to switch to WS $input: $err" 2>/dev/null || true
    exit 1
  }
fi
