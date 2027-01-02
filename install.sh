#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Installer (GNU Stow)
# Migrates legacy manual symlinks, backs up conflicting files, deploys configs
# via GNU Stow, sets script permissions, and optionally installs dependencies.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PARENT_DIR="$(dirname "$REPO_DIR")"
PKG_NAME="$(basename "$REPO_DIR")"

SKIP_DEPS=false
LINKS_ONLY=false
DRY_RUN=false

for arg in "$@"; do
  case "$arg" in
    --skip-deps) SKIP_DEPS=true ;;
    --links-only) LINKS_ONLY=true; SKIP_DEPS=true ;;
    --dry-run) DRY_RUN=true; SKIP_DEPS=true ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Options:
  --skip-deps   Skip running install-deps.sh
  --links-only  Only migrate legacy symlinks, restow configs, and fix permissions
  --dry-run     Preview migration and stow actions without changing files
  -h, --help    Show this help message
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

# Legacy paths previously symlinked manually by older versions of install.sh
LEGACY_LINKS=(
  "$HOME/.config/quickshell/minimaldots"
  "$HOME/.config/matugen"
  "$HOME/.config/fuzzel"
  "$HOME/.config/kitty"
  "$HOME/.config/fish"
  "$HOME/.config/starship.toml"
  "$HOME/.config/fastfetch"
  "$HOME/.config/hypr/minimaldots.lua"
  "$HOME/.config/hypr/hyprlock.conf"
  "$HOME/.config/hypr/hyprlock-colors.conf"
  "$HOME/.config/hypr/hypridle.conf"
  "$HOME/.config/minimaldots"
)

unlink_legacy_links() {
  local removed=0
  local dst target
  for dst in "${LEGACY_LINKS[@]}"; do
    [[ -L "$dst" ]] || continue
    target="$(readlink -f "$dst" 2>/dev/null || true)"
    if [[ "$target" == "$REPO_DIR/"* ]]; then
      if [[ "$DRY_RUN" == true ]]; then
        echo "  [DRY]  Would unlink legacy symlink: $dst -> $target"
      else
        rm "$dst"
        echo "  [UNLK] $dst"
      fi
      removed=$((removed + 1))
    fi
  done
  if [[ "$removed" -eq 0 ]]; then
    echo "  [OK]   No legacy manual symlinks found."
  fi
}

backup_conflicts() {
  local backed_up=0
  local src rel dst real_dst backup
  while IFS= read -r -d '' src; do
    rel="${src#"$REPO_DIR/"}"
    dst="$HOME/$rel"

    # Skip if nothing exists at target
    if [[ ! -e "$dst" && ! -L "$dst" ]]; then
      continue
    fi

    # Never touch files that already resolve inside this repo (e.g. via Stow)
    real_dst="$(readlink -f "$dst" 2>/dev/null || true)"
    if [[ "$real_dst" == "$REPO_DIR/"* ]]; then
      continue
    fi

    backup="${dst}.bak"
    if [[ -e "$backup" || -L "$backup" ]]; then
      backup="${dst}.bak.$(date +%Y%m%d-%H%M%S)"
    fi

    if [[ "$DRY_RUN" == true ]]; then
      echo "  [DRY]  Would back up conflict: $dst -> $backup"
    else
      mv "$dst" "$backup"
      echo "  [BAK]  $dst -> $backup"
    fi
    backed_up=$((backed_up + 1))
  done < <(find "$REPO_DIR/.config" -type f -print0)

  if [[ "$backed_up" -eq 0 ]]; then
    echo "  [OK]   No conflicting files found."
  fi
}

echo "==> MinimalDots: Installer (GNU Stow)"
echo "    Source: $REPO_DIR"
echo "    Target: $HOME"
echo ""

if [[ "$SKIP_DEPS" == false && -f "$REPO_DIR/install-deps.sh" ]]; then
  read -r -p "Install dependencies with install-deps.sh? [Y/n]: " ans
  if [[ -z "$ans" || "$ans" =~ ^[Yy]$ ]]; then
    bash "$REPO_DIR/install-deps.sh"
    echo ""
  fi
fi

