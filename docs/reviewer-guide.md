# Reviewer Guide

Use this as the fast path when reviewing meaningful changes to CommanderTimer.

## Design Intent

- Battlefield views should stay thin: they render `AppState` and forward intent into `GameStore`.
- `GameStore` is the coordination layer for table state, turn flow, timers, and persistence timing.
- Focused collaborators in `CommanderTimer/Stores` should own detailed gameplay, timer, mode, and persistence behavior instead of pushing that logic back into SwiftUI.
- Services in `CommanderTimer/Services` should hide platform and IO concerns such as persistence, diagnostics, audio, haptics, and networking.
- View models should only exist when a screen needs independent async lifecycle — debouncing, cancellation, retries, or user-facing error mapping. Synchronous presentation logic belongs on `GameStore` or computed properties, not a ViewModel. See `docs/architecture-rules.md` for the full boundary rule.

Primary references:

- `docs/architecture-rules.md`
- `docs/architecture-decisions.md`
- `docs/feature-flows.md`
- `docs/app-state.md`

## Review By Change Type

### Gameplay Or State Changes

- Check whether the change belongs in a rule type, store collaborator, or view.
- Confirm the change preserves state invariants such as active-player validity, turn metrics coverage, and chess-bank coverage.
- Review `docs/feature-flows.md` and `docs/app-state.md` if the behavior or persisted shape changed.

### Persistence Or Migration Changes

- Check `CommanderTimer/Services/AppPersistence.swift` and `CommanderTimer/Stores/GameStore+Persistence.swift`.
- Confirm failures are logged and surfaced through recovery messaging when user impact is possible.
- Review `docs/persistence-format.md` for schema/versioning drift.

### Async Networking Or Mode/Card Flows

- Check `CommanderTimer/ViewModels/CardSearchViewModel.swift`, `CommanderTimer/ViewModels/ModesViewModel.swift`, and `CommanderTimer/Services/ScryfallService.swift`.
- Confirm cancellation, retries, and user-facing error states still make sense.
- Review `docs/feature-flows.md` if the loading/fallback behavior changed.

### UI Structure Changes

- Check that files remain focused and still respect `docs/architecture-rules.md`.
- Prefer composition over adding new responsibilities to a large shared view file.
- Verify accessibility IDs remain intact where UI tests depend on them, even if accessibility improvements are deferred.

## Expected Test Scope

- Pure rules or invariant-sensitive state changes should add or update unit tests in `CommanderTimerTests`.
- Persistence, migration, diagnostics, or recovery behavior should add regression coverage near the existing persistence/diagnostics tests.
- View-model async changes should add tests for loading, cancellation, retry, and user-facing error mapping.
- UI flow changes should update `CommanderTimerUITests` when they affect navigation, persistence across relaunch, or critical screen states.
- Reviewers should expect every behavior change to add or update tests, or to include a short explicit explanation for why automated coverage is not feasible.
- Reviewers should confirm the author ran the existing affected tests instead of assuming older expectations still hold.
- If a change intentionally shifts behavior, reviewers should expect stale tests to be updated in the same change.

Current command shortcuts:

- `make build`
- `make unit-test`
- `make ui-test`

## Fast Review Questions

- Is the new behavior implemented in the right layer?
- Does the change widen `GameStore` or shared-file responsibilities unnecessarily?
- Are failure paths observable through logs/diagnostics and, when relevant, recovery messaging?
- Were the right docs updated for architecture, state, persistence, or workflow drift?
- Is the described test scope appropriate for the risk of the change?
- Did the change add or update tests for the new behavior, and were the affected existing tests actually run?
