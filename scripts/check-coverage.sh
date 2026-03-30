#!/bin/zsh

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /path/to/result.xcresult" >&2
  exit 64
fi

RESULT_BUNDLE="$1"
MIN_APP_LINE_COVERAGE="${MIN_APP_LINE_COVERAGE:-25}"
MIN_CORE_LOGIC_LINE_COVERAGE="${MIN_CORE_LOGIC_LINE_COVERAGE:-60}"

if [[ ! -d "$RESULT_BUNDLE" ]]; then
  echo "Coverage result bundle not found: $RESULT_BUNDLE" >&2
  exit 66
fi

COVERAGE_JSON="$(xcrun xccov view --report --json "$RESULT_BUNDLE")"

APP_LINE_COVERAGE="$(
  printf '%s' "$COVERAGE_JSON" | jq -r '
    .targets[]
    | select(.name == "CommanderTimer.app")
    | (.lineCoverage * 100)
  '
)"

CORE_LOGIC_SUMMARY="$(
  printf '%s' "$COVERAGE_JSON" | jq '
    .targets[]
    | select(.name == "CommanderTimer.app")
    | .files
    | map(select(
        (.path | endswith("/CommanderTimer/Services/AppPersistence.swift")) or
        (.path | endswith("/CommanderTimer/Stores/GameStore.swift")) or
        (.path | endswith("/CommanderTimer/Stores/GameStore+Gameplay.swift")) or
        (.path | endswith("/CommanderTimer/Stores/GameStore+Modes.swift")) or
        (.path | endswith("/CommanderTimer/Stores/GameStore+Persistence.swift")) or
        (.path | endswith("/CommanderTimer/Stores/GameStore+Formatting.swift")) or
        (.path | endswith("/CommanderTimer/Models/Models.swift")) or
        (.path | endswith("/CommanderTimer/ViewModels/CardSearchViewModel.swift")) or
        (.path | endswith("/CommanderTimer/ViewModels/ModesViewModel.swift"))
      ))
    | {
        covered: (map(.coveredLines) | add),
        executable: (map(.executableLines) | add)
      }
    | .lineCoverage = ((.covered / .executable) * 100)
  '
)"

CORE_LOGIC_LINE_COVERAGE="$(printf '%s' "$CORE_LOGIC_SUMMARY" | jq -r '.lineCoverage')"
CORE_LOGIC_COVERED_LINES="$(printf '%s' "$CORE_LOGIC_SUMMARY" | jq -r '.covered')"
CORE_LOGIC_EXECUTABLE_LINES="$(printf '%s' "$CORE_LOGIC_SUMMARY" | jq -r '.executable')"

printf 'Whole app line coverage: %.2f%% (minimum %.2f%%)\n' \
  "$APP_LINE_COVERAGE" "$MIN_APP_LINE_COVERAGE"
printf 'Core logic line coverage: %.2f%% (%s/%s, minimum %.2f%%)\n' \
  "$CORE_LOGIC_LINE_COVERAGE" \
  "$CORE_LOGIC_COVERED_LINES" \
  "$CORE_LOGIC_EXECUTABLE_LINES" \
  "$MIN_CORE_LOGIC_LINE_COVERAGE"

compare_float() {
  awk -v actual="$1" -v minimum="$2" 'BEGIN { exit (actual + 0.000001 < minimum) ? 1 : 0 }'
}

if ! compare_float "$APP_LINE_COVERAGE" "$MIN_APP_LINE_COVERAGE"; then
  echo "Whole app line coverage is below the minimum." >&2
  exit 1
fi

if ! compare_float "$CORE_LOGIC_LINE_COVERAGE" "$MIN_CORE_LOGIC_LINE_COVERAGE"; then
  echo "Core logic line coverage is below the minimum." >&2
  exit 1
fi

echo "Coverage thresholds satisfied."
