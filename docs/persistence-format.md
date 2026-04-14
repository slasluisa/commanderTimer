# Persistence Format

`AppPersistence` stores current state and completed-game history as JSON files in the app support directory.

## Storage Locations

- Default directory: `Application Support/SpeedCommander`
- Override for tests or local tooling: `SPEED_COMMANDER_PERSISTENCE_DIR`
- Legacy storage source: `UserDefaults` keys `SpeedCommander.appState` and `SpeedCommander.gameHistory`

## Files

- `app-state.json`: serialized `AppState`
- `game-history.json`: serialized `[CompletedGame]`

## Load Behavior

- On launch, `loadAppData()` attempts to read the JSON files first.
- If JSON files do not exist, the loader falls back to the legacy `UserDefaults` keys.
- Successfully decoded legacy values are immediately re-saved into the file-based format and removed from `UserDefaults`.
- Missing data falls back to `AppState.fresh()` for state and `[]` for history.

## Recovery Behavior

- Corrupted JSON files are quarantined by renaming them to `*.corrupted-<timestamp>.json`.
- When a corrupted file is quarantined, the app returns a default value and adds a recovery message for the UI.
- Unreadable legacy `UserDefaults` payloads are discarded and replaced with defaults.
- `SPEED_COMMANDER_RESET_STATE=1` clears both JSON files and both legacy keys on startup.

## Current Format Notes

- Files are wrapped in a versioned `PersistedEnvelope` container and currently use schema version `1`.
- `AppState`, `AppSettings`, and related types use custom decoding defaults for newer fields so older payloads can still load.
- History is capped in memory to the most recent 50 completed games before save.
- Current save writes are atomic file writes triggered by the store's debounced persistence pipeline.
