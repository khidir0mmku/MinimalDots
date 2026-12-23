#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Updater
# Pulls the latest changes from Git, refreshes symlinks & script permissions,
# and optionally reloads Hyprland, Quickshell, and Hypridle.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$REPO_DIR"

echo "==> MinimalDots: Updating"
echo "    Directory: $REPO_DIR"
echo ""

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: $REPO_DIR is not a Git repository." >&2
  exit 1
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Warning: You have uncommitted local changes."
  echo "Please commit or stash them before updating, or run 'git status' to inspect."
  exit 1
fi

echo "==> Pulling latest changes..."
git pull --ff-only

echo ""
if [[ -f "$REPO_DIR/install.sh" ]]; then
  bash "$REPO_DIR/install.sh" --links-only
fi

echo ""
if command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null 2>&1 && echo "  [OK]   Hyprland reloaded." || echo "  [SKIP] Hyprland reload skipped."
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

echo ""
echo "==> Update complete!"
