#!/usr/bin/env bash
set -euo pipefail

# Prevent multiple Bluetooth menu instances from opening at once
if command -v flock >/dev/null 2>&1; then
  LOCK_FILE="/tmp/minimaldots-bluetooth-menu.lock"
  exec 9>"$LOCK_FILE"
  if ! flock -n 9; then
    exit 0
  fi
fi

notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "Bluetooth" "$msg" 2>/dev/null || true
  fi
}

if ! command -v bluetoothctl >/dev/null 2>&1; then
  notify critical "bluetoothctl not found. Install bluez and bluez-utils first."
  exit 1
fi

if ! command -v fuzzel >/dev/null 2>&1; then
  notify critical "fuzzel not found."
  exit 1
fi

strip_ansi() {
  sed 's/\x1b\[[0-9;]*m//g'
}

get_controller_info() {
  bluetoothctl show 2>/dev/null | strip_ansi || true
}

is_powered() {
  local info
  info="$(get_controller_info)"
  [[ -n "$info" ]] && grep -q "Powered: yes" <<< "$info"
}

has_controller() {
  local info
  info="$(get_controller_info)"
  [[ -n "$info" ]] && grep -q "Controller " <<< "$info"
}

get_devices_by_filter() {
  local filter="$1"
  local out=""
  out="$(bluetoothctl devices "$filter" 2>/dev/null | strip_ansi || true)"
  if [[ -z "$out" && "$filter" == "Paired" ]]; then
    out="$(bluetoothctl paired-devices 2>/dev/null | strip_ansi || true)"
  fi
  printf '%s\n' "$out"
}

get_device_battery() {
  local mac="$1"
  local pct=""

  pct="$(bluetoothctl info "$mac" 2>/dev/null | strip_ansi | sed -n 's/.*Battery Percentage:.*(\([0-9][0-9]*\)).*/\1/p' | head -n1 || true)"

  if [[ -z "$pct" ]] && command -v upower >/dev/null 2>&1; then
    local mac_us dev_path
    mac_us="${mac//:/_}"
    dev_path="$(upower -e 2>/dev/null | grep -i "$mac_us" | head -n1 || true)"
    if [[ -n "$dev_path" ]]; then
      pct="$(upower -i "$dev_path" 2>/dev/null | awk '/percentage:/ {gsub(/%/, "", $2); print int($2); exit}' || true)"
    fi
  fi

  if [[ "$pct" =~ ^[0-9]+$ ]]; then
    printf '%s\n' "$pct"
  fi
}

battery_icon() {
  local pct="${1:-0}"
  if (( pct >= 90 )); then
    printf '󰁹'
  elif (( pct >= 60 )); then
    printf '󰂀'
  elif (( pct >= 30 )); then
    printf '󰁽'
  else
    printf '󰁺'
  fi
}

power_on_bluetooth() {
  if command -v rfkill >/dev/null 2>&1; then
    rfkill unblock bluetooth >/dev/null 2>&1 || true
  fi
  local err
  if err="$(bluetoothctl power on 2>&1)"; then
    return 0
  fi
  notify critical "Failed to turn on Bluetooth: $err"
  return 1
}

connect_device() {
  local mac="$1"
  local name="$2"
  local paired="$3"

  notify low "Connecting to $name..."

  if [[ "$paired" != "yes" ]]; then
    local pair_err
    if ! pair_err="$(bluetoothctl pair "$mac" 2>&1)"; then
      if [[ "$pair_err" != *"AlreadyExists"* ]]; then
        notify critical "Failed to pair with $name: $pair_err"
        return 1
      fi
    fi
    bluetoothctl trust "$mac" >/dev/null 2>&1 || true
  fi

  local err
  if err="$(bluetoothctl connect "$mac" 2>&1)"; then
    notify normal "Connected to $name"
    return 0
  fi

  notify critical "Failed to connect to $name: $err"
  return 1
}

show_device_actions() {
  local mac="$1"
  local name="$2"
  local connected="$3"
  local paired="$4"
  local battery="${5:-}"

  local actions=()
  if [[ "$connected" == "yes" ]]; then
    actions+=("󰂲  Disconnect")
  else
    actions+=("󰂱  Connect")
  fi

  if [[ "$paired" == "yes" ]]; then
    actions+=("󰆴  Forget")
  fi
  actions+=("  Back")

  local prompt_title="$name"
  if [[ -n "$battery" ]]; then
    prompt_title="$name ($battery%)"
  fi

  local line_count="${#actions[@]}"
  local action
  action="$(printf '%s\n' "${actions[@]}" | fuzzel --dmenu --prompt "$prompt_title ❯ " --lines "$line_count" --width 38 || true)"
  [[ -z "$action" ]] && return 2

  case "$action" in
    *"Connect"*)
      connect_device "$mac" "$name" "$paired" || true
      return 0
      ;;
    *"Disconnect"*)
      local err
      if err="$(bluetoothctl disconnect "$mac" 2>&1)"; then
        notify normal "Disconnected from $name"
      else
        notify critical "Failed to disconnect $name: $err"
      fi
      return 0
      ;;
    *"Forget"*)
      local err
      if err="$(bluetoothctl remove "$mac" 2>&1)"; then
        notify normal "Removed device $name"
      else
        notify critical "Failed to remove $name: $err"
      fi
      return 0
      ;;
    *"Back"*)
      return 1
      ;;
  esac
}

