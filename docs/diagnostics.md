# Diagnostics

## What It Captures

- Local unclean-termination detection on next launch.
- Failure events for persistence saves/removals, card search, printings lookup, mode-deck loading, bounty fallbacks, and player image import.
- Lightweight analytics for app launch, scene active/background, game start/reset, and flow completion or abandonment.

## Storage

- Events are stored locally in `diagnostics-events.json` inside the app support directory.
- The last-session clean-exit flag is stored in `UserDefaults` under `CommanderTimer.lastSessionCleanExit`.

## Current Flow Tracking

- `settings`
- `player_detail`

## Notes

- This is intentionally local and dependency-free for now.
- It gives developers a practical breadcrumb trail without committing the project to a third-party crash vendor yet.
