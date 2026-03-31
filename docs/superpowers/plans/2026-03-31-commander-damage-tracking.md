# Commander Damage Tracking Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add inline commander damage tracking to the battlefield — each player can tap a button to transform opponent tiles into oriented damage counters.

**Architecture:** A view-level `@State` on `BattlefieldScreen` tracks which player (if any) is in commander damage mode. When active, `BattlefieldTile` conditionally renders new `CommanderDamageTile` or `CommanderDamageSummaryTile` views instead of the normal `RotatedLifeFace`. All damage mutations use the existing `GameStore.setCommanderDamage()` pipeline.

**Tech Stack:** SwiftUI, existing GameStore/PlayerStore, XCTest

---

## File Map

| Action | File | Responsibility |
|--------|------|----------------|
| Create | `CommanderTimer/Views/Battlefield/CommanderDamageTileViews.swift` | `CommanderDamageTile` (opponent damage counter) and `CommanderDamageSummaryTile` (requesting player's summary + Done) |
| Modify | `CommanderTimer/Views/Battlefield/BattlefieldViews.swift` | Add `commanderDamageTrackerID` state to `BattlefieldScreen`, pass through `BattlefieldBoard` |
| Modify | `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` | Conditionally render commander damage views |
| Modify | `CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift` | Add ⚔️ button next to player name |
| Create | `CommanderTimerTests/CommanderDamageUITests.swift` | Unit tests for the commander damage tile logic |

---

### Task 1: Add the ⚔️ button to RotatedLifeFace

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift:77-99` (name HStack)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift:44-56` (RotatedLifeFace properties)

- [ ] **Step 1: Add `onCommanderDamage` closure to `RotatedLifeFace`**

In `BattlefieldLifeFaceViews.swift`, add a new closure property to `RotatedLifeFace` after the existing closure properties (line 55):

```swift
let onCommanderDamage: () -> Void
```

- [ ] **Step 2: Add the ⚔️ button to the name HStack**

In the `HStack(alignment: .center)` block at line 77, add a button after the player name text and before the `if isActive` badge check. The button should only appear when the player is not eliminated:

```swift
HStack(alignment: .center) {
    Text(player.name)
        .font(Font.georgia(14, bold: true))
        .foregroundStyle(Arcane.cream)
        .lineLimit(1)

    if !player.isEliminated {
        Button(action: onCommanderDamage) {
            Image(systemName: "shield.lefthalf.filled.slash")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Arcane.bloodRose.opacity(0.7))
                .frame(width: 28, height: 28)
                .background(Arcane.bloodRose.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Arcane.bloodRose.opacity(0.25), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Track commander damage for \(player.name)")
        .accessibilityIdentifier("commander-damage-button-\(player.seat)")
    }

    if isActive && isGameStarted {
        LiveBadge()
    } else if isActive && !isGameStarted {
        // ... existing FIRST badge code (unchanged)
    }
}
```

- [ ] **Step 3: Build and verify**

Run: `xcodebuild build -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -quiet 2>&1 | tail -5`
Expected: BUILD SUCCEEDED (will fail until callers are updated — that's Task 3)

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift
git commit -m "feat: add commander damage button to RotatedLifeFace"
```

---

### Task 2: Create CommanderDamageTileViews.swift

**Files:**
- Create: `CommanderTimer/Views/Battlefield/CommanderDamageTileViews.swift`

- [ ] **Step 1: Create `CommanderDamageTile` view**

This view replaces opponent tile content when in commander damage mode. It shows the damage the requesting player has taken FROM this opponent's commander(s). All content is oriented to the requesting player's edge.

Create `CommanderTimer/Views/Battlefield/CommanderDamageTileViews.swift`:

```swift
import SwiftUI

// MARK: - CommanderDamageTile

struct CommanderDamageTile: View {
    @EnvironmentObject private var store: GameStore

    let targetPlayerID: PlayerID
    let sourcePlayer: PlayerState
    let requestingEdge: TableEdge

    private var hasPartner: Bool {
        !sourcePlayer.partnerCommanderName.isEmpty
    }

    private func currentAmount(slot: CommanderSlot) -> Int {
        guard let target = store.state.players.first(where: { $0.id == targetPlayerID }) else { return 0 }
        return target.incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourcePlayer.id && $0.slot == slot
        })?.amount ?? 0
    }

    private func adjust(slot: CommanderSlot, delta: Int) {
        let current = currentAmount(slot: slot)
        let newValue = max(0, current + delta)
        store.setCommanderDamage(targetID: targetPlayerID, sourceID: sourcePlayer.id, slot: slot, amount: newValue)
    }

    var body: some View {
        VStack(spacing: 8) {
            Spacer()

            Text("FROM \(sourcePlayer.name.uppercased())")
                .font(.system(size: 10, weight: .black))
                .tracking(1.5)
                .foregroundStyle(Arcane.lavender.opacity(0.7))

            if hasPartner {
                commanderRow(
                    label: sourcePlayer.primaryCommanderName.isEmpty ? "Primary" : sourcePlayer.primaryCommanderName,
                    slot: .primary
                )
                commanderRow(
                    label: sourcePlayer.partnerCommanderName,
                    slot: .partner
                )
            } else {
                damageCounter(slot: .primary, fontSize: 54)
            }

            Spacer()
        }
        .rotationEffect(.degrees(requestingEdge.rotation))
    }

    @ViewBuilder
    private func commanderRow(label: String, slot: CommanderSlot) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Arcane.lavender.opacity(0.5))
                .lineLimit(1)
            damageCounter(slot: slot, fontSize: 36)
        }
    }

    @ViewBuilder
    private func damageCounter(slot: CommanderSlot, fontSize: CGFloat) -> some View {
        let amount = currentAmount(slot: slot)
        HStack(spacing: 14) {
            LifeAdjustButton(
                symbol: "minus",
                accessibilityLabel: "Decrease commander damage from \(sourcePlayer.name)",
                accessibilityHint: "Reduces commander damage by 1"
            ) {
                adjust(slot: slot, delta: -1)
            } onLongPress: {
                adjust(slot: slot, delta: -5)
            }

            Text("\(amount)")
                .font(Font.georgia(fontSize, bold: true))
                .minimumScaleFactor(0.3)
                .lineLimit(1)
                .monospacedDigit()
                .foregroundStyle(
                    amount >= store.state.settings.commanderDamageThreshold
                        ? Arcane.bloodRose
                        : amount > 0 ? Arcane.cream : Arcane.lavender.opacity(0.5)
                )
                .shadow(color: amount >= store.state.settings.commanderDamageThreshold
                    ? Arcane.bloodRose.opacity(0.5)
                    : Arcane.violet.opacity(0.3), radius: 12)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.25), value: amount)
                .frame(minWidth: 48)

            LifeAdjustButton(
                symbol: "plus",
                accessibilityLabel: "Increase commander damage from \(sourcePlayer.name)",
                accessibilityHint: "Increases commander damage by 1"
            ) {
                adjust(slot: slot, delta: 1)
            } onLongPress: {
                adjust(slot: slot, delta: 5)
            }
        }
    }
}

