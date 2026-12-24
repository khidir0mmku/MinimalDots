#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Power Profile & System Monitor Menu (Fuzzel)
# Triggered by clicking the battery icon in the Quickshell bar.

# Prevent multiple instances from opening at once
if command -v flock >/dev/null 2>&1; then
  LOCK_FILE="/tmp/minimaldots-power-profile-menu.lock"
  exec 9>"$LOCK_FILE"
  if ! flock -n 9; then
    exit 0
  fi
fi

notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "Power Profile" "$msg" 2>/dev/null || true
  fi
}

if ! command -v fuzzel >/dev/null 2>&1; then
  notify critical "'fuzzel' is not installed."
  exit 1
fi

get_active_profile() {
  if command -v powerprofilesctl >/dev/null 2>&1; then
    powerprofilesctl get 2>/dev/null | tr -d '[:space:]' || true
  elif [[ -r /sys/firmware/acpi/platform_profile ]]; then
    tr -d '[:space:]' < /sys/firmware/acpi/platform_profile || true
  fi
}

set_profile() {
  local target="$1"
  local label="$2"

  if command -v powerprofilesctl >/dev/null 2>&1; then
    local err
    if err="$(powerprofilesctl set "$target" 2>&1)"; then
      notify normal "Switched to $label"
      return 0
    fi
    notify critical "Failed to set $label: ${err:-unknown error}"
    return 1
  fi

  if [[ -w /sys/firmware/acpi/platform_profile ]]; then
    if [[ "$target" == "power-saver" ]]; then
      target="low-power"
    fi
    if printf '%s\n' "$target" > /sys/firmware/acpi/platform_profile 2>/dev/null; then
      notify normal "Switched to $label"
      return 0
    fi
    notify critical "Failed to write platform_profile for $label."
    return 1
  fi

  notify critical "'powerprofilesctl' not found. Install 'power-profiles-daemon' to switch power profiles."
  return 1
}

get_cpu_usage() {
  local u1 n1 s1 i1 w1 ir1 sr1 u2 n2 s2 i2 w2 ir2 sr2
  read -r _ u1 n1 s1 i1 w1 ir1 sr1 _ < /proc/stat
  sleep 0.15
  read -r _ u2 n2 s2 i2 w2 ir2 sr2 _ < /proc/stat

  local idle1=$((i1 + w1))
  local idle2=$((i2 + w2))
  local tot1=$((u1 + n1 + s1 + i1 + w1 + ir1 + sr1))
  local tot2=$((u2 + n2 + s2 + i2 + w2 + ir2 + sr2))
  local dt=$((tot2 - tot1))
  local di=$((idle2 - idle1))

  if (( dt > 0 )); then
    printf '%d%%' $(( (dt - di) * 100 / dt ))
  else
    printf 'N/A'
  fi
}

get_cpu_temp() {
  local hwmon name temp
  for hwmon in /sys/class/hwmon/hwmon*; do
    [[ -r "$hwmon/name" && -r "$hwmon/temp1_input" ]] || continue
    name="$(<"$hwmon/name")"
    case "$name" in
      coretemp|k10temp|zenpower|cpu_thermal|acpitz)
        temp="$(<"$hwmon/temp1_input")"
        if [[ "$temp" =~ ^[0-9]+$ ]]; then
          printf '%d°C' $((temp / 1000))
          return 0
        fi
        ;;
    esac
  done

  local tz
  for tz in /sys/class/thermal/thermal_zone*; do
    [[ -r "$tz/type" && -r "$tz/temp" ]] || continue
    name="$(<"$tz/type")"
    case "$name" in
      *pkg*|*cpu*|*CPU*|x86_pkg_temp|Tctl|Tdie)
        temp="$(<"$tz/temp")"
        if [[ "$temp" =~ ^[0-9]+$ && "$temp" -gt 0 ]]; then
          printf '%d°C' $((temp / 1000))
          return 0
        fi
        ;;
    esac
  done

  printf 'N/A'
}

