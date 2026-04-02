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

Tests follow a three-tier strategy (see `docs/testing-coverage.md` for full details). The guiding principle is to push tests to the lowest tier that can cover the behavior.

- **Unit tests** (Tier 1): Pure rules, store logic, ViewModel async flows, persistence, performance budgets. This is the default tier for any behavior change.
- **View wiring tests** (Tier 2): ViewInspector tests that verify buttons and controls are connected to the correct store methods. Add or update these when changing view-to-store bindings, accessibility identifiers, or tap handler wiring.
- **UI tests** (Tier 3): Reserved for behaviors requiring the simulator — orientation, dynamic type, process lifecycle, launch performance. Do not add UI tests for logic that can be covered at Tier 1 or Tier 2.

Reviewers should:
- Expect every behavior change to add or update tests, or include a short explicit explanation for why automated coverage is not feasible.
- Confirm the author ran the existing affected tests instead of assuming older expectations still hold.
- Expect stale tests to be updated in the same change if behavior intentionally shifts.
- Push back on new UI tests that could be covered by unit or wiring tests instead.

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
