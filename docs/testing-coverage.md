# Testing Coverage

## Strategy

Tests are organized in three tiers, each with a distinct purpose. Prefer the lowest tier that can cover a behavior — push tests down, not up.

### Tier 1: Unit Tests (`SpeedCommanderTests`)

Fast, deterministic tests that run without the simulator. These cover the majority of behavior.

- **Store logic**: `GameStore`, `PlayerStore`, `ClockController`, `TurnEngine`, `ModeStore` — tested via `GameStoreTestBase.makeStore()` with injected dependencies (`FixedDateProvider`, `PredictableRandomizer`, `SilentSoundPlayer`, `NoopHapticsProvider`).
- **Pure rules**: `EliminationRules`, `TurnRules`, `GameOutcomeRules` — tested as pure functions with no store setup.
- **ViewModel async flows**: `CardSearchViewModel`, `ModesViewModel` — tested with actor-based stubs (`StubCardService`) covering search, cancellation, debounce, error mapping, and loading states.
- **Persistence**: round-trip save/load, background flush budgets, state restoration.
- **Performance budgets**: persistence flush timing, turn advancement throughput.

### Tier 2: View Wiring Tests (`ViewWiringTests.swift`)

ViewInspector-based tests that verify SwiftUI views are correctly connected to store methods. These run in the unit test target without a simulator.

- Instantiate a view with a real `GameStore` injected via `@EnvironmentObject`.
- Use `ViewHosting.host()` + `find(viewWithAccessibilityIdentifier:)` to locate buttons.
- Call `.tap()` on the button and assert the expected store mutation occurred.
- Catches broken bindings, removed tap handlers, or renamed accessibility identifiers.

ViewInspector is a test-only SPM dependency — it does not ship in the production binary.

### Tier 3: UI Tests (`SpeedCommanderUITests`)

Simulator-based XCUITest tests reserved for behaviors that genuinely require the full app process. These are slow and inherently less stable, so they are kept to a minimum.

Reserved for:
- **Device capabilities**: orientation changes, dynamic type size categories.
- **Process lifecycle**: persistence across app kill and relaunch.
- **Launch performance**: real-world time-to-interactive measurement.
- **SwiftUI presentation lifecycle**: sheet dismiss/re-present regression cycles.
- **Structural smoke tests**: verifying a button exists or does not exist on a given tab.

### What Goes Where

| Behavior | Tier | Why |
|----------|------|-----|
| Game rules (elimination, turn order, damage) | Unit | Pure logic, no UI |
| Token assignment (monarch, initiative, day/night) | Unit + Wiring | Store logic + button-to-store connection |
| Clock pause/resume state machine | Unit + Wiring | Store logic + button-to-store connection |
| Card search results, errors, loading | Unit (ViewModel) | Async state transitions on ViewModel |
| Player rename, life set | Unit | Direct store mutations |
| Persistence round-trip | Unit | Store-level save/load |
| Persistence across app relaunch | UI | Requires process kill |
| Orientation / dynamic type survival | UI | Requires `XCUIDevice` |
| Launch time budget | UI | Real-world timing |

## Baseline

Measured on March 30, 2026 from merged simulator-backed unit and UI test runs with code coverage enabled:

- Whole app line coverage: `70.78%` (`8928/12613`)
- Core logic line coverage: `88.08%` (`1810/2055`)

Core logic for the current coverage gate means:

- `SpeedCommander/Services/AppPersistence.swift`
- `SpeedCommander/Stores/GameStore.swift`
- `SpeedCommander/Stores/GameStore+Gameplay.swift`
- `SpeedCommander/Stores/GameStore+Modes.swift`
- `SpeedCommander/Stores/GameStore+Persistence.swift`
- `SpeedCommander/Stores/GameStore+Formatting.swift`
- `SpeedCommander/Models/Models.swift`
- `SpeedCommander/ViewModels/CardSearchViewModel.swift`
- `SpeedCommander/ViewModels/ModesViewModel.swift`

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
- Prefer unit tests over UI tests. Only add a UI test when the behavior requires the simulator (device state, process lifecycle, launch timing).

## Commands

Coverage is measured by merging the unit and UI result bundles:

```sh
xcodebuild build-for-testing \
  -scheme SpeedCommander \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/ctcov \
  -enableCodeCoverage YES \
  CODE_SIGNING_ALLOWED=NO

xcodebuild test-without-building \
  -scheme SpeedCommander \
  -destination 'platform=iOS Simulator,id=<simulator-id>' \
  -derivedDataPath /tmp/ctcov \
  -resultBundlePath /tmp/SpeedCommanderCoverage-unit.xcresult \
  -enableCodeCoverage YES \
  -only-testing:SpeedCommanderTests \
  CODE_SIGNING_ALLOWED=NO

xcodebuild test-without-building \
  -scheme SpeedCommander \
  -destination 'platform=iOS Simulator,id=<simulator-id>' \
  -derivedDataPath /tmp/ctcov \
  -resultBundlePath /tmp/SpeedCommanderCoverage-ui.xcresult \
  -enableCodeCoverage YES \
  -only-testing:SpeedCommanderUITests \
  CODE_SIGNING_ALLOWED=NO

scripts/check-coverage.sh \
  /tmp/SpeedCommanderCoverage-unit.xcresult \
  /tmp/SpeedCommanderCoverage-ui.xcresult
```

## Branch Coverage Note

This workflow currently uses `xccov`, which gives a reliable line coverage baseline from `.xcresult` bundles. Branch coverage is not yet extracted in a CI-friendly way from this repo's current Xcode workflow, so the enforced floor is line coverage only for now.
