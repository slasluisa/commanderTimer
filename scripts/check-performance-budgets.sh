#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/commanderTimer}"
project="$repo_root/CommanderTimer.xcodeproj"
scheme="CommanderTimer"
derived_data="/tmp/commanderTimer-build"
unit_result_bundle="/tmp/CommanderTimer-performance-unit.xcresult"
ui_result_bundle="/tmp/CommanderTimer-performance-ui.xcresult"
simulator_id="${SIMULATOR_ID:-}"

if [[ -z "$simulator_id" ]]; then
  simulator_id="$(zsh "$repo_root/scripts/find-simulator-id.sh" 'iPhone' 2>/dev/null)"
fi

if [[ -z "$simulator_id" ]]; then
  echo "No available iPhone simulator found." >&2
  exit 1
fi

/bin/rm -rf "$unit_result_bundle" "$ui_result_bundle"

xcodebuild test \
  -scheme "$scheme" \
  -project "$project" \
  -destination "platform=iOS Simulator,id=$simulator_id" \
  -derivedDataPath "$derived_data" \
  -resultBundlePath "$unit_result_bundle" \
  -enableCodeCoverage YES \
  -only-testing:CommanderTimerTests/PerformanceTests \
  -only-testing:CommanderTimerTests/CardSearchViewModelTests/testCardSearchDebouncedResultsAppearWithinBudget \
  CODE_SIGNING_ALLOWED=NO

xcodebuild test \
  -scheme "$scheme" \
  -project "$project" \
  -destination "platform=iOS Simulator,id=$simulator_id" \
  -derivedDataPath "$derived_data" \
  -resultBundlePath "$ui_result_bundle" \
  -enableCodeCoverage YES \
  -only-testing:CommanderTimerUITests/CommanderTimerUITests/testLaunchToInteractiveBattlefieldStaysWithinBudget \
  CODE_SIGNING_ALLOWED=NO

echo
echo "Performance budgets validated."
echo "Unit results: $unit_result_bundle"
echo "UI results: $ui_result_bundle"
