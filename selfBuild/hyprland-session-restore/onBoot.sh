#!/usr/bin/env bash
set -euo pipefail

saved="$STATE_DIRECTORY/clients.json"
snapshot="$STATE_DIRECTORY/last-session.json"
dir="$(dirname "$0")"

if [[ ! -s $saved ]] || [[ $(jq 'map(select(.workspace.type == "normal")) | length' "$saved") -eq 0 ]]; then
  bash "$dir/skip.sh"
  exit 0
fi

cp "$saved" "$snapshot"

(
  for _ in $(seq 30); do
    qs ipc call sessionRestore setRestoring true 2>/dev/null && exit 0
    sleep 1
  done
) &
notify=$!

finish() {
  kill "$notify" 2>/dev/null || true
  wait "$notify" 2>/dev/null || true
  qs ipc call sessionRestore setRestoring false 2>/dev/null || true
}
trap finish EXIT

bash "$dir/restore.sh"
