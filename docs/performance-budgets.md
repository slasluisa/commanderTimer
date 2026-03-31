# Performance Budgets

These are lightweight engineering budgets for routine review and release checks.

## Baselines To Watch

- App launch to interactive battlefield: target under 2 seconds on a current simulator build.
- Card search response with stub data: first results visible within 0.5 seconds after debounce.
- Background persistence flush: target under 0.25 seconds for normal state payloads.

## Automated Checks

- `make performance` runs the current budget checks locally.
- `scripts/check-performance-budgets.sh` validates the unit and UI budget tests and writes fresh `.xcresult` bundles under `/tmp`.
- Budget coverage currently includes:
  - launch to interactive battlefield in `CommanderTimerUITests`
  - debounced stubbed card-search response in `CardSearchViewModelTests`
  - immediate background persistence flush in `PerformanceTests`
- `DiagnosticsCenter` also starts MetricKit collection at app launch so real-device launch, responsiveness, and disk-write summaries are captured outside simulator-only checks.

## Guardrails

- Prefer localized `@Published` state for ephemeral UI signals instead of expanding `AppState`.
- Keep expensive async work in view models or services so SwiftUI body recomputation stays cheap.
- When a battlefield or command-center screen grows, split presentation-only fragments before performance work is needed.

## Review Prompts

- Does this change broaden the number of views invalidated by one state mutation?
- Does this async flow cancel superseded work?
- Does this feature increase the amount or frequency of data persisted on each state change?

## Current Render Hotspots

- Live clock updates should flow through `ClockTicker`, not through a widely observed `@Published` field on `GameStore`.
- Battlefield timer rendering should derive one `remainingSeconds` snapshot per tile render and pass it down, rather than re-querying the store in multiple nested views.
- Command center timer pills should read timer values from the shared ticker-driven timestamp so non-timer screens do not redraw every second.