main() {
  if ! has_controller; then
    notify critical "Bluetooth adapter not found. Make sure the bluetooth service is enabled (sudo systemctl enable --now bluetooth)."
    exit 1
  fi

  while true; do
    if ! is_powered; then
      local off_choice
      off_choice="$(printf '%s\n' "󰂯  Turn On Bluetooth" | fuzzel --dmenu --prompt "Bluetooth (Off) ❯ " --lines 1 --width 32 || true)"
      if [[ "$off_choice" == *"Turn On Bluetooth"* ]]; then
        if power_on_bluetooth; then
          notify low "Bluetooth turned on..."
          sleep 1
          continue
        fi
      fi
      exit 0
    fi

    declare -A paired_map=()
    declare -A connected_map=()

    while IFS= read -r line; do
      [[ "$line" == Device\ * ]] || continue
      local _ mac _name
      read -r _ mac _name <<< "$line"
      [[ -n "$mac" ]] && paired_map["$mac"]=1
    done < <(get_devices_by_filter "Paired")

    while IFS= read -r line; do
      [[ "$line" == Device\ * ]] || continue
      local _ mac _name
      read -r _ mac _name <<< "$line"
      [[ -n "$mac" ]] && connected_map["$mac"]=1
    done < <(get_devices_by_filter "Connected")

    # Collect all devices and sort: Connected -> Paired -> Others
    declare -a raw_entries=()
    declare -A seen_mac=()

    while IFS= read -r line; do
      [[ "$line" == Device\ * ]] || continue
      local _ mac name
      read -r _ mac name <<< "$line"
      [[ -z "$mac" ]] && continue
      [[ -n "${seen_mac[$mac]+x}" ]] && continue
      seen_mac["$mac"]=1

      [[ -z "$name" ]] && name="$mac"

      local is_conn="no"
      local is_pair="no"
      local priority=3
      if [[ -n "${connected_map[$mac]+x}" ]]; then
        is_conn="yes"
        is_pair="yes"
        priority=1
      elif [[ -n "${paired_map[$mac]+x}" ]]; then
        is_pair="yes"
        priority=2
      fi

      raw_entries+=("${priority}|${is_conn}|${is_pair}|${mac}|${name}")
    done < <(bluetoothctl devices 2>/dev/null | strip_ansi || true)

    labels=()
    meta_mac=()
    meta_name=()
    meta_conn=()
    meta_pair=()
    meta_bat=()

    if [[ "${#raw_entries[@]}" -gt 0 ]]; then
      while IFS='|' read -r _priority is_conn is_pair mac name; do
        local icon status_tag bat="" bat_tag=""
        if [[ "$is_conn" == "yes" ]]; then
          icon="󰂱"
          status_tag="  [Connected]"
          bat="$(get_device_battery "$mac" || true)"
        elif [[ "$is_pair" == "yes" ]]; then
          icon="󰂯"
          status_tag="  [Paired]"
          bat="$(get_device_battery "$mac" || true)"
        else
          icon="󰂰"
          status_tag=""
        fi

        if [[ -n "$bat" ]]; then
          bat_tag="  $(battery_icon "$bat") ${bat}%"
        fi

        labels+=("$icon  ${name}${bat_tag}${status_tag}")
        meta_mac+=("$mac")
        meta_name+=("$name")
        meta_conn+=("$is_conn")
        meta_pair+=("$is_pair")
        meta_bat+=("$bat")
      done < <(printf '%s\n' "${raw_entries[@]}" | sort -t'|' -k1,1n -k5,5f)
    fi

    # Append quick actions at the bottom
    labels+=("󰑐  Rescan")
    labels+=("󰂲  Turn Off Bluetooth")

    local total_lines="${#labels[@]}"
    local display_lines="$total_lines"
    (( display_lines > 12 )) && display_lines=12

    local choice
    choice="$(printf '%s\n' "${labels[@]}" | fuzzel --dmenu --prompt "Bluetooth ❯ " --lines "$display_lines" --width 52 || true)"
    [[ -z "$choice" ]] && exit 0

    case "$choice" in
      *"Rescan"*)
        notify low "Scanning for Bluetooth devices (6s)..."
        bluetoothctl --timeout 6 scan on >/dev/null 2>&1 || true
        continue
        ;;
      *"Turn Off Bluetooth"*)
        local err
        if err="$(bluetoothctl power off 2>&1)"; then
          notify normal "Bluetooth turned off"
        else
          notify critical "Failed to turn off Bluetooth: $err"
        fi
        exit 0
        ;;
    esac

    local selected_idx=-1
    for i in "${!labels[@]}"; do
      if [[ "${labels[$i]}" == "$choice" ]]; then
        selected_idx="$i"
        break
      fi
    done
    (( selected_idx < 0 )) && exit 0

    local mac="${meta_mac[$selected_idx]}"
    local name="${meta_name[$selected_idx]}"
    local connected="${meta_conn[$selected_idx]}"
    local paired="${meta_pair[$selected_idx]}"
    local battery="${meta_bat[$selected_idx]}"

    if show_device_actions "$mac" "$name" "$connected" "$paired" "$battery"; then
      exit 0
    else
      rc=$?
      if (( rc == 1 )); then
        continue
      fi
      exit 0
    fi
  done
}

main "$@"
