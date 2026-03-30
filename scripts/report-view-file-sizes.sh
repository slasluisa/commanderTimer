#!/bin/zsh
set -euo pipefail

root_dir="${1:-/Users/solomon/code/commanderTimer/CommanderTimer}"
soft_limit="${SOFT_VIEW_FILE_LIMIT:-300}"
hard_limit="${HARD_VIEW_FILE_LIMIT:-400}"
view_pattern='struct .*: View|enum .*: View|final class .*: View'
use_rg=0
rg_bin=""
grep_bin="/usr/bin/grep"

if command -v rg >/dev/null 2>&1; then
  use_rg=1
  rg_bin="$(command -v rg)"
fi

tmp_file="$(mktemp)"
trap '/bin/rm -f "$tmp_file"' EXIT

find "$root_dir" -name '*.swift' -print0 |
  xargs -0 wc -l |
  awk 'NR > 1 && $2 != "total" { print $1 "\t" $2 }' |
  sort -nr > "$tmp_file"

echo "View-size review for $root_dir"
echo "Soft limit: $soft_limit lines"
echo "Hard limit: $hard_limit lines"
echo

while IFS=$'\t' read -r line_count path; do
  if (( use_rg )); then
    "$rg_bin" -q "$view_pattern" "$path" || continue
  else
    "$grep_bin" -Eq "$view_pattern" "$path" || continue
  fi

  line_status="ok"
  if (( line_count > hard_limit )); then
    line_status="hard-limit"
  elif (( line_count > soft_limit )); then
    line_status="soft-limit"
  fi
  printf "%-10s %4s %s\n" "$line_status" "$line_count" "$path"
done < "$tmp_file"