// MARK: - CommanderDamageSummaryTile

struct CommanderDamageSummaryTile: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let requestingEdge: TableEdge
    let onDismiss: () -> Void

    private var opponents: [PlayerState] {
        store.state.players.filter { $0.id != player.id }
    }

    private func totalDamage(from sourceID: PlayerID) -> Int {
        player.incomingCommanderDamage
            .filter { $0.sourcePlayerID == sourceID }
            .reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        VStack(spacing: 8) {
            Spacer()

            Text("COMMANDER DAMAGE")
                .font(.system(size: 10, weight: .black))
                .tracking(2)
                .foregroundStyle(Arcane.lavender.opacity(0.7))

            HStack(spacing: 12) {
                ForEach(opponents) { opponent in
                    let total = totalDamage(from: opponent.id)
                    VStack(spacing: 2) {
                        Text(opponent.name)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Arcane.lavender.opacity(0.5))
                            .lineLimit(1)
                        Text("\(total)")
                            .font(Font.georgia(16, bold: true))
                            .monospacedDigit()
                            .foregroundStyle(
                                total >= store.state.settings.commanderDamageThreshold
                                    ? Arcane.bloodRose
                                    : total > 0 ? Arcane.cream : Arcane.lavender.opacity(0.4)
                            )
                    }
                }
            }

            Button(action: onDismiss) {
                Text("DONE")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(
                        Arcane.violet.opacity(0.25),
                        in: Capsule()
                    )
                    .overlay(Capsule().stroke(Arcane.violet.opacity(0.4), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .accessibilityLabel("Done tracking commander damage")
            .accessibilityIdentifier("commander-damage-done-button")

            Spacer()
        }
        .rotationEffect(.degrees(requestingEdge.rotation))
    }
}
```

- [ ] **Step 2: Build and verify the file compiles**

Run: `xcodebuild build -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -quiet 2>&1 | tail -5`
Expected: BUILD SUCCEEDED (new views compile but aren't used yet)

- [ ] **Step 3: Commit**

```bash
git add CommanderTimer/Views/Battlefield/CommanderDamageTileViews.swift
git commit -m "feat: add CommanderDamageTile and CommanderDamageSummaryTile views"
```

---

### Task 3: Wire commander damage mode through the view hierarchy

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldViews.swift:20-27` (BattlefieldScreen state)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldViews.swift:70-76` (BattlefieldBoard instantiation)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldViews.swift:181-269` (BattlefieldBoard)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:5-22` (BattlefieldTile properties)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:67-90` (BattlefieldTile body)

- [ ] **Step 1: Add state to BattlefieldScreen**

In `BattlefieldViews.swift`, add a new `@State` property to `BattlefieldScreen` after the existing `@State` properties (around line 27):

```swift
@State private var commanderDamageTrackerID: PlayerID?
```

- [ ] **Step 2: Update BattlefieldBoard to accept commander damage state**

Add new properties to `BattlefieldBoard` after the existing properties (around line 186):

```swift
var commanderDamageTrackerID: PlayerID?
let onCommanderDamage: (PlayerState) -> Void
let onDismissCommanderDamage: () -> Void
```

- [ ] **Step 3: Update BattlefieldBoard's tile() helper**

Replace the `tile(for:edge:)` function in `BattlefieldBoard` (lines 258-269) with a version that also accepts the geometry size (needed for `requestingEdge` to resolve correctly for 2/3-player layouts):

```swift
@ViewBuilder
private func tile(for index: Int, edge: TableEdge, size: CGSize) -> some View {
    let player = players[index]
    BattlefieldTile(
        player: player,
        edge: edge,
        commanderDamageTrackerID: commanderDamageTrackerID,
        requestingEdge: requestingEdge(for: size),
        onEdit: { onEdit(player) },
        onManualLife: { onManualLife(player) },
        onPassTurn: onPassTurn,
        onStartGame: onStartGame,
        onCommanderDamage: { onCommanderDamage(player) },
        onDismissCommanderDamage: onDismissCommanderDamage
    )
}
```

**Important:** All existing call sites of `tile(for:edge:)` in the `body` GeometryReader must be updated to pass `size` — e.g., `tile(for: 0, edge: .top, size: size)`.

private func requestingEdge(for size: CGSize) -> TableEdge? {
    guard let trackerID = commanderDamageTrackerID,
          let trackerIndex = players.firstIndex(where: { $0.id == trackerID }) else {
        return nil
    }
    return edgeForPlayer(at: trackerIndex, size: size)
}
```

- [ ] **Step 4: Add `edgeForPlayer(at:)` helper to BattlefieldBoard**

This helper resolves what edge a player is assigned to, matching the layout logic already in `body`. Add it after the `gridColumnCount` function:

```swift
private func edgeForPlayer(at index: Int, size: CGSize? = nil) -> TableEdge {
    let isLandscape = (size?.width ?? 0) > (size?.height ?? 0)
    switch players.count {
    case 2:
        if isLandscape {
            return index == 0 ? .left : .right
        }
        return index == 0 ? .top : .bottom
    case 3:
        if isLandscape {
            switch index {
            case 0: return .left
            case 1: return .top
            default: return .bottom
            }
        }
        switch index {
        case 0: return .top
        case 1: return .left
        default: return .right
        }
    case 4:
        return index < 2 ? .top : .bottom
    default:
        return .bottom
    }
}
```

- [ ] **Step 5: Update BattlefieldBoard instantiation in BattlefieldScreen**

In `BattlefieldScreen.body` (around line 70), update the `BattlefieldBoard` call to pass the new properties:

```swift
BattlefieldBoard(
    players: store.state.players,
    onEdit: { selectedPlayer = $0 },
    onManualLife: { manualLifePlayer = $0 },
    onPassTurn: { store.advanceTurn() },
    onStartGame: { store.startGame() },
    commanderDamageTrackerID: commanderDamageTrackerID,
    onCommanderDamage: { player in
        commanderDamageTrackerID = player.id
    },
    onDismissCommanderDamage: {
        commanderDamageTrackerID = nil
    }
)
.ignoresSafeArea()
```

- [ ] **Step 6: Add new properties to BattlefieldTile**

In `BattlefieldTileViews.swift`, add these properties to `BattlefieldTile` after the existing properties (around line 19):

```swift
let commanderDamageTrackerID: PlayerID?
let requestingEdge: TableEdge?
let onCommanderDamage: () -> Void
let onDismissCommanderDamage: () -> Void
```

And add a computed property:

```swift
private var isInCommanderDamageMode: Bool {
    commanderDamageTrackerID != nil
}

private var isCommanderDamageTracker: Bool {
    commanderDamageTrackerID == player.id
}
```

- [ ] **Step 7: Update BattlefieldTile body to conditionally render commander damage views**

In `BattlefieldTileViews.swift`, inside the `ZStack` in `body` (around line 69), replace the `RotatedLifeFace` block (lines 79-89) with conditional rendering:

```swift
if let trackerID = commanderDamageTrackerID, let reqEdge = requestingEdge {
    if player.id == trackerID {
        CommanderDamageSummaryTile(
            player: player,
            requestingEdge: reqEdge,
            onDismiss: onDismissCommanderDamage
        )
        .padding(geometry.size.width * 0.06)
    } else {
        CommanderDamageTile(
            targetPlayerID: trackerID,
            sourcePlayer: player,
            requestingEdge: reqEdge
        )
        .padding(geometry.size.width * 0.06)
    }
} else {
    RotatedLifeFace(
        player: player,
        edge: edge,
        isActive: isActive,
        isGameStarted: isGameStarted,
        remainingSeconds: remainingSeconds,
        onManualLife: onManualLife,
        onPassTurn: onPassTurn,
        onStartGame: onStartGame,
        onCommanderDamage: onCommanderDamage
    )
    .padding(geometry.size.width * 0.06)
}
```

- [ ] **Step 8: Hide non-essential overlays during commander damage mode**

Wrap the counter badges, life flash, clock overlays, and roulette overlays so they only show when NOT in commander damage mode. In `BattlefieldTileViews.swift`, wrap the blocks from after `RotatedLifeFace` through the roulette section (approximately lines 91-161) with:

```swift
if !isInCommanderDamageMode {
    // ... existing showDelta, counter badges, lifeFlash, clock, roulette code
}
```

The defeated overlay (lines 163-197) should remain visible regardless of mode.

- [ ] **Step 9: Build and verify everything compiles**

Run: `xcodebuild build -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -quiet 2>&1 | tail -5`
Expected: BUILD SUCCEEDED

- [ ] **Step 10: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldViews.swift \
        CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift \
        CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift
git commit -m "feat: wire commander damage mode through view hierarchy"
```

---

### Task 4: Write tests for commander damage tile logic

**Files:**
- Create: `CommanderTimerTests/CommanderDamageUITests.swift`

- [ ] **Step 1: Write tests**

Create `CommanderTimerTests/CommanderDamageUITests.swift`:

```swift
import XCTest

@testable import CommanderTimer

final class CommanderDamageUITests: GameStoreTestBase {

    // MARK: - CommanderDamageTile reads correct damage

    @MainActor
    func testCurrentAmountReturnsZeroWhenNoDamageEntryExists() throws {
        let store = try makeStore()
        let target = store.state.players[0]
        let source = store.state.players[1]

        // No damage set — target has empty incomingCommanderDamage
        let amount = target.incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == source.id && $0.slot == .primary
        })?.amount ?? 0

        XCTAssertEqual(amount, 0)
    }

    @MainActor
    func testDamageAmountReflectsAfterSet() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 7)

        let target = store.state.players[0]
        let amount = target.incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourceID && $0.slot == .primary
        })?.amount ?? 0

        XCTAssertEqual(amount, 7)
    }

    // MARK: - Increment / decrement logic

    @MainActor
    func testIncrementCommanderDamageByOne() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 3)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 4)

        let amount = store.state.players[0].incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourceID && $0.slot == .primary
        })?.amount ?? 0

        XCTAssertEqual(amount, 4)
        XCTAssertEqual(store.state.players[0].life, 40 - 4)
    }

    @MainActor
    func testDecrementCannotGoBelowZero() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 2)

        // Simulate clamping: max(0, 2 - 5) = 0
        let newAmount = max(0, 2 - 5)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: newAmount)

        let amount = store.state.players[0].incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourceID && $0.slot == .primary
        })?.amount ?? 0

        XCTAssertEqual(amount, 0)
        // Life should be restored: 40 - 0 = 40
        XCTAssertEqual(store.state.players[0].life, 40)
    }

    // MARK: - Partner commander slots

    @MainActor
    func testPartnerSlotTrackedIndependently() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 5)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .partner, amount: 3)

        let target = store.state.players[0]
        let primaryAmount = target.incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourceID && $0.slot == .primary
        })?.amount ?? 0
        let partnerAmount = target.incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourceID && $0.slot == .partner
        })?.amount ?? 0

        XCTAssertEqual(primaryAmount, 5)
        XCTAssertEqual(partnerAmount, 3)
        XCTAssertEqual(target.life, 40 - 5 - 3)
    }

    // MARK: - Elimination from commander damage

    @MainActor
    func testEliminationTriggersAt21CommanderDamage() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 21)

        XCTAssertTrue(store.state.players[0].isEliminated)
    }

    @MainActor
    func testEliminationDoesNotTriggerAt20() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 20)

        XCTAssertFalse(store.state.players[0].isEliminated)
    }

    @MainActor
    func testPartnerDamageAloneCanEliminate() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .partner, amount: 21)

        XCTAssertTrue(store.state.players[0].isEliminated)
    }

    // MARK: - Summary tile total calculation

    @MainActor
    func testTotalDamageFromSourceSumsBothSlots() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 8)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .partner, amount: 4)

        let target = store.state.players[0]
        let total = target.incomingCommanderDamage
            .filter { $0.sourcePlayerID == sourceID }
            .reduce(0) { $0 + $1.amount }

        XCTAssertEqual(total, 12)
    }

    // MARK: - Life adjustment from commander damage

    @MainActor
    func testLifeReducedByCommanderDamageAmount() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 10)

        XCTAssertEqual(store.state.players[0].life, 30)
    }

    @MainActor
    func testLifeRestoredWhenDamageDecreased() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 10)
        XCTAssertEqual(store.state.players[0].life, 30)

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 7)
        XCTAssertEqual(store.state.players[0].life, 33)
    }
}
```

- [ ] **Step 2: Run tests to verify they pass**

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CommanderTimerTests/CommanderDamageUITests -quiet 2>&1 | tail -20`
Expected: All tests pass (these test existing `GameStore` logic through the lens of the new feature's usage patterns)

- [ ] **Step 3: Commit**

```bash
git add CommanderTimerTests/CommanderDamageUITests.swift
git commit -m "test: add commander damage tracking tests"
```

---

### Task 5: Run full test suite and verify

**Files:** None (verification only)

- [ ] **Step 1: Run the full test suite**

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -quiet 2>&1 | tail -30`
Expected: All tests pass, no regressions

- [ ] **Step 2: Build for release to check warnings**

Run: `xcodebuild build -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -quiet 2>&1 | tail -10`
Expected: BUILD SUCCEEDED with no warnings in new files

- [ ] **Step 3: Final commit if any fixups were needed**

```bash
git add -A
git commit -m "fix: address test/build issues from commander damage feature"
```

Only commit if there are actual changes — skip if clean.
