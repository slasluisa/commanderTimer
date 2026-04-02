# Testing Coverage

## Baseline

Measured on March 30, 2026 from merged simulator-backed unit and UI test runs with code coverage enabled:

- Whole app line coverage: `70.78%` (`8928/12613`)
- Core logic line coverage: `88.08%` (`1810/2055`)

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

- Whole app line coverage: `>= 70%`
- Core logic line coverage: `>= 88%`

These floors are set at the current measured baseline (ratcheted up from 60%/85%) and enforced in CI after both suites complete.

## Policy

- Coverage floors are not a substitute for targeted tests.
- Any behavior change should add or update the tests that describe that behavior, even when overall coverage still passes.
- When an older test stops matching the intended behavior, update that test in the same change instead of leaving the suite stale.
- If automated coverage is genuinely not feasible, call that out explicitly in the PR with the gap and the manual validation performed.

## Commands

Coverage is measured by merging the unit and UI result bundles:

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

xcodebuild test-without-building \
  -scheme CommanderTimer \
  -destination 'platform=iOS Simulator,id=<simulator-id>' \
  -derivedDataPath /tmp/ctcov \
  -resultBundlePath /tmp/CommanderTimerCoverage-ui.xcresult \
  -enableCodeCoverage YES \
  -only-testing:CommanderTimerUITests \
  CODE_SIGNING_ALLOWED=NO

scripts/check-coverage.sh \
  /tmp/CommanderTimerCoverage-unit.xcresult \
  /tmp/CommanderTimerCoverage-ui.xcresult
```

## Branch Coverage Note

This workflow currently uses `xccov`, which gives a reliable line coverage baseline from `.xcresult` bundles. Branch coverage is not yet extracted in a CI-friendly way from this repo's current Xcode workflow, so the enforced floor is line coverage only for now.
