#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Configure physical power button behavior via systemd-logind
#   Short press (1x)  -> suspend (Sleep)
#   Long press (hold) -> poweroff (Shutdown)
CONF_DIR="/etc/systemd/logind.conf.d"
CONF_FILE="$CONF_DIR/minimaldots-power.conf"

if ! command -v sudo >/dev/null 2>&1 && [[ "${EUID}" -ne 0 ]]; then
  echo "Error: run this script as root or install sudo." >&2
  exit 1
fi

SUDO=""
[[ "${EUID}" -ne 0 ]] && SUDO="sudo"

echo "==> Writing $CONF_FILE"
${SUDO} mkdir -p "$CONF_DIR"
${SUDO} tee "$CONF_FILE" >/dev/null <<'EOF'
# Managed by MinimalDots (setup-power-button.sh)
[Login]
HandlePowerKey=suspend
HandlePowerKeyLongPress=poweroff
EOF

echo "==> Reloading systemd-logind configuration"
${SUDO} systemctl kill -s HUP systemd-logind 2>/dev/null || ${SUDO} systemctl reload systemd-logind 2>/dev/null || true

echo "==> Done!"
echo "    Short press (1x)  : Sleep (suspend)"
echo "    Long press (hold) : Shutdown (poweroff)"
echo "    Note: systemd-logind uses its default long-press threshold (~5s),"
echo "    or your laptop firmware (EC/ACPI) threshold if shorter."
