#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Appearance & Default File Manager Sync
# Configures:
#   - Icon theme   : Fluent-dark (dark mode) / Fluent (light mode)
#   - Cursor theme : Bibata-Modern-Ice (size 24, XCursor + Hyprcursor)
#   - File manager : dev.fileman.Files.desktop (inode/directory)
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
MODE_FILE="$STATE_DIR/theme-mode"
ICON_BASE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/icons"

CURSOR_THEME="Bibata-Modern-Ice"
CURSOR_SIZE="24"

MODE_OVERRIDE=""
INIT_MODE=0
ENSURE_THEMES=0
QUIET=0

usage() {
  cat <<'EOF'
Usage: apply-appearance.sh [OPTIONS]

Options:
  --mode dark|light   Explicitly set dark or light mode
  --init              Force-set Fileman as default handler for inode/directory
  --ensure-themes     Install missing Fluent icons and Bibata-Modern-Ice cursor first
  -q, --quiet         Suppress informational output (warnings/errors are still shown)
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
    --ensure-themes)
      ENSURE_THEMES=1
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

warn() {
  echo "  [WARN] $*" >&2
}

if [[ "$ENSURE_THEMES" -eq 1 && -f "$SCRIPT_DIR/install-themes.sh" ]]; then
  if [[ "$QUIET" -eq 1 ]]; then
    bash "$SCRIPT_DIR/install-themes.sh" --quiet || warn "Theme installation incomplete; continuing with available themes."
  else
    bash "$SCRIPT_DIR/install-themes.sh" || warn "Theme installation incomplete; continuing with available themes."
  fi
fi

# Build deduplicated icon root list
ICON_ROOTS=()
add_icon_root() {
  local dir="$1"
  local existing
  [[ -n "$dir" ]] || return 0
  for existing in "${ICON_ROOTS[@]:-}"; do
    [[ "$existing" == "$dir" ]] && return 0
  done
  ICON_ROOTS+=("$dir")
}

add_icon_root "$ICON_BASE_HOME"
add_icon_root "$HOME/.local/share/icons"
add_icon_root "$HOME/.icons"
add_icon_root "/usr/share/icons"

icon_theme_exists() {
  local name="$1"
  local root
  for root in "${ICON_ROOTS[@]}"; do
    [[ -f "$root/$name/index.theme" ]] && return 0
  done
  return 1
}

xcursor_theme_exists() {
  local name="$1"
  local root
  for root in "${ICON_ROOTS[@]}"; do
    if [[ -e "$root/$name/cursors/left_ptr" || -e "$root/$name/cursors/default" ]]; then
      return 0
    fi
  done
  return 1
}

hyprcursor_theme_exists() {
  local name="$1"
  local root
  for root in "${ICON_ROOTS[@]}"; do
    [[ -f "$root/$name/manifest.hl" ]] && return 0
  done
  return 1
}

