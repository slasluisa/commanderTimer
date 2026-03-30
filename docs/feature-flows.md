# Feature Flows

## Gameplay Flow

- `BattlefieldScreen` renders the table and forwards user actions to `GameStore`.
- `GameStore` routes turn flow, life changes, clock actions, and token changes to focused collaborators in `Stores/`.
- `TurnRules`, `EliminationRules`, and `GameOutcomeRules` keep domain decisions out of SwiftUI views.

## Persistence Flow

- `AppPersistence` loads versioned state/history from file storage and migrates legacy `UserDefaults` payloads when present.
- `GameStore` debounces routine state saves and also performs an immediate save when the app enters the background.
- Persistence recovery messages are surfaced back to the battlefield so operators can tell when a migration or failure happened.

## Async Card And Modes Flow

- `CardSearchViewModel` debounces searches, cancels superseded work, and translates Scryfall failures into user-facing messages.
- `ModesViewModel` owns mode-deck loading tasks, cancellation, and fallback behavior for Bounty cards when networking degrades.
- `ScryfallService` handles retry/backoff, timeout mapping, offline detection, and stub responses for UI tests.

## Diagnostics Flow

- `DiagnosticsCenter` records launch, scene, feature-flow, and failure events to a versioned on-disk file.
- Corrupted diagnostics files are quarantined instead of blocking app launch.
- Flow markers from settings and player detail screens make incomplete user journeys easier to reconstruct during debugging.
- Audio setup failures and theme-image storage failures are recorded as diagnostics so those degradations are visible even when gameplay continues.
