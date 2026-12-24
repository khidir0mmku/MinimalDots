#!/usr/bin/env bash
set -euo pipefail

# MinimalDots — Notification History Menu (Quickshell NotificationServer + fuzzel)
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/minimaldots"
HISTORY_FILE="$STATE_DIR/notifications.jsonl"
MAX_ENTRIES=200

notify() {
  local urgency="$1"
  local msg="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "MinimalDots Notifications" -u "$urgency" "Notifications" "$msg" 2>/dev/null || true
  fi
}

record_notification() {
  local app="${1:-}"
  local summary="${2:-}"
  local body="${3:-}"
  local urgency="${4:-1}"

  mkdir -p "$STATE_DIR"
  python3 - "$HISTORY_FILE" "$MAX_ENTRIES" "$app" "$summary" "$body" "$urgency" <<'PY'
import json
import os
import sys
import tempfile
from datetime import datetime

path, max_entries_str, app, summary, body, urgency_str = sys.argv[1:7]
max_entries = int(max_entries_str)
try:
    urgency = int(urgency_str)
except ValueError:
    urgency = 1

now = datetime.now()
entry = {
    "ts": int(now.timestamp()),
    "time": now.strftime("%Y-%m-%d %H:%M:%S"),
    "app": app.strip(),
    "summary": summary.strip(),
    "body": " ".join(body.split()),
    "urgency": urgency,
}

lines = []
if os.path.exists(path):
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        lines = [line for line in f if line.strip()]

lines.append(json.dumps(entry, ensure_ascii=False) + "\n")
if len(lines) > max_entries:
    lines = lines[-max_entries:]

directory = os.path.dirname(path) or "."
fd, tmp_path = tempfile.mkstemp(prefix=".notif-", dir=directory)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.writelines(lines)
    os.replace(tmp_path, path)
except Exception:
    try:
        os.unlink(tmp_path)
    except OSError:
        pass
    raise
PY
}

clear_history() {
  mkdir -p "$STATE_DIR"
  : > "$HISTORY_FILE"
}

delete_entry_by_rev_index() {
  local rev_idx="$1"
  [[ -f "$HISTORY_FILE" ]] || return 0
  python3 - "$HISTORY_FILE" "$rev_idx" <<'PY'
import os
import sys
import tempfile

path = sys.argv[1]
rev_idx = int(sys.argv[2])

with open(path, "r", encoding="utf-8", errors="replace") as f:
    lines = [line for line in f if line.strip()]

target = len(lines) - 1 - rev_idx
if 0 <= target < len(lines):
    del lines[target]

directory = os.path.dirname(path) or "."
fd, tmp_path = tempfile.mkstemp(prefix=".notif-", dir=directory)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.writelines(lines)
    os.replace(tmp_path, path)
except Exception:
    try:
        os.unlink(tmp_path)
    except OSError:
        pass
    raise
PY
}

show_entry_menu() {
  local rev_idx="$1"
  local details
  details="$(python3 - "$HISTORY_FILE" "$rev_idx" <<'PY'
import json
import sys

path = sys.argv[1]
rev_idx = int(sys.argv[2])

with open(path, "r", encoding="utf-8", errors="replace") as f:
    lines = [line for line in f if line.strip()]

target = len(lines) - 1 - rev_idx
if not (0 <= target < len(lines)):
    sys.exit(1)

data = json.loads(lines[target])
app = data.get("app") or ""
summary = data.get("summary") or app or "Notification"
body = data.get("body") or ""
time_str = data.get("time") or ""

print(time_str)
print(app)
print(summary)
print(body)
PY
)" || return 0

  local time_str app summary body
  {
    IFS= read -r time_str
    IFS= read -r app
    IFS= read -r summary
    IFS= read -r body
  } <<< "$details"

  local header="$summary"
  [[ -n "$app" && "$app" != "$summary" ]] && header="$app — $summary"
  [[ -n "$time_str" ]] && header="[$time_str] $header"

  local copy_text="$summary"
  if [[ -n "$body" ]]; then
    copy_text="$(printf '%s\n%s' "$summary" "$body")"
  fi

  local options=(
    "󰅍  Copy to Clipboard"
    "󰆴  Delete Notification"
    "󰌍  Back to History"
  )
  local prompt="Notification ❯ "
  local action_idx
  action_idx="$(printf '%s\n' "${options[@]}" | fuzzel --dmenu --index --prompt "$prompt" --mesg "$header${body:+ — $body}" --lines "${#options[@]}" --width 58 || true)"
  [[ -z "$action_idx" ]] && return 0

  case "$action_idx" in
    0)
      if command -v wl-copy >/dev/null 2>&1; then
        printf '%s' "$copy_text" | wl-copy
        notify low "Copied notification to clipboard."
      else
        notify critical "'wl-copy' is not installed."
      fi
      ;;
    1)
      delete_entry_by_rev_index "$rev_idx"
      notify low "Notification deleted."
      show_menu
      ;;
    2)
      show_menu
      ;;
  esac
}

show_menu() {
  for cmd in fuzzel python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      notify critical "'$cmd' is not installed."
      exit 1
    fi
  done

  if [[ ! -s "$HISTORY_FILE" ]]; then
    notify low "Notification history is empty."
    exit 0
  fi

  local menu_lines
  menu_lines="$(python3 - "$HISTORY_FILE" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="replace") as f:
    raw = [line for line in f if line.strip()]

if not raw:
    sys.exit(0)

print("󰆴  Clear Notification History")
for line in reversed(raw):
    try:
        item = json.loads(line)
    except json.JSONDecodeError:
        continue
    urgency = item.get("urgency", 1)
    if urgency == 2:
        icon = "󰀪"
    elif urgency == 0:
        icon = "󰂛"
    else:
        icon = "󰂚"
    time_full = item.get("time") or ""
    time_short = time_full[11:16] if len(time_full) >= 16 else time_full
    app = item.get("app") or ""
    summary = item.get("summary") or app or "Notification"
    body = " ".join((item.get("body") or "").split())

    title = f"{app} — {summary}" if app and app != summary else summary
    text = f"{title}: {body}" if body else title
    prefix = f"[{time_short}] " if time_short else ""
    out = f"{icon}  {prefix}{text}"
    if len(out) > 120:
        out = out[:117] + "..."
    print(out)
PY
)"

  if [[ -z "$menu_lines" ]]; then
    notify low "Notification history is empty."
    exit 0
  fi

  local total_lines
  total_lines="$(printf '%s\n' "$menu_lines" | wc -l)"
  local visible_lines="$total_lines"
  (( visible_lines > 14 )) && visible_lines=14

  local index
  index="$(printf '%s\n' "$menu_lines" | fuzzel --dmenu --index --prompt "Notifications ❯ " --lines "$visible_lines" --width 64 || true)"
  [[ -z "$index" ]] && exit 0

  if [[ "$index" == "0" ]]; then
    clear_history
    notify low "Notification history cleared."
    exit 0
  fi

  local rev_idx=$((index - 1))
  show_entry_menu "$rev_idx"
}

case "${1:-}" in
  --record)
    shift
    record_notification "${1:-}" "${2:-}" "${3:-}" "${4:-1}"
    ;;
  --clear)
    clear_history
    ;;
  *)
    show_menu
    ;;
esac
