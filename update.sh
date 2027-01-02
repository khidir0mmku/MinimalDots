#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Updater
# Pulls the latest changes from Git while preserving your personal settings
# and wallpaper-generated theme colors, then refreshes symlinks & reloads apps.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$REPO_DIR"

# Files changed automatically at runtime (Settings GUI & Matugen colors).
# These are always preserved across updates so user preferences aren't lost.
USER_FILES=(
  ".config/quickshell/minimaldots/settings.json"
  ".config/quickshell/minimaldots/Theme.qml"
  ".config/fuzzel/colors.ini"
  ".config/kitty/colors.conf"
  ".config/fish/colors.fish"
  ".config/starship.toml"
  ".config/fastfetch/config.jsonc"
  ".config/hypr/hyprlock-colors.conf"
  ".config/hypr/hypridle.conf"
  ".config/gtk-3.0/settings.ini"
  ".config/gtk-4.0/settings.ini"
)

BACKUP_DIR="$(mktemp -d)"
STASH_CREATED=false
HAS_OTHER_CHANGES=false

cleanup() {
  rm -rf "$BACKUP_DIR"
}
trap cleanup EXIT

is_user_file() {
  local target="$1"
  local f
  for f in "${USER_FILES[@]}"; do
    if [[ "$target" == "$f" ]]; then
      return 0
    fi
  done
  return 1
}

backup_user_files() {
  local f
  for f in "${USER_FILES[@]}"; do
    if [[ -f "$f" ]]; then
      mkdir -p "$BACKUP_DIR/$(dirname "$f")"
      cp -p "$f" "$BACKUP_DIR/$f"
    fi
  done
}

restore_user_files() {
  local f
  for f in "${USER_FILES[@]}"; do
    if [[ -f "$BACKUP_DIR/$f" ]]; then
      mkdir -p "$(dirname "$f")"
      cp -p "$BACKUP_DIR/$f" "$f"
    fi
  done
}

echo "==> MinimalDots: Updating"
echo "    Directory: $REPO_DIR"
echo ""

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: $REPO_DIR is not a Git repository." >&2
  exit 1
fi

# 1. Back up user settings & generated color files
backup_user_files

# 2. If the repo has local changes, stash them temporarily so git pull works smoothly
if [[ -n "$(git status --porcelain)" ]]; then
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    path="${line:3}"
    # Handle renames ("old -> new")
    path="${path##* -> }"
    if ! is_user_file "$path"; then
      HAS_OTHER_CHANGES=true
      break
    fi
  done < <(git status --porcelain)

  echo "==> Saving your settings and local changes temporarily..."
  git stash push -u -q -m "minimaldots-update-backup-$(date +%Y%m%d-%H%M%S)"
  STASH_CREATED=true
fi

# 3. Pull the latest updates (restore stash cleanly if pull fails)
echo "==> Pulling latest changes..."
if ! git pull --ff-only; then
  echo ""
  echo "Error: Could not pull updates (check your internet connection or branch state)." >&2
  if [[ "$STASH_CREATED" == true ]]; then
    git stash pop -q || true
  fi
  restore_user_files
  exit 1
fi

# 4. Always restore user settings & theme color files
restore_user_files

if [[ "$STASH_CREATED" == true ]]; then
  if [[ "$HAS_OTHER_CHANGES" == true ]]; then
    echo "  [INFO] Your other local edits were safely backed up (run 'git stash list' to view)."
  else
    # Only runtime user files were dirty and they are already restored from backup
    git stash drop -q >/dev/null 2>&1 || true
  fi
  echo "  [OK]   Your settings and theme colors were preserved."
fi

echo ""
if [[ -f "$REPO_DIR/install.sh" ]]; then
  bash "$REPO_DIR/install.sh" --links-only
fi

echo ""
if command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null 2>&1 && echo "  [OK]   Hyprland reloaded." || echo "  [SKIP] Hyprland reload skipped."
fi

if [[ -f "$REPO_DIR/.config/minimaldots/scripts/apply-appearance.sh" ]]; then
  bash "$REPO_DIR/.config/minimaldots/scripts/apply-appearance.sh" --quiet || true
fi

if command -v qs >/dev/null 2>&1; then
  pkill -x qs >/dev/null 2>&1 || true
  sleep 0.2
  nohup setsid qs -p "$HOME/.config/quickshell/minimaldots" </dev/null >/dev/null 2>&1 &
  disown || true
  echo "  [OK]   Quickshell restarted."
fi

if command -v hypridle >/dev/null 2>&1 && command -v uwsm >/dev/null 2>&1; then
  pkill -x hypridle >/dev/null 2>&1 || true
  nohup setsid uwsm app -- hypridle </dev/null >/dev/null 2>&1 &
  disown || true
  echo "  [OK]   Hypridle restarted."
fi

if ! command -v dconf >/dev/null 2>&1; then
  echo "  [NOTE] 'dconf' is not installed — GTK4/Fileman/portal icon & cursor sync needs it: sudo pacman -S --needed dconf"
fi
if ! command -v fileman >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/fileman" ]]; then
  echo "  [NOTE] 'fileman' is not installed yet — run ./install-deps.sh to install it."
fi

echo ""
echo "==> Update complete!"
