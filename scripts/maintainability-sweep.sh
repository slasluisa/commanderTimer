#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/speedCommander}"

echo "View file size report"
zsh "$repo_root/scripts/report-view-file-sizes.sh" "$repo_root/SpeedCommander"

echo
echo "TODO / FIXME markers"
rg -n "TODO|FIXME|HACK" \
  "$repo_root/SpeedCommander" \
  "$repo_root/SpeedCommanderTests" \
  "$repo_root/SpeedCommanderUITests" || true

echo
echo "View-local helper candidates"
rg -n "@ViewBuilder\\s+private func|private func .*Row\\(" \
  "$repo_root/SpeedCommander/Views" || true
