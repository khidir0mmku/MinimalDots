#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MinimalDots - Dependency Installation Script
# Matches the "4. Dependencies" section in README.md
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

REQUIRED_PKGS=(
  hyprland
  quickshell
  matugen
  awww
  fuzzel
  kitty
  fish
  starship
  ttf-jetbrains-mono-nerd
  bash
  python
  gawk
  util-linux
  stow
  brightnessctl # screen backlight brightness control
  wireplumber   # provides wpctl for volume and mute control
)

RECOMMENDED_PKGS=(
  pipewire       # core audio server
  pipewire-pulse # PulseAudio compatibility layer
  playerctl      # media key playback control (play/pause, next, prev)
  fastfetch
  lsd
  fzf
  networkmanager
  bluez
  bluez-utils
  wl-clipboard # provides wl-paste, wl-copy (clipboard & screenshots)
  cliphist
  hypridle
  hyprlock     # screen locker
  uwsm         # session launcher used in minimaldots.lua autostart
  grim         # screenshot capture
  slurp        # region selector for screenshots & screen recording
  hyprpicker   # freeze screen during area screenshot selection
  satty        # screenshot annotation editor
  wf-recorder  # screen recorder
  pavucontrol
  curl                      # downloads Fileman & theme installers
  libnotify
  xdg-utils                 # provides xdg-open, xdg-mime
  glib2                     # provides gsettings
  gsettings-desktop-schemas # GNOME/GTK desktop schemas for gsettings
  dconf                     # persistent GSettings backend for GTK4/Fileman/xdg-desktop-portal-gtk
  fluent-icon-theme         # default icon theme (AUR)
  bibata-cursor-theme-bin   # default cursor theme: Bibata-Modern-Ice (AUR)
  libsixel                  # provides img2sixel
  geoclue                   # geolocation service (geoclue.service)
)

OPTIONAL_PKGS=(
  muslimtify   # Muslimtify prayer times Quickshell plugin (AUR)
  hyprpaper
)

INCLUDE_RECOMMENDED=true
INCLUDE_OPTIONAL=false
NON_INTERACTIVE=false
DRY_RUN=false

usage() {
  cat <<'EOF'
Usage: ./install-deps.sh [OPTIONS]

Options:
  --required-only   Install required dependencies only (skip recommended packages)
  --with-optional   Also install optional packages (muslimtify, hyprpaper)
  -y, --yes         Non-interactive mode (--noconfirm)
  --dry-run         Print package lists and commands without installing
  -h, --help        Show this help message

Notes:
  Automatic installation supports Arch Linux and Arch-based distros (pacman,
  plus paru/yay for packages not found in the official repositories).
EOF
}

for arg in "$@"; do
  case "$arg" in
    --required-only)
      INCLUDE_RECOMMENDED=false
      ;;
    --with-optional)
      INCLUDE_OPTIONAL=true
      ;;
    -y|--yes)
      NON_INTERACTIVE=true
      ;;
    --dry-run)
      DRY_RUN=true
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown option: $arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

echo "==> MinimalDots: Checking & Installing Dependencies"

# Build target package list
TARGET_PKGS=("${REQUIRED_PKGS[@]}")
if [[ "$INCLUDE_RECOMMENDED" == true ]]; then
  TARGET_PKGS+=("${RECOMMENDED_PKGS[@]}")
fi
if [[ "$INCLUDE_OPTIONAL" == true ]]; then
  TARGET_PKGS+=("${OPTIONAL_PKGS[@]}")
fi

# Check whether running on Arch / Arch-based
if ! command -v pacman >/dev/null 2>&1; then
  echo ""
  echo "Error: 'pacman' was not found."
  echo "Automatic installation currently supports Arch Linux and derivatives only."
  echo "Please install the following packages manually using your package manager:"
  echo ""
  echo "  Required    : ${REQUIRED_PKGS[*]}"
  echo "  Recommended : ${RECOMMENDED_PKGS[*]}"
  echo "  Optional    : ${OPTIONAL_PKGS[*]}"
  echo "  Fileman     : https://github.com/0znio/fileman (curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh)"
  exit 1
fi

