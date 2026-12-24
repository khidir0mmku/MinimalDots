#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Searchable Keyboard Shortcuts Cheat Sheet (Fuzzel)
if ! command -v fuzzel >/dev/null 2>&1; then
  command -v notify-send >/dev/null 2>&1 && notify-send -u critical "MinimalDots" "'fuzzel' is not installed." 2>/dev/null || true
  exit 1
fi

SHORTCUTS=(
  "SUPER + A / D             │ Open app launcher (Fuzzel)"
  "SUPER + T                 │ Open terminal (Kitty)"
  "SUPER + E                 │ Open file manager (Nautilus)"
  "SUPER + Q                 │ Close active window"
  "SUPER + W                 │ Toggle floating mode (auto-sized & centered)"
  "SUPER + Left Click (drag) │ Move active window"
  "SUPER + Right Click (drag)│ Resize active window (or drag border)"
  "SUPER + S                 │ Open MinimalDots Scripts Menu"
  "SUPER + /                 │ Open this Keyboard Shortcuts menu"
  "SUPER + L                 │ Lock screen (Hyprlock)"
  "SUPER + V                 │ Open Clipboard History menu (Fuzzel)"
  "Print                     │ Open Screenshot menu (Area, Fullscreen, Edit in Satty)"
  "SHIFT + Print             │ Toggle Screen Recorder (Area / Fullscreen, optional audio)"
  "SUPER + 1..9/0            │ Switch to workspace 1–10"
  "SUPER + SHIFT + 1..9/0    │ Move active window to workspace 1–10"
  "SUPER + \` then 1..9/0     │ Switch to workspace 11–20 (+ SHIFT to move window)"
  "SUPER + SHIFT + \`         │ Open Workspace Jump (type any workspace number)"
  "SUPER + CTRL + \`          │ Move active window via Workspace Jump"
  "SUPER + SHIFT + B         │ Toggle bar (show / hide Quickshell bar)"
  "Volume Up / Down          │ Adjust speaker volume (+5% / -5%, max 100%)"
  "Audio Mute / Mic Mute     │ Toggle speaker mute / microphone mute"
  "Brightness Up / Down      │ Adjust screen brightness (+5% / -5%)"
  "Media Play / Next / Prev  │ Control media playback (playerctl)"
)

printf '%s\n' "${SHORTCUTS[@]}" | fuzzel --dmenu \
  --prompt "Shortcuts ❯ " \
  --lines "${#SHORTCUTS[@]}" \
  --width 78 >/dev/null || true
