# Testing Coverage

## Baseline

Measured on March 30, 2026 from a simulator-backed unit test run with code coverage enabled:

- Whole app line coverage: `26.56%` (`3133/11798`)
- Core logic line coverage: `62.67%` (`1145/1827`)

Core logic for the current coverage gate means:

- `CommanderTimer/Services/AppPersistence.swift`
- `CommanderTimer/Stores/GameStore.swift`
- `CommanderTimer/Stores/GameStore+Gameplay.swift`
- `CommanderTimer/Stores/GameStore+Modes.swift`
- `CommanderTimer/Stores/GameStore+Persistence.swift`
- `CommanderTimer/Stores/GameStore+Formatting.swift`
- `CommanderTimer/Models/Models.swift`
- `CommanderTimer/ViewModels/CardSearchViewModel.swift`
- `CommanderTimer/ViewModels/ModesViewModel.swift`

## Floor

The repo now enforces these minimum line coverage thresholds through `scripts/check-coverage.sh`:

- Whole app line coverage: `>= 25%`
- Core logic line coverage: `>= 60%`

These floors are intentionally slightly below the current measured baseline so they block meaningful regressions without making routine refactors brittle.

## Commands

Coverage was measured with:

```sh
xcodebuild build-for-testing \
  -scheme CommanderTimer \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/ctcov \
  -enableCodeCoverage YES \
  CODE_SIGNING_ALLOWED=NO

xcodebuild test-without-building \
  -scheme CommanderTimer \
  -destination 'platform=iOS Simulator,id=<simulator-id>' \
  -derivedDataPath /tmp/ctcov \
  -resultBundlePath /tmp/CommanderTimerCoverage-unit.xcresult \
  -enableCodeCoverage YES \
  -only-testing:CommanderTimerTests \
  CODE_SIGNING_ALLOWED=NO

xcrun xccov view --report --json /tmp/CommanderTimerCoverage-unit.xcresult
```

## Branch Coverage Note

This workflow currently uses `xccov`, which gives a reliable line coverage baseline from `.xcresult` bundles. Branch coverage is not yet extracted in a CI-friendly way from this repo's current Xcode workflow, so the enforced floor is line coverage only for now.
