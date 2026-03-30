# Environment Overrides

These environment variables are used by the app and test targets to isolate state, stub network behavior, and simplify repeatable runs.

## Persistence

- `COMMANDER_TIMER_PERSISTENCE_DIR`
  Overrides the app support directory used by `AppPersistence`.

- `COMMANDER_TIMER_USERDEFAULTS_SUITE`
  Uses an isolated `UserDefaults` suite instead of `.standard`.

- `COMMANDER_TIMER_RESET_STATE=1`
  Clears persisted state/history during startup.

## Networking And Test Data

- `COMMANDER_TIMER_USE_STUB_SCRYFALL=1`
  Makes `ScryfallService` return deterministic local stub responses.

## Test Harness

- `COMMANDER_TIMER_SKIP_ONBOARDING=1`
  Reserved for UI-test setup and future first-run experiences.

## Usage Notes

- UI tests set unique persistence directories and user-default suites per run.
- Stub Scryfall responses are useful for offline development and deterministic UI flows.
- Any new environment override should be documented here when added.