get_gpu_stats() {
  local gpu_temp="N/A"
  local gpu_usage="N/A"

  # 1. NVIDIA (nvidia-smi)
  if command -v nvidia-smi >/dev/null 2>&1; then
    local out
    out="$(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 || true)"
    if [[ -n "$out" ]]; then
      local t u
      t="$(printf '%s' "$out" | awk -F',' '{gsub(/[[:space:]]/, "", $1); print $1}')"
      u="$(printf '%s' "$out" | awk -F',' '{gsub(/[[:space:]]/, "", $2); print $2}')"
      [[ "$t" =~ ^[0-9]+$ ]] && gpu_temp="${t}°C"
      [[ "$u" =~ ^[0-9]+$ ]] && gpu_usage="${u}%"
      printf '%s|%s' "$gpu_usage" "$gpu_temp"
      return 0
    fi
  fi

  # 2. AMD / DRM sysfs
  local card busy
  for card in /sys/class/drm/card*/device; do
    if [[ -r "$card/gpu_busy_percent" ]]; then
      busy="$(tr -d '[:space:]' < "$card/gpu_busy_percent" || true)"
      [[ "$busy" =~ ^[0-9]+$ ]] && gpu_usage="${busy}%"
    fi
    for hwmon in "$card"/hwmon/hwmon*; do
      if [[ -r "$hwmon/temp1_input" ]]; then
        local t
        t="$(<"$hwmon/temp1_input")"
        if [[ "$t" =~ ^[0-9]+$ && "$t" -gt 0 ]]; then
          gpu_temp="${t%???}°C"
          [[ "$gpu_temp" == "°C" ]] && gpu_temp="$((t / 1000))°C"
          break
        fi
      fi
    done
    if [[ "$gpu_usage" != "N/A" || "$gpu_temp" != "N/A" ]]; then
      break
    fi
  done

  printf '%s|%s' "$gpu_usage" "$gpu_temp"
}

get_ram_stats() {
  awk '
    /^MemTotal:/     { total = $2 }
    /^MemAvailable:/ { avail = $2 }
    END {
      if (total > 0) {
        used = total - avail
        pct = int((used * 100) / total + 0.5)
        printf "%.1f / %.1f GiB (%d%%)", used / 1048576, total / 1048576, pct
      } else {
        print "N/A"
      }
    }
  ' /proc/meminfo
}

get_battery_prompt() {
  local cap stat
  cap="$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1 || true)"
  stat="$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1 || true)"
  if [[ -n "$cap" ]]; then
    printf 'Battery %s%% (%s) ❯ ' "$cap" "${stat:-Unknown}"
  else
    printf 'Power Profile ❯ '
  fi
}

while true; do
  active="$(get_active_profile)"
  cpu_usage="$(get_cpu_usage)"
  cpu_temp="$(get_cpu_temp)"
  gpu_raw="$(get_gpu_stats)"
  gpu_usage="${gpu_raw%%|*}"
  gpu_temp="${gpu_raw#*|}"
  ram_info="$(get_ram_stats)"
  prompt="$(get_battery_prompt)"

  saver_tag=""
  balanced_tag=""
  perf_tag=""
  case "$active" in
    power-saver|low-power) saver_tag="  [Active]" ;;
    balanced)              balanced_tag="  [Active]" ;;
    performance)           perf_tag="  [Active]" ;;
  esac

  lines=(
    "󰌪  Power Saver${saver_tag}"
    "󰾅  Balanced${balanced_tag}"
    "󰓅  Performance${perf_tag}"
    "────────────────────────────────────"
    "󰍛  CPU: ${cpu_usage}  │  Temp: ${cpu_temp}"
    "󰢮  GPU: ${gpu_usage}  │  Temp: ${gpu_temp}"
    "󰘚  RAM: ${ram_info}"
  )

  idx="$(printf '%s\n' "${lines[@]}" | fuzzel --dmenu --index --prompt "$prompt" --lines "${#lines[@]}" --width 44 || true)"
  [[ -z "$idx" ]] && exit 0

  case "$idx" in
    0)
      set_profile "power-saver" "Power Saver" || true
      exit 0
      ;;
    1)
      set_profile "balanced" "Balanced" || true
      exit 0
      ;;
    2)
      set_profile "performance" "Performance" || true
      exit 0
      ;;
    *)
      # Clicking an info row refreshes live stats
      continue
      ;;
  esac
done
