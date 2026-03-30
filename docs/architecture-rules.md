# Architecture Rules

## Core Rule

- Views render state and forward user intent.
- `GameStore` coordinates app flows and dependency boundaries.
- Services and engines own business logic, persistence logic, and integration details.

## What Goes Where

- SwiftUI views should avoid mutating `AppState` directly.
- View models should orchestrate async loading and presentation state only.
- `GameStore` should expose named mutation methods and delegate behavior to collaborators.

## When to Use a ViewModel vs. a GameStore Method

A concern gets its own ViewModel only when a view needs **independent async lifecycle** that the store should not own — debouncing, cancellation, retry, or user-facing error mapping tied to a single screen's loading state. Examples: `CardSearchViewModel` (debounced network search with cancellation) and `ModesViewModel` (async deck loading with retry).

Everything else — synchronous state mutations, turn flow, persistence triggers, gameplay rules — belongs on `GameStore` or its focused collaborators. Do not introduce a ViewModel for synchronous presentation logic or simple formatting; use computed properties or `GameStore+Formatting` instead.
- Domain rules belong in pure rule types such as `EliminationRules`, `TurnRules`, and `GameOutcomeRules`.
- Side effects belong behind seams such as `SoundPlaying`, `HapticsProviding`, `CardSearching`, `DateProviding`, and `Randomizing`.

## Review Checklist

- If a view contains gameplay rules, move them into a service or rule type.
- If a store method starts mixing side effects with decision logic, split the decision into a pure rule and keep the side effect in the coordinator.
- If a new dependency talks to the outside world, add a protocol seam first.
- If a state mutation is hard to trace, replace it with a named store intent or helper.
