#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots — Default Theme Installer (zero-root, idempotent)
# Ensures both:
#   - Bibata-Modern-Ice cursor (XCursor + native Hyprcursor)
#   - Fluent icon theme (standard blue #198ee6 folders: Fluent, Fluent-light, Fluent-dark)
# are installed without requiring sudo or an AUR helper.
# ==============================================================================

ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
CURSOR_NAME="Bibata-Modern-Ice"

BIBATA_XCURSOR_URL="https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Ice.tar.xz"
BIBATA_HYPRCURSOR_URL="https://github.com/LOSEARDES77/Bibata-Cursor-hyprcursor/releases/latest/download/hypr_Bibata-Modern-Ice.tar.gz"
FLUENT_URL_PRIMARY="https://github.com/vinceliuice/Fluent-icon-theme/archive/refs/tags/2026-07-27.tar.gz"
FLUENT_URL_FALLBACK="https://github.com/vinceliuice/Fluent-icon-theme/archive/refs/heads/master.tar.gz"

FORCE=0
DRY_RUN=0
QUIET=0

usage() {
  cat <<'EOF'
Usage: install-themes.sh [OPTIONS]

Options:
  --force       Re-download and reinstall Bibata-Modern-Ice and Fluent themes
  --dry-run     Preview what would be downloaded and installed without changing files
  -q, --quiet   Suppress informational output (warnings/errors are still shown)
  -h, --help    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force) FORCE=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -q|--quiet) QUIET=1; shift ;;
    -h|--help) usage; exit 0 ;;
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

add_icon_root "$ICON_DIR"
add_icon_root "$HOME/.local/share/icons"
add_icon_root "$HOME/.icons"
add_icon_root "/usr/share/icons"

find_xcursor_dir() {
  local root candidate
  for root in "${ICON_ROOTS[@]}"; do
    candidate="$root/$CURSOR_NAME"
    if [[ -e "$candidate/cursors/left_ptr" || -e "$candidate/cursors/default" ]]; then
      echo "$candidate"
      return 0
    fi
  done
  return 1
}

find_hyprcursor_dir() {
  local root candidate
  for root in "${ICON_ROOTS[@]}"; do
    candidate="$root/$CURSOR_NAME"
    if [[ -f "$candidate/manifest.hl" ]]; then
      echo "$candidate"
      return 0
    fi
  done
  return 1
}

fluent_installed() {
  local root
  for root in "${ICON_ROOTS[@]}"; do
    if [[ -f "$root/Fluent/index.theme" && -f "$root/Fluent-dark/index.theme" ]]; then
      if [[ -e "$root/Fluent-dark/scalable/places/folder.svg" \
        || -e "$root/Fluent/scalable/places/folder.svg" \
        || -e "$root/Fluent/scalable/places/default-folder.svg" ]]; then
        return 0
      fi
    fi
  done
  return 1
}

TMP_DIR=""
ensure_tmp_dir() {
  if [[ -z "$TMP_DIR" ]]; then
    TMP_DIR="$(mktemp -d)"
    trap '[[ -n "${TMP_DIR:-}" ]] && rm -rf "$TMP_DIR"' EXIT
  fi
}

download_file() {
  local url="$1"
  local dest="$2"
  curl -fsSL --retry 2 --connect-timeout 15 -o "$dest" "$url"
}

EXISTING_XCURSOR="$(find_xcursor_dir || true)"
EXISTING_HYPRCURSOR="$(find_hyprcursor_dir || true)"
HAS_FLUENT=0
if fluent_installed; then
  HAS_FLUENT=1
fi

NEED_XCURSOR=0
NEED_HYPRCURSOR=0
NEED_FLUENT=0

if [[ "$FORCE" -eq 1 || -z "$EXISTING_XCURSOR" ]]; then
  NEED_XCURSOR=1
fi
if [[ "$FORCE" -eq 1 || -z "$EXISTING_HYPRCURSOR" ]]; then
  NEED_HYPRCURSOR=1
fi
if [[ "$FORCE" -eq 1 || "$HAS_FLUENT" -eq 0 ]]; then
  NEED_FLUENT=1
fi

FAILED=0

if [[ "$DRY_RUN" -eq 1 ]]; then
  if [[ "$NEED_XCURSOR" -eq 1 ]]; then
    echo "  [DRY]  Would download and install Bibata-Modern-Ice XCursor from $BIBATA_XCURSOR_URL -> $ICON_DIR/$CURSOR_NAME"
  else
    echo "  [DRY]  Bibata-Modern-Ice XCursor already present ($EXISTING_XCURSOR)"
  fi
  if [[ "$NEED_HYPRCURSOR" -eq 1 ]]; then
    echo "  [DRY]  Would download and install Bibata-Modern-Ice Hyprcursor from $BIBATA_HYPRCURSOR_URL -> $ICON_DIR/$CURSOR_NAME"
  else
    echo "  [DRY]  Bibata-Modern-Ice Hyprcursor already present ($EXISTING_HYPRCURSOR)"
  fi
  if [[ "$NEED_FLUENT" -eq 1 ]]; then
    echo "  [DRY]  Would download and install Fluent icon theme (standard blue folders) from $FLUENT_URL_PRIMARY (fallback: master) -> $ICON_DIR"
  else
    echo "  [DRY]  Fluent icon theme already present"
  fi
  exit 0
