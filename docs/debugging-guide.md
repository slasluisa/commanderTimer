# Debugging Guide

## Start Here

- Gameplay bug: inspect `SpeedCommander/Stores/GameStore+Gameplay.swift` and `SpeedCommander/Stores/GameStore+Persistence.swift`.
- Persistence bug: inspect `SpeedCommander/Services/AppPersistence.swift` and `docs/persistence-format.md`.
- Network bug: inspect `SpeedCommander/Services/ScryfallService.swift`.
- Launch or diagnostics bug: inspect `SpeedCommander/App/SpeedCommanderApp.swift` and `SpeedCommander/Services/DiagnosticsCenter.swift`.

## Common Debug Paths

### Life, Turn, And Elimination Problems

- Check `TurnEngine`, `PlayerStore`, and rule helpers first.
- Verify `AppState` invariants in `docs/app-state.md`.
- Inspect `state.gameLog` and diagnostics events for repro breadcrumbs.

### Persistence And Migration Problems

- Confirm the active persistence directory and user-default suite.
- Check whether the app recovered from corrupted files or migrated legacy storage.
- Inspect `lastSaveErrorMessage` and persistence logs.

### Card Search Problems

- Confirm whether stub mode is active.
- Check cancellation, retries, timeout handling, and user-facing error mapping in `ScryfallService`.
- Reproduce with a deterministic query and inspect diagnostics failure events.

### UI Flow Problems

- Search for the relevant accessibility identifiers first.
- Match the flow against `SpeedCommanderUITests`.
- If behavior differs by app state, reproduce from a clean persistence directory.

## Useful Commands

```sh
make build
make unit-test
make ui-test
make maintainability
```
