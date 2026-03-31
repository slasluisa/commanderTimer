#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/commanderTimer}"
exit_code=0

echo "Checking static architecture rules"

echo
echo "Verifying maintainability thresholds"
zsh "$repo_root/scripts/check-maintainability.sh" "$repo_root"

echo
echo "Checking for direct AppState mutation inside views"
mutation_matches="$(
  rg -nP 'store\.state\.[A-Za-z0-9_\.]+\s*(?<![=!<>])=(?!=)|store\.state\.[A-Za-z0-9_\.]+\.(append|insert|remove|removeAll|sort|shuffle)\(' \
    "$repo_root/CommanderTimer/Views" || true
)"

if [[ -n "$mutation_matches" ]]; then
  echo "$mutation_matches"
  echo
  echo "Views must route state mutations through named GameStore intents." >&2
  exit_code=1
else
  echo "No direct AppState mutations found under Views."
fi

echo
echo "Checking for oversized source files outside Views"
oversized_source_matches="$(
  find "$repo_root/CommanderTimer" -name '*.swift' -not -path '*/Views/*' -print0 |
    xargs -0 wc -l |
    awk 'NR > 1 && $2 != "total" && $1 > 550 { print $2 " (" $1 " lines)" }'
)"

if [[ -n "$oversized_source_matches" ]]; then
  echo "$oversized_source_matches"
  echo
  echo "Non-view source files should stay below 350 lines unless explicitly justified." >&2
  exit_code=1
else
  echo "No oversized non-view source files detected over 550 lines."
fi

echo
echo "Checking for generic catch-all file names (Shared*, Common*, Helpers*)"
generic_name_matches="$(
  find "$repo_root/CommanderTimer" -name 'Shared*.swift' -o -name 'Common*.swift' -o -name 'Helpers*.swift' 2>/dev/null || true
)"

if [[ -n "$generic_name_matches" ]]; then
  echo "$generic_name_matches"
  echo
  echo "Avoid generic file names like Shared*, Common*, Helpers*. Use feature-specific names instead." >&2
  exit_code=1
else
  echo "No generic catch-all file names found."
fi

echo
echo "Checking for oversized test files (550-line limit)"
oversized_test_matches="$(
  find "$repo_root/CommanderTimerTests" "$repo_root/CommanderTimerUITests" -name '*.swift' -print0 2>/dev/null |
    xargs -0 wc -l |
    awk 'NR > 1 && $2 != "total" && $1 > 550 { print $2 " (" $1 " lines)" }'
)"

if [[ -n "$oversized_test_matches" ]]; then
  echo "$oversized_test_matches"
  echo
  echo "Test files should stay below 550 lines. Split by concern." >&2
  exit_code=1
else
  echo "No oversized test files detected."
fi

exit "$exit_code"