fi

# Check required tools only when we actually need to download/extract
if [[ "$NEED_XCURSOR" -eq 1 || "$NEED_HYPRCURSOR" -eq 1 || "$NEED_FLUENT" -eq 1 ]]; then
  if ! command -v curl >/dev/null 2>&1; then
    warn "'curl' is not installed; cannot download missing themes."
    exit 1
  fi
  if ! command -v tar >/dev/null 2>&1; then
    warn "'tar' is not installed; cannot extract theme archives."
    exit 1
  fi
fi

TARGET_CURSOR_DIR="$ICON_DIR/$CURSOR_NAME"

# 1. Install Bibata-Modern-Ice XCursor
if [[ "$NEED_XCURSOR" -eq 1 ]]; then
  ensure_tmp_dir
  log "  [..] Downloading Bibata-Modern-Ice (XCursor)..."
  xc_archive="$TMP_DIR/Bibata-Modern-Ice.tar.xz"
  xc_extract="$TMP_DIR/xc"
  mkdir -p "$xc_extract"
  if download_file "$BIBATA_XCURSOR_URL" "$xc_archive" && tar -xJf "$xc_archive" -C "$xc_extract"; then
    xc_cursors="$(find "$xc_extract" -maxdepth 3 -type d -name cursors -print -quit || true)"
    if [[ -n "$xc_cursors" ]]; then
      xc_src="$(dirname "$xc_cursors")"
      mkdir -p "$TARGET_CURSOR_DIR"
      if [[ "$FORCE" -eq 1 || -L "$TARGET_CURSOR_DIR/cursors" ]]; then
        rm -rf "$TARGET_CURSOR_DIR/cursors"
      fi
      cp -rT "$xc_cursors" "$TARGET_CURSOR_DIR/cursors"
      if [[ -f "$xc_src/index.theme" ]]; then
        if [[ -L "$TARGET_CURSOR_DIR/index.theme" ]]; then
          rm -f "$TARGET_CURSOR_DIR/index.theme"
        fi
        cp -f "$xc_src/index.theme" "$TARGET_CURSOR_DIR/index.theme"
      fi
      log "  [OK] Installed Bibata-Modern-Ice XCursor -> $TARGET_CURSOR_DIR"
    else
      warn "Could not find 'cursors' directory inside Bibata-Modern-Ice XCursor archive."
      FAILED=1
    fi
  else
    warn "Failed to download or extract Bibata-Modern-Ice XCursor ($BIBATA_XCURSOR_URL)."
    FAILED=1
  fi
else
  log "  [OK] Bibata-Modern-Ice XCursor already installed ($EXISTING_XCURSOR)"
fi

# 2. Install Bibata-Modern-Ice Hyprcursor
if [[ "$NEED_HYPRCURSOR" -eq 1 ]]; then
  ensure_tmp_dir
  log "  [..] Downloading Bibata-Modern-Ice (Hyprcursor)..."
  hc_archive="$TMP_DIR/hypr_Bibata-Modern-Ice.tar.gz"
  hc_extract="$TMP_DIR/hc"
  mkdir -p "$hc_extract"
  if download_file "$BIBATA_HYPRCURSOR_URL" "$hc_archive" && tar -xzf "$hc_archive" -C "$hc_extract"; then
    hc_manifest="$(find "$hc_extract" -maxdepth 3 -type f -name manifest.hl -print -quit || true)"
    if [[ -n "$hc_manifest" ]]; then
      hc_src="$(dirname "$hc_manifest")"
      mkdir -p "$TARGET_CURSOR_DIR"
      if [[ -L "$TARGET_CURSOR_DIR/manifest.hl" ]]; then
        rm -f "$TARGET_CURSOR_DIR/manifest.hl"
      fi
      cp -f "$hc_manifest" "$TARGET_CURSOR_DIR/manifest.hl"
      if [[ -d "$hc_src/hyprcursors" ]]; then
        if [[ "$FORCE" -eq 1 || -L "$TARGET_CURSOR_DIR/hyprcursors" ]]; then
          rm -rf "$TARGET_CURSOR_DIR/hyprcursors"
        fi
        cp -rT "$hc_src/hyprcursors" "$TARGET_CURSOR_DIR/hyprcursors"
      fi
      log "  [OK] Installed Bibata-Modern-Ice Hyprcursor -> $TARGET_CURSOR_DIR"
    else
      warn "Could not find 'manifest.hl' inside Bibata-Modern-Ice Hyprcursor archive."
      FAILED=1
    fi
  else
    warn "Failed to download or extract Bibata-Modern-Ice Hyprcursor ($BIBATA_HYPRCURSOR_URL)."
    FAILED=1
  fi
