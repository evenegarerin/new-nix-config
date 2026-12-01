#!/usr/bin/env bash
set -euo pipefail

source="$STATE_DIRECTORY/last-session.json"
[[ -s $source ]] || exit 0

wsdefs=$(cat <<'EOF'
def ws:
  if .id > 0 then (.id | tostring)
  elif (.name | startswith("special:")) then .name
  else "name:" + .name
  end;

def ws_lua:
  if .id > 0 then (.id | tostring) else (ws | @json) end;
EOF
)

filter=$(cat <<'EOF'
def sq: "'" + gsub("'"; "'\\''") + "'";

def exe:
  split("/") | last
  | if test("^\\..*-wrapped$") then .[1:-8] else . end;

def target_monitor($saved):
  ($monitors | map(select(.id == $saved)) | first) // ($monitors | last)
  | .name;

($monitors | sort_by(.id)) as $monitors
| map(select(.workspace.type == "normal"))
| group_by(.pid)
| map(.[0])
| map(select(.argv | length > 0))
| sort_by(.workspace.id, .floating, .at[0], .at[1])
| .[]
| (([.argv[0] | exe] + .argv[1:]) | map(sq) | join(" ")) as $cmd
| ({workspace: ((.workspace | ws) + " silent")}
   + if .floating then
       {float: true, size: "\(.size[0]) \(.size[1])", move: "\(.at[0]) \(.at[1])"}
     else {} end) as $rules
| [
    (.workspace | ws),
    (.workspace | ws_lua),
    target_monitor(.monitor),
    (.pid | tostring),
    "hl.exec_cmd(\($cmd | @json), {\($rules | to_entries | map("\(.key) = \(.value | @json)") | join(", "))})"
  ]
| join("\u001f")
EOF
)

lua_str() {
  jq -rn --arg s "$1" '$s | @json'
}

ws_addresses() {
  hyprctl clients -j | jq -r --arg ws "$1" "$wsdefs"' .[] | select((.workspace | ws) == $ws) | .address' | sort
}

ws_monitor() {
  hyprctl workspaces -j | jq -r --arg ws "$1" "$wsdefs"' .[] | select(ws == $ws) | .monitor'
}

place_workspace() {
  local ws=$1 entries=$2 pid lua before new
  while IFS=$'\x1f' read -r pid lua; do
    before=$(ws_addresses "$ws")
    if ! hyprctl eval "$lua" >/dev/null; then
      echo "failed: $lua" >&2
      continue
    fi
    new=""
    for _ in $(seq 40); do
      new=$(comm -13 <(echo "$before") <(ws_addresses "$ws") | head -n1)
      [[ -n $new ]] && break
      sleep 0.5
    done
    if [[ -n $new ]]; then
      echo "$pid $new"
    else
      echo "no window appeared on workspace $ws for: $lua" >&2
    fi
  done <<< "$entries"
}

monitors=$(hyprctl monitors -j | jq -c 'map({id, name})')
active_ws=$(hyprctl activeworkspace -j | jq -r '.id')
results=$(mktemp)

old_split=$(hyprctl -j getoption dwindle:force_split | jq .int)

cleanup() {
  hyprctl eval 'for _, r in ipairs(_G.session_restore_rules or {}) do r:set_enabled(false) end _G.session_restore_rules = nil' >/dev/null || true
  hyprctl eval "hl.config({ dwindle = { force_split = $old_split } })" >/dev/null || true
  rm -f "$results"
}
trap cleanup EXIT

hyprctl eval 'hl.config({ dwindle = { force_split = 2 } })' >/dev/null

declare -A ws_lua ws_target ws_entries
ws_order=()

while IFS=$'\x1f' read -r ws lua_ws monitor pid lua; do
  if [[ -z ${ws_target[$ws]+x} ]]; then
    ws_order+=("$ws")
    ws_lua[$ws]=$lua_ws
    ws_target[$ws]=$monitor
    ws_entries[$ws]=""
  fi
  ws_entries[$ws]+="$pid"$'\x1f'"$lua"$'\n'
done < <(jq -r --argjson monitors "$monitors" "$wsdefs $filter" "$source")

[[ ${#ws_order[@]} -gt 0 ]] || exit 0

rules="_G.session_restore_rules = {"
for ws in "${ws_order[@]}"; do
  rules+=" hl.workspace_rule({ workspace = $(lua_str "$ws"), monitor = $(lua_str "${ws_target[$ws]}") }),"
done
rules+=" }"
hyprctl eval "$rules" >/dev/null

moved=false
for ws in "${ws_order[@]}"; do
  current=$(ws_monitor "$ws")
  if [[ -n $current && $current != "${ws_target[$ws]}" ]]; then
    hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = ${ws_lua[$ws]} }))" >/dev/null
    hyprctl eval "hl.dispatch(hl.dsp.workspace.move({ monitor = $(lua_str "${ws_target[$ws]}") }))" >/dev/null
    moved=true
  fi
done
if $moved; then
  hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $active_ws }))" >/dev/null
fi

for ws in "${ws_order[@]}"; do
  place_workspace "$ws" "${ws_entries[$ws]%$'\n'}" >> "$results" &
done
wait

declare -A restored
while read -r pid address; do
  restored[$pid]=$address
done < "$results"

focus_address=""
for pid in $(jq -r 'sort_by(.focusHistoryID) | .[].pid' "$source"); do
  if [[ -n ${restored[$pid]:-} ]]; then
    focus_address=${restored[$pid]}
    break
  fi
done

if [[ -n $focus_address ]]; then
  hyprctl eval "for _, w in ipairs(hl.get_windows()) do if w.address == \"$focus_address\" then hl.dispatch(hl.dsp.focus({ window = w })) end end" >/dev/null
else
  hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $active_ws }))" >/dev/null
fi
