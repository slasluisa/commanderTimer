# App State

`AppState` in `SpeedCommander/Models/Models.swift` is the single persisted snapshot for an in-progress game.

## Top-Level Fields

- `players`: all current `PlayerState` records, including life, counters, commander damage, theme, and messages.
- `activePlayerID`: the player whose turn is active right now.
- `isGameStarted`: whether the current table has moved out of setup and into an active game.
- `turnNumber`: the current turn counter.
- `turnStartedAt`: when the active turn began.
- `gameClock`: whole-game stopwatch state.
- `chessClock`: per-player clock state and remaining banks.
- `turnMetrics`: accumulated turns taken and active seconds per player.
- `toolHistory`: recent mode-tool outputs such as dice rolls and coin flips.
- `gameLog`: recent gameplay events such as life changes, elimination, and turn passing.
- `modes`: state for Planechase, Archenemy, and Bounty decks.
- `tokens`: Monarch, Initiative, and Day/Night markers.
- `settings`: user-configurable defaults and elimination thresholds.

## Invariants

- `players`, `turnMetrics`, and `chessClock.banks` are kept aligned by `syncAncillaryState()`.
- `activePlayerID` should either be `nil` during roulette/setup or point at a player that still exists.
- Commander-damage source names are derived data and are refreshed from the current player list after renames.
- `AppState.fresh()` is the canonical reset path and should be preferred over hand-building a new state.

## Mutation Style

- SwiftUI reads from `GameStore.state`.
- Feature entry points live on `GameStore`, but mutations flow through focused collaborators such as `TurnEngine`, `ClockController`, `PlayerStore`, `ModeStore`, and `PersistenceCoordinator`.
- Narrow mutation helpers such as `updateSettings`, `updateTokens`, `updateTurnMetrics`, and `updatePlayer` are preferred over broad state replacement.
