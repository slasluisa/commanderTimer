# Architecture Decisions

## Single App Store

The app uses one `GameStore` as the primary SwiftUI-facing state owner. This keeps persisted state, derived game behavior, and view synchronization easy to follow in a small app.

## Focused Collaborators

`GameStore` delegates behavior to focused collaborators such as `TurnEngine`, `ClockController`, `PlayerStore`, `ModeStore`, and `PersistenceCoordinator`. This keeps the main store from absorbing all gameplay and persistence logic directly.

## Protocol Seams For Side Effects

Time, randomness, haptics, sound, and networking all live behind protocol seams. This supports deterministic tests and keeps product code independent of concrete platform implementations.

## Persisted Snapshot Model

`AppState` is the canonical persisted snapshot of an in-progress game. Reset flows should prefer `AppState.fresh()` instead of hand-building state.

## Local-First Diagnostics

Diagnostics are intentionally lightweight and stored locally. The goal is to preserve practical breadcrumbs without introducing a third-party dependency footprint too early.

## View Model Scope

View models are reserved for narrower async/presentation concerns such as card search and mode deck loading. Gameplay state and persisted app state stay in the store layer.
