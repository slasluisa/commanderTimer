# UX Rules

## Buttons

- Use `ArcaneButtonStyle` for the primary action in a section.
- Use `GhostButtonStyle` for secondary actions that keep the user in the same flow.
- Use `DestructiveButtonStyle` only for reset, removal, or data-loss actions.

## Alerts

- Keep titles in Title Case and use the canonical strings from `UXCopy` when available.
- Put the destructive action first and always include a cancel action when state can be lost.
- Reserve alerts for confirmation or recovery, not routine validation.

## Sheets

- Use `UXSheetDetents.playerDetail` for full editing flows.
- Use `UXSheetDetents.manualLife` for quick, single-task editing flows.
- Keep the command center full screen so tabs, history, and tools stay stable across device sizes.

## Terminology

- Use `Command Center`, not all-caps variants in source strings.
- Use `Start Game`, `Pass Turn`, `New Game`, `Pause Clock`, and `Resume Clock` consistently across battlefield and command-center surfaces.
- Use `Load Deck` before a mode deck exists, and `Draw Card` once it is ready.

## Feedback

- Route shared sound and haptic combinations through `GameStore.playFeedback(_:)`.
- Use `success` for confirmed progression, `tap` for standard toggles, `lightTap` for incremental adjustments, `impact` for resets or heavy state changes, `roll` for randomizers, `warning` for countdown pressure, `error` for invalid actions, and `tick` for roulette/countdown beats.
