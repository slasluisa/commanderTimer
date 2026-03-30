#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/commanderTimer}"
config_path="$repo_root/.swift-format"
report_file="$(mktemp)"
trap '/bin/rm -f "$report_file"' EXIT

swift format lint \
  --configuration "$config_path" \
  --recursive \
  --parallel \
  "$repo_root/CommanderTimer" \
  "$repo_root/CommanderTimerTests" \
  "$repo_root/CommanderTimerUITests" | tee "$report_file"

if [[ -s "$report_file" ]]; then
  echo
  echo "Swift formatting violations found." >&2
  exit 1
fi
