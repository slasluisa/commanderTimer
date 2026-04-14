#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/speedCommander}"
config_path="$repo_root/.swift-format"
report_file="$(mktemp)"
trap '/bin/rm -f "$report_file"' EXIT

swift format lint \
  --configuration "$config_path" \
  --recursive \
  --parallel \
  "$repo_root/SpeedCommander" \
  "$repo_root/SpeedCommanderTests" \
  "$repo_root/SpeedCommanderUITests" | tee "$report_file"

if [[ -s "$report_file" ]]; then
  echo
  echo "Swift formatting violations found." >&2
  exit 1
fi