# Detect sudo prefix (empty if already root)
SUDO=""
if [[ "${EUID}" -ne 0 ]]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    echo "Error: 'sudo' was not found and the script is not running as root." >&2
    exit 1
  fi
fi

# Detect AUR helper if needed later
AUR_HELPER=""
if command -v paru >/dev/null 2>&1; then
  AUR_HELPER="paru"
elif command -v yay >/dev/null 2>&1; then
  AUR_HELPER="yay"
fi

# Dynamically split official repo vs AUR packages
REPO_PKGS=()
AUR_PKGS=()

echo "==> Checking package availability in repositories..."
for pkg in "${TARGET_PKGS[@]}"; do
  if pacman -Si "$pkg" >/dev/null 2>&1; then
    REPO_PKGS+=("$pkg")
  else
    AUR_PKGS+=("$pkg")
  fi
done

echo ""
echo "Packages to process:"
echo "  Official repo (${#REPO_PKGS[@]}): ${REPO_PKGS[*]:-(none)}"
if [[ "${#AUR_PKGS[@]}" -gt 0 ]]; then
  echo "  AUR/other (${#AUR_PKGS[@]}): ${AUR_PKGS[*]}"
fi
echo ""

PACMAN_FLAGS=(-S --needed)
if [[ "$NON_INTERACTIVE" == true ]]; then
  PACMAN_FLAGS+=(--noconfirm)
fi

if [[ "$DRY_RUN" == true ]]; then
  echo "[dry-run] Commands that would be executed:"
  if [[ "${#REPO_PKGS[@]}" -gt 0 ]]; then
    echo "  ${SUDO:+$SUDO }pacman ${PACMAN_FLAGS[*]} ${REPO_PKGS[*]}"
  fi
  if [[ "${#AUR_PKGS[@]}" -gt 0 ]]; then
    if [[ -n "$AUR_HELPER" ]]; then
      echo "  $AUR_HELPER ${PACMAN_FLAGS[*]} ${AUR_PKGS[*]}"
    else
      echo "  # Install an AUR helper (paru/yay), then:"
      echo "  # paru/yay ${PACMAN_FLAGS[*]} ${AUR_PKGS[*]}"
    fi
  fi
  if [[ "$INCLUDE_RECOMMENDED" == true ]]; then
    if command -v fileman >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/fileman" ]]; then
      echo "  # fileman is already installed"
    elif [[ "$NON_INTERACTIVE" == true ]]; then
      echo "  curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh -s -- --yes --no-portal"
    else
      echo "  curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh"
    fi
    echo "  bash $REPO_DIR/.config/minimaldots/scripts/install-themes.sh"
    echo "  xdg-mime default dev.fileman.Files.desktop inode/directory"
    echo "  ${SUDO:+$SUDO }systemctl enable --now geoclue.service"
  fi
  exit 0
fi

# Install packages from official repositories
if [[ "${#REPO_PKGS[@]}" -gt 0 ]]; then
  echo "==> Installing packages from official repositories..."
  ${SUDO} pacman "${PACMAN_FLAGS[@]}" "${REPO_PKGS[@]}"
fi

# Install packages outside official repositories via an AUR helper
if [[ "${#AUR_PKGS[@]}" -gt 0 ]]; then
  echo ""
  echo "==> Handling packages outside official repositories: ${AUR_PKGS[*]}"
  if [[ -z "$AUR_HELPER" ]]; then
    echo "Warning: No AUR helper (paru/yay) found."
    if [[ "$NON_INTERACTIVE" == true ]]; then
      echo "Skipping AUR installation in non-interactive mode."
      echo "Please install the following packages manually: ${AUR_PKGS[*]}"
    else
      read -r -p "Would you like to install 'yay-bin' from the AUR now? [y/N]: " ans
      if [[ "$ans" =~ ^[Yy]$ ]]; then
        if [[ "${EUID}" -eq 0 ]]; then
          echo "Error: Do not build AUR packages as root. Run as a regular user." >&2
          exit 1
        fi
        ${SUDO} pacman -S --needed base-devel git
        tmp_dir="$(mktemp -d)"
        trap 'rm -rf "$tmp_dir"' EXIT
        git clone https://aur.archlinux.org/yay-bin.git "$tmp_dir/yay-bin"
        (cd "$tmp_dir/yay-bin" && makepkg -si)
        AUR_HELPER="yay"
      else
        echo "Skipping AUR installation. Please install manually: ${AUR_PKGS[*]}"
      fi
    fi
  fi

  if [[ -n "$AUR_HELPER" ]]; then
    if [[ "${EUID}" -eq 0 ]]; then
      echo "Warning: '$AUR_HELPER' should not be run as root."
      echo "Run as a regular user: $AUR_HELPER ${PACMAN_FLAGS[*]} ${AUR_PKGS[*]}"
    else
      echo "==> Installing AUR packages using $AUR_HELPER..."
      "$AUR_HELPER" "${PACMAN_FLAGS[@]}" "${AUR_PKGS[@]}" \
        || echo "Warning: Some AUR packages failed to install; continuing..."
    fi
  fi
