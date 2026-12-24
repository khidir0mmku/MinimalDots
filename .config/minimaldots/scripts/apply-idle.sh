#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Apply idle (auto-lock / screen-off / auto-suspend) settings
# Reads settings.json, writes hypridle.conf (preserving Stow symlink), and reloads hypridle.

SETTINGS_FILE="${1:-$HOME/.config/quickshell/minimaldots/settings.json}"
HYPRIDLE_CONF="$HOME/.config/hypr/hypridle.conf"

# Defaults (minutes)
LOCK_ENABLED=true
LOCK_MIN=5
SCREEN_OFF_ENABLED=true
SCREEN_OFF_MIN=10
SUSPEND_ENABLED=true
SUSPEND_MIN=15

if [[ "${1:-}" == "--values" && $# -ge 7 ]]; then
  LOCK_ENABLED="$2"
  LOCK_MIN="$3"
  SCREEN_OFF_ENABLED="$4"
  SCREEN_OFF_MIN="$5"
  SUSPEND_ENABLED="$6"
  SUSPEND_MIN="$7"
elif [[ -f "$SETTINGS_FILE" ]]; then
  if command -v jq >/dev/null 2>&1; then
    LOCK_ENABLED="$(jq -r 'if has("idleLockEnabled") then .idleLockEnabled else true end' "$SETTINGS_FILE")"
    LOCK_MIN="$(jq -r 'if (.idleLockMinutes | type) == "number" then .idleLockMinutes else 5 end' "$SETTINGS_FILE")"
    SCREEN_OFF_ENABLED="$(jq -r 'if has("idleScreenOffEnabled") then .idleScreenOffEnabled else true end' "$SETTINGS_FILE")"
    SCREEN_OFF_MIN="$(jq -r 'if (.idleScreenOffMinutes | type) == "number" then .idleScreenOffMinutes else 10 end' "$SETTINGS_FILE")"
    SUSPEND_ENABLED="$(jq -r 'if has("idleSuspendEnabled") then .idleSuspendEnabled else true end' "$SETTINGS_FILE")"
    SUSPEND_MIN="$(jq -r 'if (.idleSuspendMinutes | type) == "number" then .idleSuspendMinutes else 15 end' "$SETTINGS_FILE")"
  elif command -v python3 >/dev/null 2>&1; then
    read -r LOCK_ENABLED LOCK_MIN SCREEN_OFF_ENABLED SCREEN_OFF_MIN SUSPEND_ENABLED SUSPEND_MIN < <(
      python3 - "$SETTINGS_FILE" <<'PY'
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        d = json.load(f)
except Exception:
    d = {}
def b(k, default=True):
    v = d.get(k, default)
    return "true" if (v is True) else "false"
def n(k, default):
    v = d.get(k, default)
    try:
        return max(1, min(180, int(v)))
    except Exception:
        return default
print(
    b("idleLockEnabled", True), n("idleLockMinutes", 5),
    b("idleScreenOffEnabled", True), n("idleScreenOffMinutes", 10),
    b("idleSuspendEnabled", True), n("idleSuspendMinutes", 15),
)
PY
    )
  fi
fi

# Sanitize integer minutes (1..180)
sanitize_min() {
  local val="$1"
  local fallback="$2"
  if [[ "$val" =~ ^[0-9]+$ ]] && (( val >= 1 && val <= 180 )); then
    echo "$val"
  else
    echo "$fallback"
  fi
}

LOCK_MIN="$(sanitize_min "$LOCK_MIN" 5)"
SCREEN_OFF_MIN="$(sanitize_min "$SCREEN_OFF_MIN" 10)"
SUSPEND_MIN="$(sanitize_min "$SUSPEND_MIN" 15)"

mkdir -p "$(dirname "$HYPRIDLE_CONF")"

# Resolve symlink target if present so Stow symlink stays intact
TARGET_CONF="$HYPRIDLE_CONF"
if [[ -L "$HYPRIDLE_CONF" ]]; then
  resolved="$(readlink -f "$HYPRIDLE_CONF" 2>/dev/null || true)"
  [[ -n "$resolved" ]] && TARGET_CONF="$resolved"
fi

{
  cat <<'EOF'
# ==========================================
# MinimalDots — Hypridle (Auto Lock / DPMS / Suspend)
# Generated from settings.json via apply-idle.sh
# ==========================================

general {
    lock_cmd = pidof hyprlock >/dev/null 2>&1 || hyprlock
    before_sleep_cmd = pidof hyprlock >/dev/null 2>&1 || loginctl lock-session
    after_sleep_cmd = hyprctl dispatch dpms on
    inhibit_sleep = 2
}
EOF

  if [[ "$LOCK_ENABLED" == "true" ]]; then
    cat <<EOF

# Lock screen after ${LOCK_MIN} minute(s) of inactivity
listener {
    timeout = $((LOCK_MIN * 60))
    on-timeout = pidof hyprlock >/dev/null 2>&1 || loginctl lock-session
}
EOF
  fi

  if [[ "$SCREEN_OFF_ENABLED" == "true" ]]; then
    cat <<EOF

# Turn off screen after ${SCREEN_OFF_MIN} minute(s) of inactivity
listener {
    timeout = $((SCREEN_OFF_MIN * 60))
    on-timeout = hyprctl dispatch dpms off
    on-resume = hyprctl dispatch dpms on
}
EOF
  fi

  if [[ "$SUSPEND_ENABLED" == "true" ]]; then
    cat <<EOF

# Suspend (Sleep) after ${SUSPEND_MIN} minute(s) of inactivity
listener {
    timeout = $((SUSPEND_MIN * 60))
    on-timeout = systemctl suspend || loginctl suspend
}
EOF
  fi
} > "$TARGET_CONF"

# Reload hypridle if it's installed
if command -v hypridle >/dev/null 2>&1; then
  pkill -x hypridle >/dev/null 2>&1 || true
  if [[ "$LOCK_ENABLED" == "true" || "$SCREEN_OFF_ENABLED" == "true" || "$SUSPEND_ENABLED" == "true" ]]; then
    sleep 0.15
    if command -v uwsm >/dev/null 2>&1; then
      nohup setsid uwsm app -- hypridle </dev/null >/dev/null 2>&1 &
    else
      nohup setsid hypridle </dev/null >/dev/null 2>&1 &
    fi
    disown || true
  fi
fi