else
  log "  [OK] Bibata-Modern-Ice Hyprcursor already installed ($EXISTING_HYPRCURSOR)"
fi

# 3. Dual-format completeness guard:
#    If user dir exists (e.g., Hyprcursor installed there) without XCursor 'cursors/',
#    symlink the existing system XCursor files so XCURSOR_PATH doesn't shadow them.
if [[ -d "$TARGET_CURSOR_DIR" \
  && ! -e "$TARGET_CURSOR_DIR/cursors/left_ptr" \
  && ! -e "$TARGET_CURSOR_DIR/cursors/default" \
  && -n "$EXISTING_XCURSOR" \
  && "$EXISTING_XCURSOR" != "$TARGET_CURSOR_DIR" ]]; then
  rm -rf "$TARGET_CURSOR_DIR/cursors"
  ln -sfn "$EXISTING_XCURSOR/cursors" "$TARGET_CURSOR_DIR/cursors"
  if [[ ! -e "$TARGET_CURSOR_DIR/index.theme" && -f "$EXISTING_XCURSOR/index.theme" ]]; then
    ln -sfn "$EXISTING_XCURSOR/index.theme" "$TARGET_CURSOR_DIR/index.theme"
  fi
  log "  [OK] Linked XCursor data from $EXISTING_XCURSOR into $TARGET_CURSOR_DIR"
fi

# 4. Legacy ~/.icons compatibility symlink for Bibata-Modern-Ice (libXcursor default path)
LEGACY_CURSOR_LINK="$HOME/.icons/$CURSOR_NAME"
if [[ -d "$TARGET_CURSOR_DIR" && "$TARGET_CURSOR_DIR" != "$LEGACY_CURSOR_LINK" ]]; then
  if [[ -L "$LEGACY_CURSOR_LINK" || ! -e "$LEGACY_CURSOR_LINK" ]]; then
    mkdir -p "$HOME/.icons"
    ln -sfn "$TARGET_CURSOR_DIR" "$LEGACY_CURSOR_LINK"
    log "  [OK] Linked $LEGACY_CURSOR_LINK -> $TARGET_CURSOR_DIR"
  fi
fi

# 5. Install Fluent Icon Theme (standard blue #198ee6 folders)
if [[ "$NEED_FLUENT" -eq 1 ]]; then
  ensure_tmp_dir
  log "  [..] Downloading Fluent icon theme (standard blue folders)..."
  fluent_archive="$TMP_DIR/fluent-icon-theme.tar.gz"
  fluent_extract="$TMP_DIR/fluent"
  mkdir -p "$fluent_extract"
  fluent_ok=0
  if download_file "$FLUENT_URL_PRIMARY" "$fluent_archive"; then
    fluent_ok=1
  elif download_file "$FLUENT_URL_FALLBACK" "$fluent_archive"; then
    fluent_ok=1
  fi

  if [[ "$fluent_ok" -eq 1 ]] && tar -xzf "$fluent_archive" -C "$fluent_extract"; then
    fluent_installer="$(find "$fluent_extract" -maxdepth 2 -type f -name install.sh -print -quit || true)"
    if [[ -n "$fluent_installer" ]]; then
      mkdir -p "$ICON_DIR"
      if bash "$fluent_installer" -d "$ICON_DIR" >/dev/null 2>&1; then
        if command -v gtk-update-icon-cache >/dev/null 2>&1; then
          for t in Fluent Fluent-dark Fluent-light; do
            if [[ -d "$ICON_DIR/$t" ]]; then
              gtk-update-icon-cache -qtf "$ICON_DIR/$t" 2>/dev/null || true
            fi
          done
        fi
        log "  [OK] Installed Fluent icon theme (Fluent, Fluent-light, Fluent-dark) -> $ICON_DIR"
      else
        warn "Fluent icon theme installer failed ($fluent_installer)."
        FAILED=1
      fi
    else
      warn "Could not find 'install.sh' inside Fluent icon theme archive."
      FAILED=1
    fi
  else
    warn "Failed to download or extract Fluent icon theme."
    FAILED=1
  fi
else
  log "  [OK] Fluent icon theme already installed"
fi

if [[ "$FAILED" -ne 0 ]]; then
  exit 1
fi
