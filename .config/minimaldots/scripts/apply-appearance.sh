#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Appearance & Default File Manager Sync
# Configures:
#   - Icon theme   : Fluent-dark (dark mode) / Fluent (light mode)
#   - Cursor theme : Bibata-Modern-Ice (size 24)
#   - File manager : dev.fileman.Files.desktop (inode/directory)
# ==============================================================================

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
MODE_FILE="$STATE_DIR/theme-mode"

CURSOR_THEME="Bibata-Modern-Ice"
CURSOR_SIZE="24"

MODE_OVERRIDE=""
INIT_MODE=0
QUIET=0

usage() {
  cat <<'EOF'
Usage: apply-appearance.sh [OPTIONS]

Options:
  --mode dark|light   Explicitly set dark or light mode
  --init              Force-set Fileman as default handler for inode/directory
  -q, --quiet         Suppress informational output
  -h, --help          Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      if [[ $# -lt 2 ]]; then
        echo "Error: --mode requires 'dark' or 'light'" >&2
        exit 1
      fi
      MODE_OVERRIDE="$2"
      shift 2
      ;;
    --mode=*)
      MODE_OVERRIDE="${1#*=}"
      shift
      ;;
    --init)
      INIT_MODE=1
      shift
      ;;
    -q|--quiet)
      QUIET=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

log() {
  if [[ "$QUIET" -eq 0 ]]; then
    echo "$@"
  fi
}

icon_theme_exists() {
  local name="$1"
  [[ -f "/usr/share/icons/$name/index.theme" \
    || -f "$HOME/.local/share/icons/$name/index.theme" \
    || -f "$HOME/.icons/$name/index.theme" ]]
}

if [[ -n "$MODE_OVERRIDE" ]]; then
  case "$MODE_OVERRIDE" in
    dark|light) MODE="$MODE_OVERRIDE" ;;
    *)
      echo "Error: Invalid mode '$MODE_OVERRIDE' (expected 'dark' or 'light')" >&2
      exit 1
      ;;
  esac
elif [[ -f "$MODE_FILE" ]]; then
  raw_mode="$(tr -d '[:space:]' < "$MODE_FILE" 2>/dev/null || true)"
  if [[ "$raw_mode" == "light" ]]; then
    MODE="light"
  else
    MODE="dark"
  fi
else
  MODE="dark"
fi

if [[ "$MODE" == "light" ]]; then
  ICON_THEME="Fluent"
  PREFER_DARK=0
  COLOR_SCHEME="prefer-light"
else
  PREFER_DARK=1
  COLOR_SCHEME="prefer-dark"
  if icon_theme_exists "Fluent-dark"; then
    ICON_THEME="Fluent-dark"
  elif icon_theme_exists "Fluent"; then
    ICON_THEME="Fluent"
  else
    ICON_THEME="Fluent-dark"
  fi
fi

# Update multiple key=value pairs in a target INI section in-place (preserves symlinks)
update_ini() {
  local ini_file="$1"
  local section="$2"
  shift 2

  mkdir -p "$(dirname "$ini_file")"
  python3 - "$ini_file" "$section" "$@" <<'PYEOF'
import pathlib, sys

path = pathlib.Path(sys.argv[1])
target_section = sys.argv[2]
updates = {}
order = []
for item in sys.argv[3:]:
    k, v = item.split("=", 1)
    updates[k] = v
    order.append(k)

if path.exists():
    lines = path.read_text(encoding="utf-8").splitlines()
else:
    lines = [f"[{target_section}]"]

in_target = False
found_section = False
written_keys = set()
out = []

for line in lines:
    stripped = line.strip()
    if stripped.startswith("[") and stripped.endswith("]"):
        if in_target:
            for k in order:
                if k not in written_keys:
                    out.append(f"{k}={updates[k]}")
                    written_keys.add(k)
        in_target = (stripped == f"[{target_section}]")
        if in_target:
            found_section = True
        out.append(line)
        continue

    if in_target and "=" in stripped and not stripped.startswith(("#", ";")):
        key = stripped.split("=", 1)[0].strip()
        if key in updates:
            out.append(f"{key}={updates[key]}")
            written_keys.add(key)
            continue

    out.append(line)

if not found_section:
    if out and out[-1] != "":
        out.append("")
    out.append(f"[{target_section}]")
    for k in order:
        out.append(f"{k}={updates[k]}")
elif in_target:
    for k in order:
        if k not in written_keys:
            out.append(f"{k}={updates[k]}")

path.write_text("\n".join(out) + "\n", encoding="utf-8")
PYEOF
}

