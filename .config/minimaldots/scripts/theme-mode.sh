#!/usr/bin/env bash
set -euo pipefail

# ==========================================================
# MinimalDots — Dark / Light Mode Switcher
# Usage:
#   theme-mode.sh dark                  -> switch to dark mode
#   theme-mode.sh light                 -> switch to light mode
#   theme-mode.sh toggle                -> toggle current mode
#   theme-mode.sh <mode> --no-matugen   -> only update app mode
#                                          (used automatically by wallpaper-picker.sh)
#   theme-mode.sh                       -> interactive terminal menu
# ==========================================================

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
MODE_FILE="$STATE_DIR/theme-mode"
WALL_FILE="$STATE_DIR/current-wallpaper"
mkdir -p "$STATE_DIR"

get_current_mode() {
  if [[ -f "$MODE_FILE" ]]; then
    cat "$MODE_FILE"
  elif command -v gsettings >/dev/null 2>&1; then
    local scheme
    scheme="$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null || echo "'prefer-dark'")"
    if [[ "$scheme" == *prefer-light* ]]; then
      echo "light"
    else
      echo "dark"
    fi
  else
    echo "dark"
  fi
}

update_gtk_ini() {
  local ini_file="$1"
  local prefer_dark="$2" # 1 for dark, 0 for light

  mkdir -p "$(dirname "$ini_file")"
  python3 - "$ini_file" "$prefer_dark" <<'PYEOF'
import pathlib, sys

path = pathlib.Path(sys.argv[1])
val = sys.argv[2]
key = "gtk-application-prefer-dark-theme"

if path.exists():
    lines = path.read_text(encoding="utf-8").splitlines()
else:
    lines = ["[Settings]"]

in_settings = False
found_section = False
found_key = False
out = []

for line in lines:
    stripped = line.strip()
    if stripped.startswith("[") and stripped.endswith("]"):
        if in_settings and not found_key:
            out.append(f"{key}={val}")
            found_key = True
        in_settings = (stripped == "[Settings]")
        if in_settings:
            found_section = True
        out.append(line)
        continue
    if in_settings and stripped.split("=", 1)[0].strip() == key:
        out.append(f"{key}={val}")
        found_key = True
    else:
        out.append(line)

if not found_section:
    out.append("[Settings]")
    out.append(f"{key}={val}")
elif in_settings and not found_key:
    out.append(f"{key}={val}")

path.write_text("\n".join(out) + "\n", encoding="utf-8")
PYEOF
}

NO_MATUGEN=0
INTERACTIVE=0
ACTION=""

for arg in "$@"; do
  case "$arg" in
    dark|light|toggle) ACTION="$arg" ;;
    --no-matugen) NO_MATUGEN=1 ;;
    -h|--help)
      sed -n '4,12p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg"
      echo "Usage: dark | light | toggle [--no-matugen]"
      exit 1
      ;;
  esac
done

CURRENT_MODE="$(get_current_mode)"

if [[ -z "$ACTION" ]]; then
  INTERACTIVE=1
  echo "=========================================="
  echo "   MinimalDots — Dark / Light Mode"
  echo "=========================================="
  echo ""
  echo "Current mode: $CURRENT_MODE"
  echo ""
  echo "Select mode:"
  echo "  1) dark"
  echo "  2) light"
  echo "  3) toggle ($CURRENT_MODE -> $([[ "$CURRENT_MODE" == "dark" ]] && echo light || echo dark))"
  read -r -p "Choice [1/2/3, Enter = toggle]: " pick
  case "${pick:-3}" in
    1|dark|d|D) ACTION="dark" ;;
    2|light|l|L) ACTION="light" ;;
    *) ACTION="toggle" ;;
  esac
fi

if [[ "$ACTION" == "toggle" ]]; then
  if [[ "$CURRENT_MODE" == "dark" ]]; then
    MODE="light"
  else
    MODE="dark"
  fi
else
  MODE="$ACTION"
fi

if [[ "$MODE" == "light" ]]; then
  COLOR_SCHEME="prefer-light"
  PREFER_DARK=0
else
  COLOR_SCHEME="prefer-dark"
  PREFER_DARK=1
fi

echo "Switching system mode to: $MODE"

# 1. Save mode state
echo "$MODE" > "$MODE_FILE"

# 2. Update xdg/gsettings (GTK4, Libadwaita, Firefox, Chrome, Electron, VSCode, etc.)
if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface color-scheme "$COLOR_SCHEME" 2>/dev/null || true
  echo "  [OK] gsettings color-scheme -> $COLOR_SCHEME"
else
  echo "  [SKIP] gsettings not found"
fi

# 3. Update gtk-3.0 & gtk-4.0 settings.ini
update_gtk_ini "$HOME/.config/gtk-3.0/settings.ini" "$PREFER_DARK"
update_gtk_ini "$HOME/.config/gtk-4.0/settings.ini" "$PREFER_DARK"
echo "  [OK] GTK3 & GTK4 settings.ini updated (prefer-dark=$PREFER_DARK)"

# 3b. Sync icon theme (Fluent-dark / Fluent) & cursor theme (Bibata-Modern-Ice)
if [[ -f "$SCRIPT_DIR/apply-appearance.sh" ]]; then
  bash "$SCRIPT_DIR/apply-appearance.sh" --mode "$MODE"
fi

# 4. Re-generate Matugen theme + reload Quickshell (unless --no-matugen)
if [[ "$NO_MATUGEN" -eq 0 && -f "$WALL_FILE" ]] && command -v matugen >/dev/null 2>&1; then
  LAST_WALL="$(cat "$WALL_FILE")"
  MATUGEN_CFG="$HOME/.config/matugen/config.toml"
  [[ ! -f "$MATUGEN_CFG" ]] && MATUGEN_CFG="$HOME/dots/minimaldots/.config/matugen/config.toml"

  if [[ -f "$LAST_WALL" && -f "$MATUGEN_CFG" ]]; then
    echo "  [..] Running matugen ($MODE) for $(basename "$LAST_WALL")..."
    if matugen image "$LAST_WALL" -m "$MODE" -c "$MATUGEN_CFG"; then
      echo "  [OK] Matugen finished."
      QS_DIR="$HOME/.config/quickshell/minimaldots"
      [[ ! -d "$QS_DIR" ]] && QS_DIR="$HOME/dots/minimaldots/.config/quickshell/minimaldots"
      if command -v qs >/dev/null 2>&1 && [[ -d "$QS_DIR" ]]; then
        pkill -x qs >/dev/null 2>&1 || true
        sleep 0.2
        nohup setsid qs -p "$QS_DIR" </dev/null >/dev/null 2>&1 &
        disown || true
        echo "  [OK] Quickshell reloaded."
      fi
    else
      echo "  [WARN] Matugen failed to run."
    fi
  fi
fi

# 5. Short notification
command -v notify-send >/dev/null 2>&1 && notify-send "MinimalDots" "Theme mode: $MODE" 2>/dev/null || true

if [[ "$INTERACTIVE" -eq 1 ]]; then
  echo ""
  echo "Done! Current mode: $MODE"
  echo "(Some apps may need to be reopened for changes to take effect.)"
  echo ""
  read -r -p "Press Enter to close..." _ || true
fi
