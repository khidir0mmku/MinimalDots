#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Toggle Quickshell bar (show / hide)
QS_CONFIG="${HOME}/.config/quickshell/minimaldots"

if pgrep -x qs >/dev/null 2>&1; then
  pkill -x qs >/dev/null 2>&1 || true
else
  if ! command -v qs >/dev/null 2>&1; then
    command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "'qs' (Quickshell) is not installed." 2>/dev/null || true
    exit 1
  fi
  if [[ ! -d "$QS_CONFIG" ]]; then
    command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "Quickshell config not found: $QS_CONFIG" 2>/dev/null || true
    exit 1
  fi
  nohup setsid qs -p "$QS_CONFIG" </dev/null >/dev/null 2>&1 &
  disown || true
fi
