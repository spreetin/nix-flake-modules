# shellcheck shell=bash
set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
STATUS="${NETWATCH_STATUS:-${RUNTIME_DIR}/netwatch/status.json}"
STATUS_DIR="$(dirname "$STATUS")"

emit() {
  # One newline-terminated line per state; an empty line clears the widget when
  # the file is absent (service not running yet / mid-rename).
  cat "$STATUS" 2>/dev/null || echo
}

emit
while true; do
  if [ -d "$STATUS_DIR" ]; then
    inotifywait -q -e close_write,move,create,delete "$STATUS_DIR" >/dev/null 2>&1 || true
  else
    sleep 2
  fi
  emit
done
