#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Migrate from Manual Symlinks to GNU Stow
# Safely removes legacy manual symlinks created by older install.sh versions,
# backs up conflicting files to *.bak, and restows configs with GNU Stow.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

ARGS=(--links-only)
for arg in "$@"; do
  case "$arg" in
    --dry-run) ARGS=(--dry-run) ;;
    -h|--help)
      cat <<'EOF'
Usage: ./migrate-to-stow.sh [OPTIONS]

Safely migrates an existing MinimalDots installation from legacy manual
symlinks to GNU Stow.

Options:
  --dry-run   Preview what will be unlinked, backed up, and stowed
  -h, --help  Show this help message
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

echo "==> MinimalDots: Migrating manual symlinks to GNU Stow"
bash "$REPO_DIR/install.sh" "${ARGS[@]}"

if [[ "${ARGS[0]}" != "--dry-run" ]]; then
  echo ""
  echo "==> Migration complete!"
  echo "Reload Hyprland & Quickshell to apply the updated Stow paths:"
  echo "  hyprctl reload"
  echo "  pkill -x qs || true; qs -p ~/.config/quickshell/minimaldots &"
fi
