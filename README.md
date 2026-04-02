# CommanderTimer

CommanderTimer is an iOS SwiftUI Commander life-tracker focused on fast table control, clear turn ownership, resilient persistence, and offline-friendly gameplay helpers.

## What Is Here

- `CommanderTimer/App`: app entry points and bootstrapping
- `CommanderTimer/Models`: persisted domain state
- `CommanderTimer/Stores`: app store and focused collaborator extensions
- `CommanderTimer/Services`: persistence, diagnostics, networking, and platform integrations
- `CommanderTimer/ViewModels`: narrower async presentation state
- `CommanderTimer/Views`: battlefield, command center, and shared UI
- `CommanderTimerTests`: unit and integration-style tests
- `CommanderTimerUITests`: UI journeys
- `docs`: architecture, state, workflows, and release notes/checklists
- `CHANGELOG.md`: release-facing summary of notable changes
- `scripts`: formatting, quality, coverage, and maintainability helpers

## Quick Start

1. Open `CommanderTimer.xcodeproj` in Xcode.
2. Select the `CommanderTimer` scheme.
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

See [developer-workflows.md](/Users/solomon/code/commanderTimer/docs/developer-workflows.md) for the exact commands behind each target.

## Definition Of Done

- Every behavior change must add or update automated tests, or include a short explicit note explaining why automated coverage is not feasible.
- Existing tests affected by the change must be run before review, not assumed green.
- If a behavior change intentionally invalidates an older test expectation, update that test in the same change.
- Changes touching gameplay, persisted state, timers, migrations, or critical UI flows should default to adding regression coverage.

## Local Overrides

The app and tests support environment overrides for stub networking, persistence directories, and test isolation. See [environment-overrides.md](/Users/solomon/code/commanderTimer/docs/environment-overrides.md).

## Architecture Notes

- SwiftUI views render state and forward intent.
- `GameStore` coordinates app flows.
- Side effects live behind seams such as `CardSearching`, `SoundPlaying`, `HapticsProviding`, `DateProviding`, and `Randomizing`.
- Persisted state lives in `AppState`.

See [architecture-rules.md](/Users/solomon/code/commanderTimer/docs/architecture-rules.md), [architecture-decisions.md](/Users/solomon/code/commanderTimer/docs/architecture-decisions.md), and [app-state.md](/Users/solomon/code/commanderTimer/docs/app-state.md).

Naming and file-organization rules live in [swift-organization-guide.md](/Users/solomon/code/commanderTimer/docs/swift-organization-guide.md). Performance guardrails live in [performance-budgets.md](/Users/solomon/code/commanderTimer/docs/performance-budgets.md).
Feature-level behavior and data-flow notes live in [feature-flows.md](/Users/solomon/code/commanderTimer/docs/feature-flows.md).
Reviewer orientation and expected test scope live in [reviewer-guide.md](/Users/solomon/code/commanderTimer/docs/reviewer-guide.md).

## Troubleshooting

- Build or launch confusion: start with [debugging-guide.md](/Users/solomon/code/commanderTimer/docs/debugging-guide.md).
- Persistence or migration bugs: review [persistence-format.md](/Users/solomon/code/commanderTimer/docs/persistence-format.md).
- Test/coverage workflow: review [testing-coverage.md](/Users/solomon/code/commanderTimer/docs/testing-coverage.md).

## Release Discipline

Use [release-checklist.md](/Users/solomon/code/commanderTimer/docs/release-checklist.md) before shipping meaningful changes and update [CHANGELOG.md](/Users/solomon/code/commanderTimer/CHANGELOG.md) for notable behavior changes.