cursor_theme_exists() {
  local name="$1"
  xcursor_theme_exists "$name" || hyprcursor_theme_exists "$name"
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

HAS_ICON_THEME=0
HAS_XCURSOR=0
HAS_HYPRCURSOR=0
HAS_CURSOR=0

if icon_theme_exists "$ICON_THEME"; then
  HAS_ICON_THEME=1
fi
if xcursor_theme_exists "$CURSOR_THEME"; then
  HAS_XCURSOR=1
fi
if hyprcursor_theme_exists "$CURSOR_THEME"; then
  HAS_HYPRCURSOR=1
fi
if cursor_theme_exists "$CURSOR_THEME"; then
  HAS_CURSOR=1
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
gtk_updates=(
  "gtk-application-prefer-dark-theme=$PREFER_DARK"
  "gtk-icon-theme-name=$ICON_THEME"
  "gtk-cursor-theme-size=$CURSOR_SIZE"
)
if [[ "$HAS_CURSOR" -eq 1 ]]; then
  gtk_updates+=("gtk-cursor-theme-name=$CURSOR_THEME")
else
  warn "Cursor theme '$CURSOR_THEME' not installed; skipping gtk-cursor-theme-name update. Run ~/.config/minimaldots/scripts/install-themes.sh"
fi
if [[ "$HAS_ICON_THEME" -eq 0 ]]; then
  warn "Icon theme '$ICON_THEME' not installed; run ~/.config/minimaldots/scripts/install-themes.sh to install Fluent blue-folder icons."
fi

for gtk_ini in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
  update_ini "$gtk_ini" "Settings" "${gtk_updates[@]}"
done
log "  [OK] GTK3 & GTK4 updated (mode=$MODE, icons=$ICON_THEME, cursor=$([[ "$HAS_CURSOR" -eq 1 ]] && echo "$CURSOR_THEME" || echo "unchanged"))"

# 2. Update existing Qt5ct / Qt6ct configs (only if already present and icon theme exists)
if [[ "$HAS_ICON_THEME" -eq 1 ]]; then
  for qt_conf in "$HOME/.config/qt5ct/qt5ct.conf" "$HOME/.config/qt6ct/qt6ct.conf"; do
    if [[ -f "$qt_conf" ]]; then
      update_ini "$qt_conf" "Appearance" "icon_theme=$ICON_THEME"
      log "  [OK] Updated icon_theme=$ICON_THEME in $qt_conf"
    fi
  done
fi

# 3. Write XCursor default fallback index.theme files (only when XCursor theme exists)
if [[ "$HAS_XCURSOR" -eq 1 ]]; then
  default_targets=("$ICON_BASE_HOME/default/index.theme")
  if [[ "$HOME/.icons/default/index.theme" != "${default_targets[0]}" ]]; then
    default_targets+=("$HOME/.icons/default/index.theme")
  fi
  for default_theme in "${default_targets[@]}"; do
    mkdir -p "$(dirname "$default_theme")"
    cat > "$default_theme" <<EOF
[Icon Theme]
Name=Default
Comment=Default Cursor Theme
Inherits=$CURSOR_THEME
EOF
  done
  log "  [OK] XCursor default fallback -> $CURSOR_THEME"
else
  warn "XCursor theme '$CURSOR_THEME' not installed; skipping default/index.theme fallback update."
fi

# 4. Write systemd/UWSM environment.d cursor config so login sessions pick up paths & themes early
ENV_D_DIR="$HOME/.config/environment.d"
ENV_D_FILE="$ENV_D_DIR/90-minimaldots-cursor.conf"
XCURSOR_PATH_PARTS=("$ICON_BASE_HOME")
if [[ "$HOME/.local/share/icons" != "$ICON_BASE_HOME" ]]; then
  XCURSOR_PATH_PARTS+=("$HOME/.local/share/icons")
fi
XCURSOR_PATH_PARTS+=("$HOME/.icons" "/usr/share/icons" "/usr/share/pixmaps")
XCURSOR_PATH_VAL="$(IFS=:; echo "${XCURSOR_PATH_PARTS[*]}")"

mkdir -p "$ENV_D_DIR"
{
  echo "# Managed by MinimalDots apply-appearance.sh"
  echo "XCURSOR_PATH=$XCURSOR_PATH_VAL"
  if [[ "$HAS_XCURSOR" -eq 1 ]]; then
    echo "XCURSOR_THEME=$CURSOR_THEME"
    echo "XCURSOR_SIZE=$CURSOR_SIZE"
  fi
  if [[ "$HAS_HYPRCURSOR" -eq 1 ]]; then
    echo "HYPRCURSOR_THEME=$CURSOR_THEME"
    echo "HYPRCURSOR_SIZE=$CURSOR_SIZE"
  fi
} > "$ENV_D_FILE"
log "  [OK] environment.d cursor config written -> $ENV_D_FILE"

# 5. Sync GSettings + dconf (GTK4, Libadwaita, Fileman, xdg-desktop-portal-gtk)
GS_MEMORY_BACKEND=0
GS_FAILED=0

gsettings_set() {
  local key="$1"
  local val="$2"
  local err=""
  if ! err="$(gsettings set org.gnome.desktop.interface "$key" "$val" 2>&1)"; then
    GS_FAILED=1
  fi
  if [[ "$err" == *"memory"* ]]; then
    GS_MEMORY_BACKEND=1
  fi
}

dconf_write_str() {
  local key="$1"
  local val="$2"
  dconf write "/org/gnome/desktop/interface/$key" "'$val'" 2>/dev/null || true
}

dconf_write_raw() {
  local key="$1"
  local val="$2"
  dconf write "/org/gnome/desktop/interface/$key" "$val" 2>/dev/null || true
}

if command -v gsettings >/dev/null 2>&1; then
  gsettings_set "color-scheme" "$COLOR_SCHEME"
  if [[ "$HAS_ICON_THEME" -eq 1 ]]; then
    gsettings_set "icon-theme" "$ICON_THEME"
  fi
  if [[ "$HAS_CURSOR" -eq 1 ]]; then
    gsettings_set "cursor-theme" "$CURSOR_THEME"
    gsettings_set "cursor-size" "$CURSOR_SIZE"
  fi
  if [[ "$GS_MEMORY_BACKEND" -eq 1 ]]; then
    warn "gsettings is using the ephemeral 'memory' backend! Install dconf for persistent GTK4/Fileman/portal icons & cursors: sudo pacman -S --needed dconf"
  fi
  log "  [OK] gsettings synced (color-scheme=$COLOR_SCHEME, icons=$ICON_THEME$([[ "$HAS_ICON_THEME" -eq 0 ]] && echo " [missing]"), cursor=$([[ "$HAS_CURSOR" -eq 1 ]] && echo "$CURSOR_THEME $CURSOR_SIZE" || echo "unchanged"))"
else
  GS_FAILED=1
  log "  [SKIP] gsettings not found"
fi

if command -v dconf >/dev/null 2>&1 && [[ "$GS_FAILED" -eq 1 || "$GS_MEMORY_BACKEND" -eq 1 ]]; then
  dconf_write_str "color-scheme" "$COLOR_SCHEME"
  if [[ "$HAS_ICON_THEME" -eq 1 ]]; then
    dconf_write_str "icon-theme" "$ICON_THEME"
  fi
  if [[ "$HAS_CURSOR" -eq 1 ]]; then
    dconf_write_str "cursor-theme" "$CURSOR_THEME"
    dconf_write_raw "cursor-size" "$CURSOR_SIZE"
  fi
  log "  [OK] dconf fallback synced"
fi

# 6. Apply live cursor in running Hyprland session (ONLY if theme exists on disk)
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
  if [[ "$HAS_CURSOR" -eq 1 ]]; then
    hyprctl setcursor "$CURSOR_THEME" "$CURSOR_SIZE" >/dev/null 2>&1 || true
    log "  [OK] hyprctl setcursor $CURSOR_THEME $CURSOR_SIZE"
  else
    warn "Cursor theme '$CURSOR_THEME' not installed; skipping hyprctl setcursor to prevent fallback to Hyprland cursor. Run ~/.config/minimaldots/scripts/install-themes.sh"
  fi
fi

# 7. Set Fileman as default inode/directory handler when appropriate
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