# 1. Update GTK3 & GTK4 settings.ini (preserving GNU Stow symlinks)
for gtk_ini in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
  update_ini "$gtk_ini" "Settings" \
    "gtk-application-prefer-dark-theme=$PREFER_DARK" \
    "gtk-icon-theme-name=$ICON_THEME" \
    "gtk-cursor-theme-name=$CURSOR_THEME" \
    "gtk-cursor-theme-size=$CURSOR_SIZE"
done
log "  [OK] GTK3 & GTK4 updated (mode=$MODE, icons=$ICON_THEME, cursor=$CURSOR_THEME)"

# 2. Update existing Qt5ct / Qt6ct configs (only if already present)
for qt_conf in "$HOME/.config/qt5ct/qt5ct.conf" "$HOME/.config/qt6ct/qt6ct.conf"; do
  if [[ -f "$qt_conf" ]]; then
    update_ini "$qt_conf" "Appearance" "icon_theme=$ICON_THEME"
    log "  [OK] Updated icon_theme=$ICON_THEME in $qt_conf"
  fi
done

# 3. Write XCursor default fallback index.theme files
for default_theme in \
  "$HOME/.local/share/icons/default/index.theme" \
  "$HOME/.icons/default/index.theme"; do
  mkdir -p "$(dirname "$default_theme")"
  cat > "$default_theme" <<EOF
[Icon Theme]
Name=Default
Comment=Default Cursor Theme
Inherits=$CURSOR_THEME
EOF
done
log "  [OK] XCursor default fallback -> $CURSOR_THEME"

# 4. Sync GSettings (GTK4, Libadwaita, portals, Flatpak)
if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface icon-theme "$ICON_THEME" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-size "$CURSOR_SIZE" 2>/dev/null || true
  log "  [OK] gsettings synced (color-scheme=$COLOR_SCHEME target, icons=$ICON_THEME, cursor=$CURSOR_THEME $CURSOR_SIZE)"
else
  log "  [SKIP] gsettings not found"
fi

# 5. Apply live cursor in running Hyprland session
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
  hyprctl setcursor "$CURSOR_THEME" "$CURSOR_SIZE" >/dev/null 2>&1 || true
  log "  [OK] hyprctl setcursor $CURSOR_THEME $CURSOR_SIZE"
fi

# 6. Set Fileman as default inode/directory handler when appropriate
fileman_desktop_exists() {
  [[ -f "/usr/local/share/applications/dev.fileman.Files.desktop" \
    || -f "/usr/share/applications/dev.fileman.Files.desktop" \
    || -f "$HOME/.local/share/applications/dev.fileman.Files.desktop" ]]
}

if command -v xdg-mime >/dev/null 2>&1 && fileman_desktop_exists; then
  current_fm="$(xdg-mime query default inode/directory 2>/dev/null || true)"
  if [[ "$INIT_MODE" -eq 1 || -z "$current_fm" || "$current_fm" == "org.gnome.Nautilus.desktop" ]]; then
    xdg-mime default dev.fileman.Files.desktop inode/directory 2>/dev/null || true
    log "  [OK] Default file manager (inode/directory) -> dev.fileman.Files.desktop"
  fi
fi
