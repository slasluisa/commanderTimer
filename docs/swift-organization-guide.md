# Swift Organization Guide

## File Layout

- Start each Swift file with imports, then a short `// MARK:` for the primary type or concern.
- Prefer one primary type or feature area per file.
- Keep supporting view fragments or helper types near the feature they serve, but move them out once a file becomes hard to scan.
- Use focused extensions when a type needs a clearly separate responsibility such as formatting, persistence, or gameplay rules.

## Naming

- Views should be named after the screen, section, or row they render, such as `GameHistoryView` or `BattlefieldTileBackgroundView`.
- Stores should expose intent-style verbs such as `startGame()`, `setPlayerCount(_:)`, and `toggleChessClock()`.
- Rule types should read like domain concepts, such as `TurnRules` and `EliminationRules`.
- Support helpers should describe their seam or responsibility, such as `FeedbackServices`, `SystemDependencies`, or `DeviceShakeNotifier`.

## Boundaries

- Views render state and send user intent upward.
- View models own async loading state and cancellation.
- `GameStore` coordinates app flows and delegates detailed logic to collaborators.
- Services own persistence, networking, diagnostics, and platform integration.

## Review Heuristics

- If a view mutates `store.state` directly, replace it with a named store intent.
- If a file needs multiple unrelated `// MARK:` groups to stay readable, it likely wants to be split.
- If a helper name depends on implementation details instead of responsibility, rename it before adding more callers.
