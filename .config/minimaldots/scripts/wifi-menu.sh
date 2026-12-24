#!/usr/bin/env bash
set -euo pipefail

# Prevent multiple Wi-Fi menu instances from opening at once
if command -v flock >/dev/null 2>&1; then
  LOCK_FILE="/tmp/minimaldots-wifi-menu.lock"
  exec 9>"$LOCK_FILE"
  if ! flock -n 9; then
    exit 0
  fi
fi

notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "Wi-Fi" "$msg" 2>/dev/null || true
  fi
}

if ! command -v nmcli >/dev/null 2>&1; then
  notify critical "nmcli not found. Install NetworkManager first."
  exit 1
fi

if ! command -v fuzzel >/dev/null 2>&1; then
  notify critical "fuzzel not found."
  exit 1
fi

# Unescape special characters from nmcli -t output
unescape_nmcli() {
  local s="$1"
  s="${s//\\:/:}"
  s="${s//\\\\/\\}"
  printf '%s' "$s"
}

signal_icon() {
  local sig="${1:-0}"
  if (( sig >= 75 )); then
    printf '󰤨'
  elif (( sig >= 50 )); then
    printf '󰤥'
  elif (( sig >= 25 )); then
    printf '󰤢'
  else
    printf '󰤟'
  fi
}

get_saved_wifi_connections() {
  nmcli -t -f TYPE,NAME connection show 2>/dev/null | while IFS= read -r line; do
    [[ "$line" == 802-11-wireless:* ]] || continue
    local name="${line#802-11-wireless:}"
    unescape_nmcli "$name"
    printf '\n'
  done
}

# Find saved connection profile name matching SSID
find_saved_connection() {
  local target_ssid="$1"
  local line name rest uuid conn_ssid

  while IFS= read -r line; do
    [[ "$line" == 802-11-wireless:* ]] || continue
    name="$(unescape_nmcli "${line#802-11-wireless:}")"
    if [[ "$name" == "$target_ssid" ]]; then
      printf '%s\n' "$name"
      return 0
    fi
  done < <(nmcli -t -f TYPE,NAME connection show 2>/dev/null)

  # Fallback: match via 802-11-wireless.ssid property
  while IFS= read -r line; do
    [[ "$line" == 802-11-wireless:* ]] || continue
    rest="${line#802-11-wireless:}"
    uuid="${rest%%:*}"
    name="$(unescape_nmcli "${rest#*:}")"
    conn_ssid="$(nmcli -g 802-11-wireless.ssid connection show "$uuid" 2>/dev/null || true)"
    if [[ "$conn_ssid" == "$target_ssid" ]]; then
      printf '%s\n' "$name"
      return 0
    fi
  done < <(nmcli -t -f TYPE,UUID,NAME connection show 2>/dev/null)
}

connect_network() {
  local ssid="$1"
  local security="$2"
  local saved_conn="$3"

  if [[ -n "$saved_conn" ]]; then
    notify low "Connecting to $ssid..."
    if err="$(nmcli connection up id "$saved_conn" 2>&1)"; then
      notify normal "Connected to $ssid"
      return 0
    fi
    notify critical "Failed to connect to $ssid: $err"
    return 1
  fi

  if [[ -n "$security" && "$security" != "--" ]]; then
    local password
    password="$(printf '' | fuzzel --dmenu --password --prompt "Password ($ssid) ❯ " --lines 0 --width 36 || true)"
    [[ -z "$password" ]] && return 0

    notify low "Connecting to $ssid..."
    if err="$(nmcli device wifi connect "$ssid" password "$password" 2>&1)"; then
      notify normal "Connected to $ssid"
      return 0
    fi
    notify critical "Failed to connect to $ssid: $err"
    return 1
  else
    notify low "Connecting to $ssid..."
    if err="$(nmcli device wifi connect "$ssid" 2>&1)"; then
      notify normal "Connected to $ssid"
      return 0
    fi
    notify critical "Failed to connect to $ssid: $err"
    return 1
  fi
}

show_network_actions() {
  local ssid="$1"
  local active="$2"
  local security="$3"
  local saved_conn="$4"

  local actions=()
  if [[ "$active" == "yes" ]]; then
    actions+=("󰤮  Disconnect")
  else
    actions+=("󰤨  Connect")
  fi

  if [[ -n "$saved_conn" ]]; then
    actions+=("󰆴  Forget")
  fi
  actions+=("  Back")

  local line_count="${#actions[@]}"
  local action
  action="$(printf '%s\n' "${actions[@]}" | fuzzel --dmenu --prompt "$ssid ❯ " --lines "$line_count" --width 34 || true)"
  [[ -z "$action" ]] && return 2

  case "$action" in
    *"Connect"*)
      connect_network "$ssid" "$security" "$saved_conn" || true
      return 0
      ;;
    *"Disconnect"*)
      local wifi_dev
      wifi_dev="$(nmcli -t -f DEVICE,TYPE dev status 2>/dev/null | awk -F: '$2=="wifi" {print $1; exit}')"
      if [[ -n "$wifi_dev" ]] && err="$(nmcli device disconnect "$wifi_dev" 2>&1)"; then
        notify normal "Disconnected from $ssid"
      else
        notify critical "Failed to disconnect $ssid: ${err:-Wi-Fi device not found}"
      fi
      return 0
      ;;
    *"Forget"*)
      if [[ -n "$saved_conn" ]]; then
        if err="$(nmcli connection delete id "$saved_conn" 2>&1)"; then
          notify normal "Forgot network $ssid"
        else
          notify critical "Failed to forget $ssid: $err"
        fi
      else
        notify low "Network $ssid is not saved"
      fi
      return 0
      ;;
    *"Back"*)
      return 1
      ;;
  esac
}

