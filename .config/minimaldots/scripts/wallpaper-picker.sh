#!/usr/bin/env bash
set -euo pipefail

SELF="$(readlink -f "${BASH_SOURCE[0]}")"

# Internal preview mode for fzf (always invoked with bash, safe under fish/zsh)
if [[ "${1:-}" == "--preview" ]]; then
  current_dir="${2:-}"
  item="${3:-}"
  cols="${FZF_PREVIEW_COLUMNS:-60}"
  lines="${FZF_PREVIEW_LINES:-30}"

  if [[ "$item" == "󰁍  .. (Back)" ]]; then
    echo "Return to parent folder:"
    echo "  $(dirname "$current_dir")"
    exit 0
  fi

  if [[ "$item" == "󰉋  "* ]]; then
    folder_name="${item#󰉋  }"
    folder_name="${folder_name%/}"
    target="$current_dir/$folder_name"
    sub_count="$(find -L "$target" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l)"
    img_count="$(find -L "$target" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) 2>/dev/null | wc -l)"
    echo "Folder   : $folder_name/"
    echo "Contents : $sub_count subfolder(s), $img_count image(s)"
    echo ""
    echo "Press Enter to open this folder."
    exit 0
  fi

  file="$current_dir/$item"
  if [[ -f "$file" ]]; then
    if command -v kitten >/dev/null 2>&1 && [[ -n "${KITTY_WINDOW_ID:-}" || "${TERM:-}" == *kitty* ]]; then
      kitten icat --clear --transfer-mode=memory --unicode-placeholder --stdin=no \
        --place="${cols}x${lines}@0x0" "$file" 2>/dev/null || echo "Preview unavailable"
    elif command -v img2sixel >/dev/null 2>&1; then
      img2sixel -w 600 "$file" 2>/dev/null || echo "Preview unavailable"
    else
      echo "File: $item"
    fi
  else
    echo "No preview for: $item"
  fi
  exit 0
fi

pause_exit() {
  local code="${1:-0}"
  echo ""
  read -r -p "Press Enter to close..." _ || true
  exit "$code"
}

echo "=========================================="
echo "   MinimalDots — Wallpaper Picker CLI"
echo "=========================================="
echo ""

SCRIPT_DIR="$(cd "$(dirname "$SELF")" && pwd)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
mkdir -p "$STATE_DIR"

# 1. Determine main wallpaper folder
WALL_DIR="${1:-${WALLPAPER_DIR:-}}"
if [[ -z "$WALL_DIR" ]]; then
  for candidate in \
    "$HOME/Pictures/Wallpapers" \
    "$HOME/Pictures/wallpapers" \
    "$HOME/Wallpapers" \
    "$HOME/Pictures"; do
    if [[ -d "$candidate" ]]; then
      WALL_DIR="$candidate"
      break
    fi
  done
fi

if [[ -z "$WALL_DIR" || ! -d "$WALL_DIR" ]]; then
  WALL_DIR="$HOME/Pictures/Wallpapers"
  mkdir -p "$WALL_DIR"
  echo "Wallpaper folder did not exist yet and was created at:"
  echo "  $WALL_DIR"
  echo ""
  echo "Add image files (.jpg/.jpeg/.png/.webp/.gif) to that folder,"
  echo "then run Wallpaper Picker again."
  pause_exit 1
fi

# 2. Interactive folder browser
CURRENT_DIR="$(readlink -f "$WALL_DIR")"
ROOT_DIR="$CURRENT_DIR"
selected=""

