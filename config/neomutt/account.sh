#!/usr/bin/env bash
set -euo pipefail

title="hs-flensburg.de"

user=$(secret-tool search --unlock Title "$title" 2>&1 | sed -n 's/^attribute\.UserName = //p' | head -n 1)
[ -n "$user" ] || { echo "no keepassxc entry with title $title" >&2; exit 1; }

pass=$(secret-tool lookup Title "$title")

quote() {
  local s=$1
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//\$/\\\$}
  s=${s//\`/\\\`}
  printf '"%s"' "$s"
}

printf 'set from = %s\n' "$(quote "$user")"
printf 'set imap_user = %s\n' "$(quote "$user")"
printf 'set imap_pass = %s\n' "$(quote "$pass")"
printf 'set smtp_user = %s\n' "$(quote "$user")"
printf 'set smtp_pass = %s\n' "$(quote "$pass")"
