# Performance Budgets

These are lightweight engineering budgets for routine review and release checks.

## Baselines To Watch

- App launch to interactive battlefield: target under 2 seconds on a current simulator build.
- Card search response with stub data: first results visible within 0.5 seconds after debounce.
- Background persistence flush: target under 0.25 seconds for normal state payloads.

## Guardrails

- Prefer localized `@Published` state for ephemeral UI signals instead of expanding `AppState`.
- Keep expensive async work in view models or services so SwiftUI body recomputation stays cheap.
- When a battlefield or command-center screen grows, split presentation-only fragments before performance work is needed.

## Review Prompts

- Does this change broaden the number of views invalidated by one state mutation?
- Does this async flow cancel superseded work?
- Does this feature increase the amount or frequency of data persisted on each state change?
