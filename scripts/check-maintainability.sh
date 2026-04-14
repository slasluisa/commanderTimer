#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/speedCommander}"
report_file="$(mktemp)"
trap '/bin/rm -f "$report_file"' EXIT

echo "Running maintainability sweep"
zsh "$repo_root/scripts/maintainability-sweep.sh" "$repo_root" | tee "$report_file"

if rg -q "hard-limit|soft-limit" "$report_file"; then
  echo
  echo "Maintainability thresholds exceeded." >&2
  exit 1
fi

echo
echo "Maintainability thresholds satisfied."