while [[ -z "$selected" ]]; do
  entries=()

  if [[ "$CURRENT_DIR" != "$ROOT_DIR" ]]; then
    entries+=("󰁍  .. (Back)")
  fi

  # Direct subfolders in the current directory
  mapfile -d '' -t dirs < <(
    find -L "$CURRENT_DIR" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -print0 | sort -z
  )
  for d in "${dirs[@]}"; do
    entries+=("󰉋  $(basename "$d")/")
  done

  # Images directly in the current directory
  mapfile -d '' -t imgs < <(
    find -L "$CURRENT_DIR" -mindepth 1 -maxdepth 1 -type f \
      \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) \
      -print0 | sort -z
  )
  for f in "${imgs[@]}"; do
    entries+=("$(basename "$f")")
  done

  if [[ "${#entries[@]}" -eq 0 ]]; then
    echo "Empty folder: $CURRENT_DIR"
    if [[ "$CURRENT_DIR" != "$ROOT_DIR" ]]; then
      CURRENT_DIR="$(dirname "$CURRENT_DIR")"
      continue
    fi
    pause_exit 1
  fi

  rel_dir="${CURRENT_DIR#"$ROOT_DIR"}"
  [[ -z "$rel_dir" ]] && rel_dir="/"

  choice=""
  if command -v fzf >/dev/null 2>&1; then
    choice="$(
      SHELL=/bin/bash printf '%s\n' "${entries[@]}" | SHELL=/bin/bash fzf \
        --prompt="[$rel_dir] ❯ " \
        --header="Enter: open folder / select image • ↑↓ navigate • Esc cancel" \
        --height=90% \
        --layout=reverse \
        --border \
        --preview="bash $(printf '%q' "$SELF") --preview $(printf '%q' "$CURRENT_DIR") {}" \
        --preview-window="right:55%:wrap:border-left" \
        || true
    )"
  else
    echo "Folder: $rel_dir"
    for i in "${!entries[@]}"; do
      printf "  %2d) %s\n" "$((i + 1))" "${entries[$i]}"
    done
    echo ""
    read -r -p "Enter a number (Enter/0 to cancel): " idx
    [[ -z "$idx" || "$idx" == "0" ]] && break
    if ! [[ "$idx" =~ ^[0-9]+$ ]] || (( idx < 1 || idx > ${#entries[@]} )); then
      echo "Invalid number."
      continue
    fi
    choice="${entries[$((idx - 1))]}"
  fi

  [[ -z "$choice" ]] && { echo "Canceled."; exit 0; }

  if [[ "$choice" == "󰁍  .. (Back)" ]]; then
    CURRENT_DIR="$(dirname "$CURRENT_DIR")"
  elif [[ "$choice" == "󰉋  "* ]]; then
    folder_name="${choice#󰉋  }"
    folder_name="${folder_name%/}"
    CURRENT_DIR="$CURRENT_DIR/$folder_name"
  else
    selected="$CURRENT_DIR/$choice"
  fi
done

[[ -z "$selected" ]] && { echo "Canceled."; exit 0; }

echo ""
echo "Selected wallpaper: ${selected#"$ROOT_DIR/"}"
echo ""

# 3. Choose Matugen color mode
echo "Choose Matugen theme mode:"
echo "  1) dark  (default)"
echo "  2) light"
read -r -p "Choice [1/2, Enter = dark]: " mode_choice
case "${mode_choice:-1}" in
  2|light|L|l) MODE="light" ;;
  *) MODE="dark" ;;
esac

echo ""
echo "[1/3] Applying wallpaper..."
if command -v awww >/dev/null 2>&1; then
  # Ensure hyprpaper doesn't cover the awww-daemon layer
  if pgrep -x hyprpaper >/dev/null 2>&1; then
    echo "      Stopping hyprpaper so it doesn't cover awww..."
    systemctl --user stop hyprpaper.service >/dev/null 2>&1 || true
    pkill -x hyprpaper >/dev/null 2>&1 || true
  fi
  if ! pgrep -x awww-daemon >/dev/null 2>&1; then
    echo "      Starting awww-daemon..."
    nohup setsid awww-daemon </dev/null >/dev/null 2>&1 &
    disown || true
    for _ in $(seq 1 20); do
      awww query >/dev/null 2>&1 && break
      sleep 0.15
    done
  fi
  awww img "$selected" --transition-type fade --transition-duration 1
  echo "      Wallpaper applied with awww."
elif command -v hyprpaper >/dev/null 2>&1; then
  hyprctl hyprpaper preload "$selected" >/dev/null 2>&1 || true
  hyprctl hyprpaper wallpaper ",$selected" >/dev/null 2>&1 || true
  echo "      Wallpaper applied with hyprpaper."
else
  echo "      Warning: awww/hyprpaper not found. Running matugen only."
fi

echo "$selected" > "$STATE_DIR/current-wallpaper"

echo ""
echo "[2/3] Applying mode ($MODE) & matugen..."
if [[ -x "$SCRIPT_DIR/theme-mode.sh" || -f "$SCRIPT_DIR/theme-mode.sh" ]]; then
  bash "$SCRIPT_DIR/theme-mode.sh" "$MODE" --no-matugen
fi
if ! command -v matugen >/dev/null 2>&1; then
  echo "      Error: matugen not found in PATH."
  pause_exit 1
fi

MATUGEN_CFG="$HOME/.config/matugen/config.toml"
if [[ ! -f "$MATUGEN_CFG" ]]; then
  MATUGEN_CFG="$HOME/dots/minimaldots/.config/matugen/config.toml"
fi

if matugen image "$selected" -m "$MODE" -c "$MATUGEN_CFG"; then
  echo "      Color theme generated successfully."
else
  echo "      Error: matugen failed to run."
  pause_exit 1
fi

echo ""
echo "[3/3] Reloading Quickshell..."
QS_DIR="$HOME/.config/quickshell/minimaldots"
if [[ ! -d "$QS_DIR" ]]; then
  QS_DIR="$HOME/dots/minimaldots/.config/quickshell/minimaldots"
fi

if command -v qs >/dev/null 2>&1 && [[ -d "$QS_DIR" ]]; then
  pkill -x qs >/dev/null 2>&1 || true
  sleep 0.2
  nohup setsid qs -p "$QS_DIR" </dev/null >/dev/null 2>&1 &
  disown || true
  echo "      Quickshell reloaded."
else
  echo "      Skipping Quickshell reload (directory not found)."
fi

echo ""
echo "=========================================="
echo "   Done!"
echo "   Wallpaper : $(basename "$selected")"
echo "   Mode      : $MODE"
echo "=========================================="
pause_exit 0
