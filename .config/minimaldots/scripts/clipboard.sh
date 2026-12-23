#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Clipboard History Menu (cliphist + fuzzel + wl-copy)
notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "Clipboard" "$msg" 2>/dev/null || true
  fi
}

for cmd in cliphist wl-copy fuzzel; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    notify critical "'$cmd' is not installed."
    exit 1
  fi
done

clear_label="󰆴  Clear Clipboard History"
items="$(cliphist list 2>/dev/null || true)"

if [[ -z "$items" ]]; then
  notify low "Clipboard history is empty."
  exit 0
fi

choice="$(printf '%s\n%s\n' "$clear_label" "$items" | fuzzel --dmenu --prompt "Clipboard ❯ " --lines 12 --width 56 || true)"
[[ -z "$choice" ]] && exit 0

if [[ "$choice" == "$clear_label" ]]; then
  cliphist wipe
  notify low "Clipboard history cleared."
  exit 0
fi

printf '%s\n' "$choice" | cliphist decode | wl-copy
notify low "Copied to clipboard."
