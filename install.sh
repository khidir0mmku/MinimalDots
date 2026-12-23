#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Simple Installer
# Symlinks configs into ~/.config/, sets script permissions, and optionally
# installs dependencies via install-deps.sh.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SKIP_DEPS=false
LINKS_ONLY=false

for arg in "$@"; do
  case "$arg" in
    --skip-deps) SKIP_DEPS=true ;;
    --links-only) LINKS_ONLY=true; SKIP_DEPS=true ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Options:
  --skip-deps   Skip running install-deps.sh
  --links-only  Only create/refresh symlinks and script permissions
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

link_item() {
  local src="$1"
  local dst="$2"

  if [[ ! -e "$src" ]]; then
    echo "  [SKIP] Missing source: $src"
    return
  fi

  mkdir -p "$(dirname "$dst")"

  if [[ -L "$dst" ]]; then
    ln -sfn "$src" "$dst"
    echo "  [OK]   $dst -> $src"
  elif [[ -e "$dst" ]]; then
    local backup="${dst}.bak"
    echo "  [BAK]  Backing up existing $dst -> $backup"
    mv "$dst" "$backup"
    ln -s "$src" "$dst"
    echo "  [OK]   $dst -> $src"
  else
    ln -s "$src" "$dst"
    echo "  [OK]   $dst -> $src"
  fi
}

echo "==> MinimalDots: Simple Installer"
echo "    Source: $REPO_DIR"
echo ""

if [[ "$SKIP_DEPS" == false && -f "$REPO_DIR/install-deps.sh" ]]; then
  read -r -p "Install dependencies with install-deps.sh? [Y/n]: " ans
  if [[ -z "$ans" || "$ans" =~ ^[Yy]$ ]]; then
    bash "$REPO_DIR/install-deps.sh"
    echo ""
  fi
fi

echo "==> Creating symlinks in ~/.config/..."
link_item "$REPO_DIR/.config/quickshell/minimaldots" "$HOME/.config/quickshell/minimaldots"
link_item "$REPO_DIR/.config/matugen" "$HOME/.config/matugen"
link_item "$REPO_DIR/.config/fuzzel" "$HOME/.config/fuzzel"
link_item "$REPO_DIR/.config/kitty" "$HOME/.config/kitty"
link_item "$REPO_DIR/.config/fish" "$HOME/.config/fish"
link_item "$REPO_DIR/.config/starship.toml" "$HOME/.config/starship.toml"
link_item "$REPO_DIR/.config/fastfetch" "$HOME/.config/fastfetch"
link_item "$REPO_DIR/.config/hypr/minimaldots.lua" "$HOME/.config/hypr/minimaldots.lua"
link_item "$REPO_DIR/.config/hypr/hyprlock.conf" "$HOME/.config/hypr/hyprlock.conf"
link_item "$REPO_DIR/.config/hypr/hyprlock-colors.conf" "$HOME/.config/hypr/hyprlock-colors.conf"
link_item "$REPO_DIR/.config/hypr/hypridle.conf" "$HOME/.config/hypr/hypridle.conf"

echo ""
echo "==> Setting executable permissions on scripts..."
chmod +x "$REPO_DIR/install.sh" "$REPO_DIR/update.sh" "$REPO_DIR/install-deps.sh" 2>/dev/null || true
chmod +x "$REPO_DIR/.config/minimaldots/scripts/"*.sh 2>/dev/null || true
chmod +x "$REPO_DIR/.config/quickshell/minimaldots/plugins/muslimtify/scripts/"*.sh 2>/dev/null || true
echo "  [OK]   Scripts are executable."

if [[ "$LINKS_ONLY" == true ]]; then
  exit 0
fi

echo ""
echo "==> Done! MinimalDots has been installed."
echo "Next steps:"
echo "  1. Ensure ~/.config/hypr/hyprland.lua loads load_override(\"hypr.minimaldots\")."
echo "  2. Reload Hyprland & Quickshell:"
echo "     hyprctl reload"
echo "     pkill -x qs || true; qs -p ~/.config/quickshell/minimaldots &"
echo "     pkill -x hypridle || true; uwsm app -- hypridle &"
