# A+ Checklist

## Architecture

- [ ] Split `GameStore` into smaller domain-focused objects: `TurnEngine`, `ClockController`, `PlayerStore`, `ModeStore`, `PersistenceCoordinator`.
- [ ] Move game rules out of SwiftUI-facing store methods and into pure, testable domain services.
- [ ] Replace broad mutable `AppState` writes with narrower intents/actions so state changes are easier to trace.
- [ ] Introduce protocol-based seams for `SoundManager`, haptics, time, randomness, and network access.
- [ ] Make persistence writes explicit or debounced instead of saving on every `state` mutation.
- [ ] Define a small architecture rule and keep it enforced: views render, store coordinates, services own logic.

## Product / UX

- [ ] Polish the main battlefield flow until every core action is 1 tap away and visually obvious.
- [ ] Add onboarding or first-run hints for roulette, command center, clocks, and special modes.
- [ ] Tighten accessibility: Dynamic Type, VoiceOver labels, contrast, touch targets, reduced motion behavior.
- [ ] Add empty, loading, error, and recovery states for every user-facing async flow.
- [ ] Make interactions feel intentional across portrait/landscape, 2-10 players, and iPhone/iPad layouts.
- [ ] Add UX consistency rules for button styles, alerts, sheets, terminology, and feedback sounds/haptics.
- [ ] Validate the app with a few real Commander players and fix the top friction points they hit.

## Testing

- [ ] Get unit tests covering all game-rule branches: elimination rules, turn order, undo, counters, commander damage, mode decks, and persistence recovery.
- [ ] Add deterministic tests by injecting clock, random number generator, and service stubs everywhere needed.
- [ ] Add integration tests for app launch, load/save, migration, and recovery from corrupted persisted data.
- [ ] Expand UI tests to cover the highest-value journeys: start game, edit player, reset game, clocks, tokens, modes, card search.
- [ ] Measure line and branch coverage and set a floor for core logic.
- [ ] Run tests in CI on every change and keep failures blocking.

## Maintainability

- [ ] Break up very large view files like `BattlefieldViews.swift` and `CommandCenterSettingsPlayerViews.swift` into small components with clear ownership.
- [ ] Reduce file size/complexity targets: aim for smaller views, smaller extensions, and fewer reasons to edit the same file.
- [ ] Standardize naming and folder structure so related models, views, and services are easy to find.
- [ ] Add lightweight docs for app state, persistence format, and major gameplay flows.
- [ ] Remove silent failure paths where possible and surface meaningful errors for developers.
- [ ] Add linting/formatting and a small code-quality checklist for PRs.
- [ ] Keep dead code, duplicate UI patterns, and ad hoc helpers from accumulating.

## Production Readiness

- [ ] Add structured error logging for persistence, network failures, image handling, and unexpected state transitions.
- [ ] Introduce crash reporting and lightweight analytics for key failures and abandoned flows.
- [ ] Make persistence safer with versioning, migration tests, and better write-failure handling.
- [ ] Harden networking with retry/backoff behavior, cancellation handling, offline messaging, and service timeouts.
- [ ] Test cold launch, background/foreground transitions, memory pressure, and interrupted sessions.
- [ ] Add CI build, test, archive, and release checks so shipping is repeatable.
- [ ] Verify performance on older devices and large states: many players, long logs, many history entries, large custom images.
- [ ] Audit privacy and permissions behavior, especially around photos and stored user data.

## A+ Overall

- [ ] Core logic is mostly pure and independently testable.
- [ ] The UI feels polished, fast, accessible, and validated by real users.
- [ ] Tests are broad, deterministic, and always run in CI.
- [ ] Big files are gone; responsibilities are obvious.
- [ ] Failures are observable, recoverable, and rare.
