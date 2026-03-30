# Gameplay Flows

This project routes gameplay through `GameStore` and a small set of focused collaborators.

## Setup And Start

- `GameStore` loads persisted state, applies theme-image migration, restores settings, and starts the clock tick publisher.
- `runRoulette()` clears the active player, animates through seats, then assigns the selected starter.
- `startGame()` sets `isGameStarted`, stamps `turnStartedAt`, starts the game stopwatch, and starts the chess clock for the active player.

## Turn Progression

- `advanceTurn()` first calls `applyElapsedTurnTime()` so the current player's metrics and clock bank are settled.
- It then picks the next non-eliminated player using `TurnRules.nextAlivePlayerID`.
- The store updates `activePlayerID`, increments `turnNumber`, resets `turnStartedAt`, and repoints the chess clock.
- A gameplay log entry is appended for the handoff.

## Player State Changes

- `PlayerStore` owns life totals, player count, counters, commander damage, commander names, themes, and elimination toggles.
- High-impact player edits call `snapshotPlayer()` first so one-step undo can restore the previous `PlayerState`.
- Life and commander-damage changes run through `checkElimination()` so thresholds from settings are enforced consistently.
- When an active player is eliminated, the turn is reassigned to the next available player and the turn timer is reset.

## Clocks

- `ClockController.handleTick()` advances `now` once per second and watches for chess-clock timeout.
- `toggleGameClock()` pauses or resumes the whole-game stopwatch.
- `toggleChessClock()` pauses or resumes the per-player clock system.
- `setChessMinutes()` clamps the configured bank length and adjusts stored player banks to stay within the new cap.

## Reset And Archive

- `resetGame()` archives the current game if it lasted more than 10 seconds.
- `archiveCurrentGame()` captures winner, duration, turn count, and per-player summary stats into `CompletedGame`.
- Reset then rebuilds a fresh `AppState` from current settings and starts a new roulette flow.

## Modes And Table Tools

- `ModeStore` owns dice rolls, coin flips, high roll, and mode-deck operations.
- Tool results go into `toolHistory`, while gameplay events go into `gameLog`.
- Planechase, Archenemy, and Bounty all use the same `ModeDeck` lifecycle: update, enable, draw, reshuffle.