fi

# Install Fileman, ensure Fluent/Bibata themes, and set default directory handler
if [[ "$INCLUDE_RECOMMENDED" == true ]]; then
  echo ""
  if command -v fileman >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/fileman" ]]; then
    echo "==> Fileman is already installed."
  elif ! command -v curl >/dev/null 2>&1; then
    echo "Warning: 'curl' was not found; skipping Fileman installation."
    echo "Install manually: curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh"
  else
    echo "==> Installing Fileman (https://github.com/0znio/fileman)..."
    if [[ "$NON_INTERACTIVE" == true ]]; then
      curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh -s -- --yes --no-portal \
        || echo "Warning: Fileman installation failed. Install manually: curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh"
    else
      curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh \
        || echo "Warning: Fileman installation failed. Install manually: curl -fsSL https://raw.githubusercontent.com/0znio/fileman/main/install.sh | sh"
    fi
  fi

  if [[ -f "$REPO_DIR/.config/minimaldots/scripts/install-themes.sh" ]]; then
    echo ""
    echo "==> Ensuring Fluent icons (blue folders) & Bibata-Modern-Ice cursor (XCursor + Hyprcursor)..."
    bash "$REPO_DIR/.config/minimaldots/scripts/install-themes.sh" \
      || echo "Warning: Theme installation incomplete. Retry later: bash $REPO_DIR/.config/minimaldots/scripts/install-themes.sh"
  fi

  if command -v xdg-mime >/dev/null 2>&1 && {
    [[ -f "/usr/local/share/applications/dev.fileman.Files.desktop" ]] \
      || [[ -f "/usr/share/applications/dev.fileman.Files.desktop" ]] \
      || [[ -f "$HOME/.local/share/applications/dev.fileman.Files.desktop" ]]
  }; then
    xdg-mime default dev.fileman.Files.desktop inode/directory 2>/dev/null || true
  fi
fi

# Enable and start geoclue.service when recommended packages are included
if [[ "$INCLUDE_RECOMMENDED" == true ]] && command -v systemctl >/dev/null 2>&1; then
  echo ""
  echo "==> Enabling and starting geoclue.service..."
  ${SUDO} systemctl enable --now geoclue.service || echo "Warning: Could not enable/start geoclue.service. Run manually: sudo systemctl enable --now geoclue.service"
fi

echo ""
echo "==> Done! All selected MinimalDots dependencies have been processed."
echo ""
echo "Next steps:"
echo "  1. Symlink the config directories into ~/.config/ (see section 5 in README.md)"
echo "  2. Make sure scripts are executable:"
echo "     chmod +x .config/minimaldots/scripts/*.sh .config/quickshell/minimaldots/plugins/muslimtify/scripts/*.sh"
echo "  3. If using NetworkManager / Bluetooth / Geoclue, ensure their services are enabled:"
echo "     sudo systemctl enable --now NetworkManager"
echo "     sudo systemctl enable --now bluetooth"
echo "     sudo systemctl enable --now geoclue.service"
echo "  4. If using the Muslimtify plugin, enable its daemon:"
echo "     muslimtify daemon install && muslimtify daemon status"
echo "  5. (Optional) Use Fileman for system Open/Save dialogs:"
echo "     fileman-portal --enable"
echo "  6. Reload Hyprland & Quickshell:"
echo "     hyprctl reload && pkill -x qs; qs -p ~/.config/quickshell/minimaldots &"
