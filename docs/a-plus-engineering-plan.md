# A+ Engineering Plan

Concrete items to close every gap identified in the engineering scorecard.

---

## Architecture (9 → 10)

- [x] Document the ViewModel boundary rule: define when a concern gets a ViewModel vs. a GameStore method (e.g., "ViewModels exist only when a view needs independent async lifecycle — debouncing, cancellation, retry — that the store should not own")
- [x] Add this rule to `architecture-rules.md` and `reviewer-guide.md`

---

## Testing (8 → 10)

- [ ] Split `GameStoreTests.swift` into per-collaborator files: `GameStoreGameplayTests.swift`, `GameStoreModesTests.swift`, `GameStorePersistenceTests.swift`, `GameStoreFormattingTests.swift`
- [ ] Split `ViewModelInjectionTests.swift` into `CardSearchViewModelTests.swift` and `ModesViewModelTests.swift`
- [ ] Add dedicated test files for each service: `DiagnosticsCenterTests.swift`, `ScryfallServiceTests.swift`, `FeedbackServicesTests.swift`, `SystemDependenciesTests.swift`
- [ ] Add SwiftUI preview snapshot tests using `swift-snapshot-testing` or Xcode's built-in preview test support
- [ ] Raise coverage gates: whole-app ≥ 80%, core-logic ≥ 95%
- [ ] Reach test-to-source line ratio of at least 1:1

---

## CI/CD (8.5 → 10)

- [ ] Cache DerivedData between CI runs (use `actions/cache` keyed on Swift version + `*.xcodeproj` hash)
- [ ] Cache booted simulator state or pre-select a specific runtime to avoid boot overhead
- [ ] Add a `make test` target that runs both unit and UI tests sequentially
- [ ] Add a `make coverage` target that runs `check-coverage.sh` locally against both result bundles
- [ ] Add a release job or workflow (tag-triggered) that builds an archive and uploads to TestFlight or creates a GitHub release
- [ ] Document branch protection rules in `developer-workflows.md` (require CI pass, require review)

---

## Code Organization (9 → 10)

- [ ] Rename `SharedComponents.swift` to a feature-specific name or split into focused files (e.g., `LifeCounterComponents.swift`, `LayoutHelpers.swift`)
- [ ] Rename `SharedBadges.swift` to reflect what the badges represent (e.g., `PlayerBadges.swift`, `StatusBadges.swift`)
- [ ] Add a lint rule in `check-static-rules.sh` that flags any new file named `Shared*` or `Common*` or `Helpers*`

---

## Error Handling & Resilience (9 → 10)

- [ ] Add retry logic for file write failures in `AppPersistence` (single retry with short delay before surfacing recovery message)
- [ ] Add a test case that simulates a write failure and verifies retry behavior
- [ ] Log write-failure retries to DiagnosticsCenter

---

## Type Safety (8.5 → 10)

- [ ] Introduce a `PlayerID` newtype wrapper around `UUID` to prevent mixing player IDs with other UUIDs
- [ ] Introduce a `GameID` newtype wrapper around `UUID`
- [ ] Update `AppState`, `PlayerState`, `CompletedGame`, and store methods to use the typed IDs
- [ ] Ensure `Codable` conformance is preserved (encode/decode as the underlying `UUID`)

---

## Code Style & Linting (9 → 10)

- [ ] Add SwiftLint with rules for: `cyclomatic_complexity`, `function_body_length`, `type_body_length`, `nesting`, `identifier_name`
- [ ] Set thresholds: cyclomatic complexity ≤ 10, function body ≤ 50 lines, type body ≤ 300 lines
- [ ] Add SwiftLint to the `make lint` target
- [ ] Add SwiftLint to CI (runs in the `quality` job)

---

## Security (8.5 → 10)

- [ ] Add certificate pinning for Scryfall API calls (pin the leaf or intermediate certificate)
- [ ] Document App Transport Security posture in `architecture-decisions.md` (confirm reliance on iOS ATS defaults, note that all endpoints are HTTPS)
- [ ] Add a test that verifies ScryfallService only makes HTTPS requests

---

## Developer Experience (9 → 10)

- [ ] Add `make test` target: runs `make unit-test && make ui-test`
- [ ] Add `make coverage` target: runs both test targets then `scripts/check-coverage.sh` against the local result bundles
- [ ] Add `make all` target: `lint → build → test → coverage` in one command

---

## Performance Engineering (8 → 10)

- [ ] Add a `CommanderTimerPerformanceTests` target with XCTest `measure` blocks for:
  - App launch to first frame (< 2s)
  - Card search response rendering (< 0.5s)
  - Persistence save round-trip (< 0.25s)
  - State restoration from disk (< 0.25s)
- [ ] Set baseline values in Xcode for each performance test so regressions fail CI
- [ ] Add the performance test target to CI (new job or extend `unit-tests`)
- [ ] Integrate MetricKit collection in `DiagnosticsCenter` to capture real-device launch time, hang rate, and disk writes
- [ ] Document MetricKit integration in `diagnostics.md`

---

## Maintainability (9 → 10)

- [ ] Split test files to mirror source structure (same items as Testing section above)
- [ ] Add a CI check that flags any test file over 400 lines (same threshold as source)

---

## Checklist Summary

| Metric | Items |
|--------|-------|
| Architecture | 2 |
| Testing | 6 |
| CI/CD | 6 |
| Code Organization | 3 |
| Error Handling | 3 |
| Type Safety | 4 |
| Code Style | 4 |
| Security | 3 |
| Developer Experience | 3 |
| Performance | 5 |
| Maintainability | 2 |
| **Total** | **41** |
