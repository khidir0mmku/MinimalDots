#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# List of scripts displayed in Fuzzel
# Format: "Fuzzel Label|script_file.sh|mode"
# mode: tty = open in kitty, tty-hold = open in kitty & wait for Enter, direct = run directly
MENU_ITEMS=(
  "󰹑  Screenshot|screenshot.sh|direct"
  "󰑋  Screen Recorder|screen-record.sh|direct"
  "󰸉  Wallpaper Picker|wallpaper-picker.sh|tty"
  "󰔎  Dark / Light Mode|theme-mode.sh|tty"
  "󰍜  Toggle Bar|toggle-bar.sh|direct"
  "󰍹  Workspace Jump|workspace-jump.sh|direct"
  "󰅍  Clipboard|clipboard.sh|direct"
  "󰂚  Notifications|notifications.sh|direct"
  "󰤨  Wi-Fi Menu|wifi-menu.sh|direct"
  "󰂯  Bluetooth Menu|bluetooth-menu.sh|direct"
  "󰏗  Install Dependencies|../../../install-deps.sh|tty-hold"
  "󰚰  Install MinimalDots|../../../install.sh|tty-hold"
  "󰑓  Update MinimalDots|../../../update.sh|tty-hold"
  "󰌌  Keyboard Shortcuts|shortcuts.sh|direct"
  "󰐥  Power Menu|power-menu.sh|direct"
)

labels=()
for item in "${MENU_ITEMS[@]}"; do
  labels+=("${item%%|*}")
done

choice="$(printf '%s\n' "${labels[@]}" | fuzzel --dmenu --prompt "Scripts ❯ " --lines "${#MENU_ITEMS[@]}" --width 32 || true)"
[[ -z "$choice" ]] && exit 0

selected_script=""
run_mode="tty"
for item in "${MENU_ITEMS[@]}"; do
  IFS='|' read -r label script mode <<< "$item"
  if [[ "$label" == "$choice" ]]; then
    selected_script="$SCRIPT_DIR/$script"
    run_mode="${mode:-tty}"
    break
  fi
done

if [[ -z "$selected_script" || ! -f "$selected_script" ]]; then
  notify-send -u critical "MinimalDots" "Script not found: $choice" 2>/dev/null || true
  exit 1
fi

chmod +x "$selected_script" 2>/dev/null || true
if [[ "$run_mode" == "direct" ]]; then
  exec bash "$selected_script"
fi

if [[ "$run_mode" == "tty-hold" ]]; then
  exec kitty --title "MinimalDots Script" \
    -o remember_window_size=no \
    -o initial_window_width=1000 \
    -o initial_window_height=620 \
    -e bash -c 'bash "$1"; status=$?; echo; read -r -p "Done (exit $status). Press Enter to close..." _' _ "$selected_script"
fi

exec kitty --title "MinimalDots Script" \
  -o remember_window_size=no \
  -o initial_window_width=1000 \
  -o initial_window_height=620 \
  -e bash "$selected_script"
