#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/commanderTimer}"

echo "View file size report"
zsh "$repo_root/scripts/report-view-file-sizes.sh" "$repo_root/CommanderTimer"

echo
echo "TODO / FIXME markers"
rg -n "TODO|FIXME|HACK" \
  "$repo_root/CommanderTimer" \
  "$repo_root/CommanderTimerTests" \
  "$repo_root/CommanderTimerUITests" || true

echo
echo "View-local helper candidates"
rg -n "@ViewBuilder\\s+private func|private func .*Row\\(" \
  "$repo_root/CommanderTimer/Views" || true
