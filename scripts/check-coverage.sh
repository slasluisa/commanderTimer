#!/bin/zsh

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 /path/to/result.xcresult [/path/to/another-result.xcresult ...]" >&2
  exit 64
fi

RESULT_BUNDLES=("$@")
MIN_APP_LINE_COVERAGE="${MIN_APP_LINE_COVERAGE:-70}"
MIN_CORE_LOGIC_LINE_COVERAGE="${MIN_CORE_LOGIC_LINE_COVERAGE:-88}"

for result_bundle in "${RESULT_BUNDLES[@]}"; do
  if [[ ! -d "$result_bundle" ]]; then
    echo "Coverage result bundle not found: $result_bundle" >&2
    exit 66
  fi
done

TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/commanderTimerCoverage.XXXXXX")"
trap 'rm -rf "$TEMP_DIR"' EXIT

if [[ ${#RESULT_BUNDLES[@]} -eq 1 ]]; then
  COVERAGE_JSON="$(xcrun xccov view --report --json "${RESULT_BUNDLES[1]}")"
else
  merge_args=()
  export_index=1

  for result_bundle in "${RESULT_BUNDLES[@]}"; do
    export_dir="$TEMP_DIR/export-$export_index"
    xcrun xcresulttool export coverage --path "$result_bundle" --output-path "$export_dir" >/dev/null

    coverage_report="$(find "$export_dir" -name '*CoverageReport' -type f | head -n 1)"
    coverage_archive="$(find "$export_dir" -name '*CoverageArchive' -type d | head -n 1)"

    if [[ -z "$coverage_report" || -z "$coverage_archive" ]]; then
      echo "Could not export coverage report/archive from: $result_bundle" >&2
      exit 65
    fi

    merge_args+=("$coverage_report" "$coverage_archive")
    ((export_index += 1))
  done

  xcrun xccov merge \
    --outReport "$TEMP_DIR/merged.xccovreport" \
    --outArchive "$TEMP_DIR/merged.xccovarchive" \
    "${merge_args[@]}" >/dev/null

  COVERAGE_JSON="$(xcrun xccov view --json "$TEMP_DIR/merged.xccovreport")"
fi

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
