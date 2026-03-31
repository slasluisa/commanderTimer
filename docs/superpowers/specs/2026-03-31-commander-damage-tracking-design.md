# Commander Damage Tracking — Design Spec

## Overview

Add an inline commander damage tracking mode to the battlefield. Each player card gets a small button to enter the mode. When activated, all other player tiles transform to show commander damage counters oriented to the requesting player's perspective, while the requesting player's own tile shows a summary and a "Done" button.

## Activation

- A small ⚔️ (sword) icon button is placed next to the player name in the top area of each `BattlefieldTile`.
- Tapping it sets the app into commander damage mode for that player.
- The button is always visible on every player's tile (not just the active player).

## Battlefield Transformation

When player X enters commander damage mode:

### Other players' tiles

Each opponent's tile replaces its normal content (life total, clock, pass turn button) with:

- A label: "FROM {opponent name}" at the top.
- A large commander damage number in the center with +/- buttons (same style as `LifeAdjustButton`).
- If the opponent has a `partnerCommanderName` set (non-empty), the tile splits into two rows — one for the primary commander and one for the partner — each with independent +/- and damage counter.
- If only a primary commander, show a single damage counter.

### Requesting player's tile

- Header: "COMMANDER DAMAGE" label.
- Compact summary showing damage from each opponent (e.g., "P1: 3  P2: 0  P4: 7").
- A prominent "Done" capsule button to exit the mode.

### Orientation

All commander damage tile content is oriented to the **requesting player's perspective**. The normal `edge.rotation` that each tile uses is overridden so that all content faces the player who activated the mode. This means tiles that are normally upside down (top edge, rotated 180°) will have their commander damage content rotated to face the bottom player if the bottom player activated the mode.

The orientation of each tile in commander damage mode should match the rotation of the requesting player's `TableEdge`. For example, if a bottom-edge player (rotation 0°) activates the mode, all tiles render at 0° rotation. If a left-edge player (rotation 90°) activates, all tiles render at 90°.

## State Management

Add a `@State private var commanderDamageTrackerID: PlayerID?` to `BattlefieldScreen`. When non-nil, the battlefield is in commander damage mode for that player.

This is view-level state (not persisted in `AppState`) because:
- It's a transient UI mode, not game state.
- Commander damage values themselves are already persisted in `PlayerState.incomingCommanderDamage`.
- No need to persist across app restarts.

Pass this state down to `BattlefieldBoard` and `BattlefieldTile` so tiles know whether to render normally or in commander damage mode.

## Data Flow

The existing data model already supports everything needed:

- `PlayerState.incomingCommanderDamage: [CommanderDamageEntry]` — stores damage per source player per commander slot.
- `GameStore.setCommanderDamage(targetID:sourceID:slot:amount:)` — updates a damage entry and calls `checkElimination()`.
- `CommanderDamageEntry` has `sourcePlayerID`, `sourcePlayerName`, `slot` (primary/partner), and `amount`.
- `PlayerStore` auto-initializes damage entries for all opponents when `setCommanderDamage` is called.

When +/- is tapped on an opponent's tile in commander damage mode:
1. Read the current `CommanderDamageEntry.amount` for that source/slot combination.
2. Call `store.setCommanderDamage(targetID: trackerPlayerID, sourceID: opponentID, slot: slot, amount: currentAmount + delta)`.
3. This automatically triggers `checkElimination()` which checks the `commanderDamageThreshold` (default 21).

## Elimination Behavior

- When commander damage from a single source reaches the threshold (default 21), `checkElimination()` fires and marks the player as eliminated.
- The commander damage mode stays open — the player dismisses manually by tapping "Done".
- Upon returning to normal view, the defeated overlay is visible.

## Partner Commander Detection

A source player "has a partner commander" when `partnerCommanderName` is non-empty. In that case, the commander damage tile for that source shows two rows:

```
  Primary Commander Name
  [−]  5  [+]

  Partner Commander Name
  [−]  2  [+]
```

When there is no partner, a single row with just the damage total is shown (no commander name label needed).

## Component Changes

### New Views

- `CommanderDamageTile` — replaces the normal tile content when in commander damage mode. Shows the damage counter(s) for one opponent. Receives: target player ID, source player state, requesting player's edge (for orientation).
- `CommanderDamageSummaryTile` — the requesting player's own tile content. Shows summary + Done button. Receives: target player state, all opponents, requesting player's edge, dismiss action.

### Modified Views

- `BattlefieldScreen` — add `commanderDamageTrackerID` state, pass it to `BattlefieldBoard`.
- `BattlefieldBoard` — accept optional `commanderDamageTrackerID`, pass to tiles along with the requesting player's edge.
- `BattlefieldTile` — when commander damage mode is active, conditionally render `CommanderDamageTile` or `CommanderDamageSummaryTile` instead of the normal `RotatedLifeFace`. The activation ⚔️ button is part of the normal tile rendering (not the commander damage mode).
- `RotatedLifeFace` — add the ⚔️ button next to the player name. Tapping it calls an `onCommanderDamage` closure.

### No Changes Needed

- `GameStore`, `PlayerStore`, `GameplayRules` — all existing logic handles commander damage setting, threshold checking, and elimination already.
- `PlayerModels` — `CommanderDamageEntry`, `CommanderSlot` already defined.
- `AppState` — no changes (tracker ID is view-level state).

## Edge Cases

- **2-player game:** Only one opponent tile transforms. Still works normally.
- **3-player game:** Two opponent tiles transform.
- **5+ player (scrollable grid):** All opponent tiles in the grid transform. May need to scroll to see all.
- **Eliminated players:** An eliminated player's tile in commander damage mode should still show the damage counter (damage may need to be tracked for game log purposes). An eliminated player should not be able to activate commander damage mode (their tile has the defeated overlay).
- **Damage cannot go below 0:** Clamp the minimum at 0 when decrementing.