if ! command -v stow >/dev/null 2>&1; then
  echo "Error: GNU Stow ('stow') is not installed." >&2
  echo "Install it first with: sudo pacman -S --needed stow" >&2
  exit 1
fi

echo "==> Checking for legacy manual symlinks..."
unlink_legacy_links

echo ""
echo "==> Checking for conflicting files..."
backup_conflicts

echo ""
if [[ "$DRY_RUN" == true ]]; then
  echo "==> Previewing unlink & GNU Stow..."
  stow --no --delete --verbose --dir="$PARENT_DIR" --target="$HOME" "$PKG_NAME" 2>/dev/null || true
  stow --no --restow --verbose --dir="$PARENT_DIR" --target="$HOME" "$PKG_NAME"
  if [[ "$(basename "$PARENT_DIR")" == "dots" ]]; then
    echo "  [DRY]  Would write $PARENT_DIR/README.md"
  fi
  echo "  [DRY]  Would ensure Fluent icons (blue folders) & Bibata-Modern-Ice cursor (XCursor + Hyprcursor) via install-themes.sh"
  echo "  [DRY]  Would apply default appearance (Fluent icons, Bibata-Modern-Ice cursor, environment.d, Fileman MIME default)"
  exit 0
fi

echo "==> Unlinking existing Stow symlinks (if any)..."
stow --delete --verbose --dir="$PARENT_DIR" --target="$HOME" "$PKG_NAME" 2>/dev/null || true

echo ""
echo "==> Linking configs with GNU Stow..."
stow --restow --verbose --dir="$PARENT_DIR" --target="$HOME" "$PKG_NAME"

if [[ "$(basename "$PARENT_DIR")" == "dots" ]]; then
  cat >"$PARENT_DIR/README.md" <<'EOF'
# MinimalDots — Important Directory

This folder is created and managed by **MinimalDots**.

**Do not delete or move this folder!**  
Your desktop configuration files in `~/.config/` are symlinked here via GNU Stow. Removing or renaming this folder will break your MinimalDots setup.

To update MinimalDots, run:

```bash
cd ~/dots/minimaldots && ./update.sh
```
EOF
  echo "  [OK]   Wrote $PARENT_DIR/README.md"
fi

echo ""
echo "==> Setting executable permissions on scripts..."
chmod +x "$REPO_DIR/install.sh" "$REPO_DIR/update.sh" "$REPO_DIR/install-deps.sh" 2>/dev/null || true
chmod +x "$REPO_DIR/.config/minimaldots/scripts/"*.sh 2>/dev/null || true
chmod +x "$REPO_DIR/.config/quickshell/minimaldots/plugins/muslimtify/scripts/"*.sh 2>/dev/null || true
echo "  [OK]   Scripts are executable."

echo ""
echo "==> Ensuring Fluent icons & Bibata-Modern-Ice cursor (XCursor + Hyprcursor)..."
if [[ -f "$REPO_DIR/.config/minimaldots/scripts/install-themes.sh" ]]; then
  bash "$REPO_DIR/.config/minimaldots/scripts/install-themes.sh" \
    || echo "  [WARN] Theme download/setup incomplete; continuing."
fi

echo ""
echo "==> Applying default appearance (Fluent icons, Bibata-Modern-Ice cursor)..."
if [[ -f "$REPO_DIR/.config/minimaldots/scripts/apply-appearance.sh" ]]; then
  if [[ "$LINKS_ONLY" == true ]]; then
    bash "$REPO_DIR/.config/minimaldots/scripts/apply-appearance.sh"
  else
    bash "$REPO_DIR/.config/minimaldots/scripts/apply-appearance.sh" --init
  fi
fi

if [[ "$LINKS_ONLY" == true ]]; then
  exit 0
fi

echo ""
echo "==> Done! MinimalDots has been installed with GNU Stow."
echo "Next steps:"
echo "  1. Ensure ~/.config/hypr/hyprland.lua loads require(\"hypr.minimaldots\")."
echo "  2. Reload Hyprland & Quickshell:"
echo "     hyprctl reload"
echo "     pkill -x qs || true; qs -p ~/.config/quickshell/minimaldots &"
echo "     pkill -x hypridle || true; uwsm app -- hypridle &"
