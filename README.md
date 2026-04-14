# SpeedCommander

SpeedCommander is an iOS SwiftUI Commander life-tracker focused on fast table control, clear turn ownership, resilient persistence, and offline-friendly gameplay helpers.

## What Is Here

- `SpeedCommander/App`: app entry points and bootstrapping
- `SpeedCommander/Models`: persisted domain state
- `SpeedCommander/Stores`: app store and focused collaborator extensions
- `SpeedCommander/Services`: persistence, diagnostics, networking, and platform integrations
- `SpeedCommander/ViewModels`: narrower async presentation state
- `SpeedCommander/Views`: battlefield, command center, and shared UI
- `SpeedCommanderTests`: unit and integration-style tests
- `SpeedCommanderUITests`: UI journeys
- `docs`: architecture, state, workflows, and release notes/checklists
- `CHANGELOG.md`: release-facing summary of notable changes
- `scripts`: formatting, quality, coverage, and maintainability helpers

## Quick Start

1. Open `SpeedCommander.xcodeproj` in Xcode.
2. Select the `SpeedCommander` scheme.
3. Build the app or run:

```sh
make build
```

## Common Commands

```sh
make format
make lint
make maintainability
make build
make unit-test
make ui-test
```

See [developer-workflows.md](/Users/solomon/code/speedCommander/docs/developer-workflows.md) for the exact commands behind each target.

## Definition Of Done

- Every behavior change must add or update automated tests, or include a short explicit note explaining why automated coverage is not feasible.
- Existing tests affected by the change must be run before review, not assumed green.
- If a behavior change intentionally invalidates an older test expectation, update that test in the same change.
- Changes touching gameplay, persisted state, timers, migrations, or critical UI flows should default to adding regression coverage.

## Local Overrides

The app and tests support environment overrides for stub networking, persistence directories, and test isolation. See [environment-overrides.md](/Users/solomon/code/speedCommander/docs/environment-overrides.md).

## Architecture Notes

- SwiftUI views render state and forward intent.
- `GameStore` coordinates app flows.
- Side effects live behind seams such as `CardSearching`, `SoundPlaying`, `HapticsProviding`, `DateProviding`, and `Randomizing`.
- Persisted state lives in `AppState`.

See [architecture-rules.md](/Users/solomon/code/speedCommander/docs/architecture-rules.md), [architecture-decisions.md](/Users/solomon/code/speedCommander/docs/architecture-decisions.md), and [app-state.md](/Users/solomon/code/speedCommander/docs/app-state.md).

Naming and file-organization rules live in [swift-organization-guide.md](/Users/solomon/code/speedCommander/docs/swift-organization-guide.md). Performance guardrails live in [performance-budgets.md](/Users/solomon/code/speedCommander/docs/performance-budgets.md).
Feature-level behavior and data-flow notes live in [feature-flows.md](/Users/solomon/code/speedCommander/docs/feature-flows.md).
Reviewer orientation and expected test scope live in [reviewer-guide.md](/Users/solomon/code/speedCommander/docs/reviewer-guide.md).

## Troubleshooting

- Build or launch confusion: start with [debugging-guide.md](/Users/solomon/code/speedCommander/docs/debugging-guide.md).
- Persistence or migration bugs: review [persistence-format.md](/Users/solomon/code/speedCommander/docs/persistence-format.md).
- Test/coverage workflow: review [testing-coverage.md](/Users/solomon/code/speedCommander/docs/testing-coverage.md).

## Release Discipline

Use [release-checklist.md](/Users/solomon/code/speedCommander/docs/release-checklist.md) before shipping meaningful changes and update [CHANGELOG.md](/Users/solomon/code/speedCommander/CHANGELOG.md) for notable behavior changes.
