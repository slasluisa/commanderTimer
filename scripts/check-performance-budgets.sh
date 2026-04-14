#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/speedCommander}"
project="$repo_root/SpeedCommander.xcodeproj"
scheme="SpeedCommander"
derived_data="/tmp/speedCommander-build"
unit_result_bundle="/tmp/SpeedCommander-performance-unit.xcresult"
ui_result_bundle="/tmp/SpeedCommander-performance-ui.xcresult"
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
  -only-testing:SpeedCommanderTests/PerformanceTests \
  -only-testing:SpeedCommanderTests/CardSearchViewModelTests/testCardSearchDebouncedResultsAppearWithinBudget \
  CODE_SIGNING_ALLOWED=NO

xcodebuild test \
  -scheme "$scheme" \
  -project "$project" \
  -destination "platform=iOS Simulator,id=$simulator_id" \
  -derivedDataPath "$derived_data" \
  -resultBundlePath "$ui_result_bundle" \
  -enableCodeCoverage YES \
  -only-testing:SpeedCommanderUITests/SpeedCommanderUITests/testLaunchToInteractiveBattlefieldStaysWithinBudget \
  CODE_SIGNING_ALLOWED=NO

echo
echo "Performance budgets validated."
echo "Unit results: $unit_result_bundle"
echo "UI results: $ui_result_bundle"