main() {
  local rescan_mode="auto"

  while true; do
    local radio_state
    radio_state="$(nmcli radio wifi 2>/dev/null || echo "disabled")"

    if [[ "$radio_state" != "enabled" ]]; then
      local off_choice
      off_choice="$(printf '%s\n' "󰤨  Turn On Wi-Fi" | fuzzel --dmenu --prompt "Wi-Fi (Off) ❯ " --lines 1 --width 30 || true)"
      if [[ "$off_choice" == *"Turn On Wi-Fi"* ]]; then
        if err="$(nmcli radio wifi on 2>&1)"; then
          notify low "Wi-Fi turned on, scanning networks..."
          sleep 1
          rescan_mode="yes"
          continue
        fi
        notify critical "Failed to turn on Wi-Fi: $err"
      fi
      exit 0
    fi

    # Refresh scan results in the background without blocking the menu or holding the lock fd
    if [[ "$rescan_mode" == "auto" ]]; then
      (nmcli device wifi rescan >/dev/null 2>&1 || true) 9>&- &
    fi

    # Collect saved networks for status tags
    declare -A saved_map=()
    while IFS= read -r conn_name; do
      [[ -n "$conn_name" ]] && saved_map["$conn_name"]=1
    done < <(get_saved_wifi_connections)

    # Collect Wi-Fi networks (SSID last to handle SSIDs containing ':')
    declare -A seen_ssid=()
    labels=()
    meta_active=()
    meta_sec=()
    meta_ssid=()

    while IFS= read -r raw_line; do
      [[ -z "$raw_line" ]] && continue
      local active signal security raw_ssid ssid
      active="${raw_line%%:*}"
      raw_line="${raw_line#*:}"
      signal="${raw_line%%:*}"
      raw_line="${raw_line#*:}"
      security="${raw_line%%:*}"
      raw_ssid="${raw_line#*:}"
      ssid="$(unescape_nmcli "$raw_ssid")"

      # Skip hidden / duplicate networks
      [[ -z "$ssid" ]] && continue
      if [[ -n "${seen_ssid[$ssid]+x}" ]]; then
        continue
      fi
      seen_ssid["$ssid"]=1

      local icon lock status_tag
      icon="$(signal_icon "$signal")"
      if [[ -n "$security" && "$security" != "--" ]]; then
        lock="󰌾"
      else
        lock=" "
      fi

      if [[ "$active" == "yes" ]]; then
        status_tag="  [Connected]"
      elif [[ -n "${saved_map[$ssid]+x}" ]]; then
        status_tag="  [Saved]"
      else
        status_tag=""
      fi

      labels+=("$icon  $lock  $ssid (${signal}%)${status_tag}")
      meta_active+=("$active")
      meta_sec+=("$security")
      meta_ssid+=("$ssid")
    done < <(nmcli -t -f ACTIVE,SIGNAL,SECURITY,SSID device wifi list --rescan "$rescan_mode" 2>/dev/null | sort -t: -k1,1r -k2,2nr)

    rescan_mode="auto"

    # Append quick actions at the bottom
    labels+=("󰑐  Rescan")
    labels+=("󰤮  Turn Off Wi-Fi")

    local total_lines="${#labels[@]}"
    local display_lines="$total_lines"
    (( display_lines > 12 )) && display_lines=12

    local choice
    choice="$(printf '%s\n' "${labels[@]}" | fuzzel --dmenu --prompt "Wi-Fi ❯ " --lines "$display_lines" --width 46 || true)"
    [[ -z "$choice" ]] && exit 0

    case "$choice" in
      *"Rescan"*)
        notify low "Rescanning Wi-Fi networks..."
        rescan_mode="yes"
        continue
        ;;
      *"Turn Off Wi-Fi"*)
        if err="$(nmcli radio wifi off 2>&1)"; then
          notify normal "Wi-Fi turned off"
        else
          notify critical "Failed to turn off Wi-Fi: $err"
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

    local ssid="${meta_ssid[$selected_idx]}"
    local active="${meta_active[$selected_idx]}"
    local security="${meta_sec[$selected_idx]}"
    local saved_conn
    saved_conn="$(find_saved_connection "$ssid" || true)"

    if show_network_actions "$ssid" "$active" "$security" "$saved_conn"; then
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
