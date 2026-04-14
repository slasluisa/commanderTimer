# Environment Overrides

These environment variables are used by the app and test targets to isolate state, stub network behavior, and simplify repeatable runs.

## Persistence

- `SPEED_COMMANDER_PERSISTENCE_DIR`
  Overrides the app support directory used by `AppPersistence`.

- `SPEED_COMMANDER_USERDEFAULTS_SUITE`
  Uses an isolated `UserDefaults` suite instead of `.standard`.

- `SPEED_COMMANDER_RESET_STATE=1`
  Clears persisted state/history during startup.

## Networking And Test Data

- `SPEED_COMMANDER_USE_STUB_SCRYFALL=1`
  Makes `ScryfallService` return deterministic local stub responses.

- `SPEED_COMMANDER_STUB_SCRYFALL_MODE=offline|empty`
  Forces stubbed Scryfall calls to fail offline or return empty results for deterministic test coverage.

- `SPEED_COMMANDER_STUB_SCRYFALL_DELAY_MS=<milliseconds>`
  Adds an artificial delay to stubbed Scryfall calls so loading states can be asserted in UI tests.

## Test Harness

- `SPEED_COMMANDER_SKIP_ONBOARDING=1`
  Reserved for UI-test setup and future first-run experiences.

- `SPEED_COMMANDER_UI_TEST_OPEN_COMMAND_CENTER=1`
  Opens the command center automatically on first appearance for deterministic UI tests.

- `SPEED_COMMANDER_UI_TEST_COMMAND_CENTER_TAB=game|log|tools|cards|modes|history|settings`
  Selects the initial command center tab when using the UI-test auto-open flow.

- `SPEED_COMMANDER_UI_TEST_START_GAME=1`
  Starts a fresh game on first appearance so UI tests can cover active-game-only controls without gesture setup.


## Usage Notes

- UI tests set unique persistence directories and user-default suites per run.
- Stub Scryfall responses are useful for offline development and deterministic UI flows.
- Any new environment override should be documented here when added.

## UI Test Scope

The UI test suite covers only behaviors requiring the simulator: orientation changes, dynamic type, persistence across process lifecycle, launch performance, and sheet presentation lifecycle. Logic previously tested through UI tests (tokens, clock controls, card search, manual life entry, modes, player editing) is now covered by unit tests and ViewInspector wiring tests. See `docs/testing-coverage.md` for the full testing strategy.
