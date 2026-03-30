# Dark Arcane UI Redesign — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesign the Commander Timer iOS app with a "Dark Arcane" theme and decompose the monolithic ContentView.swift into focused files.

**Architecture:** Create a centralized `ArcaneTheme.swift` design system, then extract views from the 1,305-line `ContentView.swift` into `BattlefieldViews.swift`, `CommandCenterViews.swift`, `CardViews.swift`, and `SharedComponents.swift`. Each file gets the full arcane visual treatment. `ContentView.swift` shrinks to a thin entry point.

**Tech Stack:** SwiftUI, iOS system fonts (Georgia, Palatino, SF Pro)

**Spec:** `docs/superpowers/specs/2026-03-29-dark-arcane-ui-redesign.md`

---

### Task 1: Create ArcaneTheme.swift — Design System Foundation

**Files:**
- Create: `CommanderTimer/ArcaneTheme.swift`

This file defines all colors, font helpers, and button styles referenced by every other file. Must be created first.

- [ ] **Step 1: Create ArcaneTheme.swift with color constants, font helpers, and button styles**

```swift
import SwiftUI

// MARK: - Arcane Color Palette

enum Arcane {
    // Background tiers
    static let void = Color(hex: "#0A0A12")
    static let obsidian = Color(hex: "#12101E")
    static let dusk = Color(hex: "#1E1A2E")
    static let amethyst = Color(hex: "#2D1B4E")

    // Accent colors
    static let violet = Color(hex: "#7F5AF0")
    static let etherBlue = Color(hex: "#9AE3FF")
    static let relicGold = Color(hex: "#D4AF37")
    static let bloodRose = Color(hex: "#E05577")

    // Text colors
    static let cream = Color(hex: "#E8E0F0")
    static let lavender = Color(hex: "#C4B5FD")
    static let mist = Color.white.opacity(0.5)
    static let faded = Color.white.opacity(0.35)

    // Backgrounds
    static var voidToObsidian: LinearGradient {
        LinearGradient(colors: [void, obsidian], startPoint: .top, endPoint: .bottom)
    }
}

// MARK: - Font Helpers

extension Font {
    static func georgia(_ size: CGFloat, bold: Bool = false) -> Font {
        bold ? .custom("Georgia-Bold", size: size) : .custom("Georgia", size: size)
    }

    static func palatino(_ size: CGFloat, italic: Bool = false) -> Font {
        italic ? .custom("Palatino-Italic", size: size) : .custom("Palatino-Roman", size: size)
    }
}

// MARK: - Button Styles

struct ArcaneButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Arcane.lavender)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [Arcane.violet.opacity(0.25), Arcane.violet.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .opacity(configuration.isPressed ? 0.6 : 1),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Arcane.violet.opacity(0.3), lineWidth: 1)
            )
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.5))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Color.white.opacity(configuration.isPressed ? 0.02 : 0.04),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Arcane.bloodRose)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Arcane.bloodRose.opacity(configuration.isPressed ? 0.08 : 0.15),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Arcane.bloodRose.opacity(0.3), lineWidth: 1)
            )
    }
}

// MARK: - Hex Color Extension

extension Color {
    init(hex: String) {
        let sanitized = hex.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }
}
```

- [ ] **Step 2: Build the project**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED. If there's a duplicate `Color.init(hex:)` error, proceed to Step 3 which resolves it.

- [ ] **Step 3: Remove the duplicate Color.init(hex:) from ContentView.swift**

The `Color.init(hex:)` extension currently lives at the bottom of `ContentView.swift` (lines 1295–1305). Remove it since `ArcaneTheme.swift` now provides it.

Remove this block from `ContentView.swift`:

```swift
private extension Color {
    init(hex: String) {
        let sanitized = hex.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }
}
```

Also note: the old extension was `private` — the new one in `ArcaneTheme.swift` is `internal`, so all files can see it.

- [ ] **Step 4: Build again to verify no duplicate symbols**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED

- [ ] **Step 5: Commit**

```bash
cd /Users/solomon/code/commanderTimer
git add CommanderTimer/ArcaneTheme.swift CommanderTimer/ContentView.swift
git commit -m "feat: add ArcaneTheme design system with color palette, fonts, and button styles"
```

---

### Task 2: Update Models.swift — Darken Player Theme Presets

**Files:**
- Modify: `CommanderTimer/Models.swift:135-144` (PlayerTheme.presets)

- [ ] **Step 1: Replace the PlayerTheme.presets hex values with darkened arcane palette**

In `Models.swift`, replace the `presets` array:

```swift
    static let presets: [PlayerTheme] = [
        PlayerTheme(primaryHex: "#8B3A1A", secondaryHex: "#D4713A", imageData: nil),
        PlayerTheme(primaryHex: "#1A3A5C", secondaryHex: "#3A7ABD", imageData: nil),
        PlayerTheme(primaryHex: "#1A4A2A", secondaryHex: "#3A8A4A", imageData: nil),
        PlayerTheme(primaryHex: "#6B1A3A", secondaryHex: "#C04060", imageData: nil),
        PlayerTheme(primaryHex: "#2D1B5E", secondaryHex: "#6B3FD0", imageData: nil),
        PlayerTheme(primaryHex: "#1A2A5C", secondaryHex: "#3060C0", imageData: nil),
        PlayerTheme(primaryHex: "#5C4A0A", secondaryHex: "#B89A20", imageData: nil),
        PlayerTheme(primaryHex: "#1A1A2E", secondaryHex: "#3A3A5E", imageData: nil)
    ]
```

- [ ] **Step 2: Build to verify**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED

- [ ] **Step 3: Commit**

```bash
cd /Users/solomon/code/commanderTimer
git add CommanderTimer/Models.swift
git commit -m "feat: darken player theme presets for arcane palette"
```

---

### Task 3: Create SharedComponents.swift — Extract and Restyle Shared Views

**Files:**
- Create: `CommanderTimer/SharedComponents.swift`
- Modify: `CommanderTimer/ContentView.swift` (remove old versions)

Extract `SectionCard`, `MetricPill`, `SmallCounterBadge`, `FlowLayout`, and the `formattedDuration` extension from `ContentView.swift` into a new file. Apply arcane styling during extraction.

- [ ] **Step 1: Create SharedComponents.swift with restyled shared views**

```swift
import SwiftUI

// MARK: - Section Card

struct SectionCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.georgia(15))
                    .foregroundStyle(Arcane.lavender)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Arcane.faded)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Metric Pill

struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Arcane.faded)
                .tracking(1)
            Text(value)
                .font(.georgia(20))
                .monospacedDigit()
                .foregroundStyle(Arcane.cream)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - Counter Badge

struct SmallCounterBadge: View {
    let counter: CounterValue

    private var tint: Color {
        switch counter.name.lowercased() {
        case "poison": return Arcane.bloodRose
        case "energy": return Arcane.etherBlue
        default: return Arcane.mist
        }
    }

    private var textColor: Color {
        switch counter.name.lowercased() {
        case "poison": return Color(hex: "#FF8AAA")
        case "energy": return Arcane.etherBlue
        default: return Arcane.mist
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(counter.name)
                .lineLimit(1)
            Text("\(counter.value)")
                .font(.caption.monospacedDigit().weight(.bold))
        }
        .font(.caption2.weight(.black))
        .foregroundStyle(textColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
    }
}

// MARK: - Flow Layout

struct FlowLayout<Data, Content>: View where Data: RandomAccessCollection, Data.Element == (key: String, value: String), Content: View {
    let items: Data
    let itemContent: (String, String) -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, pair in
                itemContent(pair.key, pair.value)
            }
        }
    }
}

// MARK: - Formatted Duration

extension GameStore {
    func formattedDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = max(0, Int(interval))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
```

- [ ] **Step 2: Remove the old versions from ContentView.swift**

Remove the following from `ContentView.swift` (they are all `private` — the new versions in `SharedComponents.swift` are `internal`):

1. `private struct SmallCounterBadge` (lines 315–331)
2. `private struct MetricPill` (lines 1197–1213)
3. `private struct SectionCard` (lines 1215–1234)
4. `private struct FlowLayout` (lines 1269–1280)
5. `private extension GameStore { func formattedDuration` (lines 1282–1293)

Also remove the old button styles that will be replaced:
6. `private struct CircleActionButtonStyle` (lines 1236–1244)
7. `private struct PrimaryActionButtonStyle` (lines 1247–1256)
8. `private struct SecondaryActionButtonStyle` (lines 1258–1267)

After removal, update all references in `ContentView.swift`:
- Replace `.buttonStyle(PrimaryActionButtonStyle())` with `.buttonStyle(ArcaneButtonStyle())`
- Replace `.buttonStyle(SecondaryActionButtonStyle())` with `.buttonStyle(GhostButtonStyle())`
- Remove `private` access modifiers from `SmallCounterBadge`, `SectionCard`, `MetricPill`, `FlowLayout` usages (they're now in a separate file and don't need `private`).

- [ ] **Step 3: Build to verify**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
cd /Users/solomon/code/commanderTimer
git add CommanderTimer/SharedComponents.swift CommanderTimer/ContentView.swift
git commit -m "feat: extract shared components with arcane styling"
```

---

### Task 4: Create BattlefieldViews.swift — Extract and Restyle Battlefield

**Files:**
- Create: `CommanderTimer/BattlefieldViews.swift`
- Modify: `CommanderTimer/ContentView.swift` (remove old battlefield views)

Extract `TableEdge`, `BattlefieldScreen`, `BattlefieldBoard`, `BattlefieldTile`, `RotatedLifeFace`, `LifeAdjustButton`, and `CenterHub` from `ContentView.swift`. Apply full arcane treatment: remove the black container box, add scrying orb, dark tiles with glow, gold borders.

- [ ] **Step 1: Create BattlefieldViews.swift with the full arcane battlefield**

```swift
import PhotosUI
import SwiftUI

// MARK: - Table Edge

enum TableEdge {
    case top, bottom, left, right

    var rotation: Double {
        switch self {
        case .top: return 180
        case .bottom: return 0
        case .left: return 90
        case .right: return -90
        }
    }
}

// MARK: - Battlefield Screen

struct BattlefieldScreen: View {
    @EnvironmentObject private var store: GameStore
    @State private var selectedPlayer: PlayerState?
    @State private var manualLifePlayer: PlayerState?
    @State private var showingCommandCenter = false
    @State private var commandCenterTab: CommandCenterTab = .game

    var body: some View {
        ZStack {
            Arcane.voidToObsidian
                .ignoresSafeArea()

            GeometryReader { geometry in
                ZStack {
                    BattlefieldBoard(
                        players: store.state.players,
                        onEdit: { selectedPlayer = $0 },
                        onManualLife: { manualLifePlayer = $0 }
                    )
                    .padding(12)

                    CenterHub(
                        activePlayerName: store.activePlayer?.name ?? "No Active Player",
                        isClockRunning: store.state.chessClock.isRunning,
                        onOpenMenu: { showingCommandCenter = true },
                        onPassTurn: { store.advanceTurn() }
                    )
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                }
            }
            .padding(.vertical, 8)
        }
        .sheet(item: $selectedPlayer) { player in
            PlayerDetailSheet(playerID: player.id)
                .presentationDetents([.large])
        }
        .sheet(item: $manualLifePlayer) { player in
            ManualLifeSheet(playerID: player.id)
                .presentationDetents([.medium])
        }
        .fullScreenCover(isPresented: $showingCommandCenter) {
            CommandCenterSheet(selection: $commandCenterTab) { player in
                showingCommandCenter = false
                selectedPlayer = player
            }
        }
    }
}

// MARK: - Battlefield Board

struct BattlefieldBoard: View {
    let players: [PlayerState]
    let onEdit: (PlayerState) -> Void
    let onManualLife: (PlayerState) -> Void

    private let divider: CGFloat = 5

    var body: some View {
        Group {
            switch players.count {
            case 2:
                VStack(spacing: divider) {
                    BattlefieldTile(player: players[0], edge: .top, onEdit: { onEdit(players[0]) }, onManualLife: { onManualLife(players[0]) })
                    BattlefieldTile(player: players[1], edge: .bottom, onEdit: { onEdit(players[1]) }, onManualLife: { onManualLife(players[1]) })
                }
            case 3:
                VStack(spacing: divider) {
                    BattlefieldTile(player: players[0], edge: .top, onEdit: { onEdit(players[0]) }, onManualLife: { onManualLife(players[0]) })
                    HStack(spacing: divider) {
                        BattlefieldTile(player: players[1], edge: .left, onEdit: { onEdit(players[1]) }, onManualLife: { onManualLife(players[1]) })
                        BattlefieldTile(player: players[2], edge: .right, onEdit: { onEdit(players[2]) }, onManualLife: { onManualLife(players[2]) })
                    }
                }
            case 4:
                VStack(spacing: divider) {
                    HStack(spacing: divider) {
                        BattlefieldTile(player: players[0], edge: .left, onEdit: { onEdit(players[0]) }, onManualLife: { onManualLife(players[0]) })
                        BattlefieldTile(player: players[1], edge: .right, onEdit: { onEdit(players[1]) }, onManualLife: { onManualLife(players[1]) })
                    }
                    HStack(spacing: divider) {
                        BattlefieldTile(player: players[2], edge: .left, onEdit: { onEdit(players[2]) }, onManualLife: { onManualLife(players[2]) })
                        BattlefieldTile(player: players[3], edge: .right, onEdit: { onEdit(players[3]) }, onManualLife: { onManualLife(players[3]) })
                    }
                }
            default:
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: divider) {
                        ForEach(players) { player in
                            BattlefieldTile(player: player, edge: .bottom, onEdit: { onEdit(player) }, onManualLife: { onManualLife(player) })
                                .frame(minHeight: 220)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Battlefield Tile

struct BattlefieldTile: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let edge: TableEdge
    let onEdit: () -> Void
    let onManualLife: () -> Void

    private var nonZeroCounters: [CounterValue] {
        player.counters.filter { $0.value > 0 }.prefix(3).map { $0 }
    }

    private var clockString: String {
        store.formattedDuration(store.remainingClock(for: player.id))
    }

    private var isActive: Bool {
        store.state.activePlayerID == player.id
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Tile background
                tileBackground

                // Inner glow overlay
                RadialGradient(
                    colors: [Color.white.opacity(0.08), .clear],
                    center: UnitPoint(x: 0.4, y: 0.3),
                    startRadius: 0,
                    endRadius: geometry.size.width * 0.7
                )

                RotatedLifeFace(
                    player: player,
                    edge: edge,
                    onManualLife: onManualLife
                )
                .padding(geometry.size.width * 0.08)

                // Header row
                VStack {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(player.name)
                                .font(.georgia(14, bold: true))
                                .foregroundStyle(Arcane.cream)
                                .lineLimit(1)
                            Text(clockString)
                                .font(.system(size: 10).monospacedDigit())
                                .foregroundStyle(Arcane.faded)
                        }
                        Spacer()
                        if isActive {
                            Text("LIVE")
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(Arcane.lavender)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    Arcane.violet.opacity(0.3),
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .stroke(Arcane.violet.opacity(0.5), lineWidth: 1)
                                )
                        }
                    }
                    .padding(14)

                    Spacer()

                    if !nonZeroCounters.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(nonZeroCounters) { counter in
                                SmallCounterBadge(counter: counter)
                            }
                            Spacer()
                        }
                        .padding(14)
                    }
                }

                // Eliminated overlay
                if player.isEliminated {
                    ZStack {
                        Arcane.void.opacity(0.75)
                        RadialGradient(
                            colors: [Arcane.bloodRose.opacity(0.1), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 150
                        )
                        VStack(spacing: 6) {
                            Text("DEFEATED")
                                .font(.georgia(22, bold: true))
                                .foregroundStyle(Color(hex: "#FF8AAA"))
                                .tracking(2)
                            Text(player.defeatMessage)
                                .font(.palatino(13, italic: true))
                                .foregroundStyle(Color(hex: "#C8B4DC").opacity(0.5))
                        }
                        .padding(20)
                        .multilineTextAlignment(.center)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        isActive ? Arcane.violet.opacity(0.7) : Arcane.relicGold.opacity(0.12),
                        lineWidth: isActive ? 2 : 1
                    )
            )
            .shadow(color: isActive ? Arcane.violet.opacity(0.3) : .clear, radius: 8)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .onLongPressGesture(minimumDuration: 0.45, perform: onEdit)
        }
    }

    @ViewBuilder
    private var tileBackground: some View {
        if let imageData = player.theme.imageData, let uiImage = UIImage(data: imageData) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.4), Color(hex: player.theme.primaryHex).opacity(0.35)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            LinearGradient(
                colors: [Color(hex: player.theme.secondaryHex), Color(hex: player.theme.primaryHex)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// MARK: - Rotated Life Face

struct RotatedLifeFace: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let edge: TableEdge
    let onManualLife: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            LifeAdjustButton(symbol: "minus") {
                store.adjustLife(for: player.id, by: -1)
            } onLongPress: {
                store.adjustLife(for: player.id, by: -10)
            }

            Spacer()

            Button(action: onManualLife) {
                Text("\(player.life)")
                    .font(.georgia(96, bold: true))
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .foregroundStyle(Arcane.cream)
                    .shadow(color: Arcane.violet.opacity(0.3), radius: 20)
                    .contentTransition(.numericText())
            }
            .buttonStyle(.plain)

            Spacer()

            LifeAdjustButton(symbol: "plus") {
                store.adjustLife(for: player.id, by: 1)
            } onLongPress: {
                store.adjustLife(for: player.id, by: 10)
            }
        }
        .padding(.vertical, 16)
        .rotationEffect(.degrees(edge.rotation))
    }
}

// MARK: - Life Adjust Button

struct LifeAdjustButton: View {
    let symbol: String
    let action: () -> Void
    let onLongPress: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.5))
                .frame(width: 44, height: 44)
                .background(
                    Color.white.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                onLongPress()
            }
        )
    }
}

// MARK: - Center Hub (Scrying Orb)

struct CenterHub: View {
    let activePlayerName: String
    let isClockRunning: Bool
    let onOpenMenu: () -> Void
    let onPassTurn: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            // Scrying orb
            Button(action: onOpenMenu) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Arcane.amethyst, Arcane.void],
                                center: UnitPoint(x: 0.35, y: 0.35),
                                startRadius: 0,
                                endRadius: 40
                            )
                        )
                        .overlay(
                            Circle()
                                .stroke(Arcane.relicGold.opacity(0.3), lineWidth: 2)
                        )
                        .shadow(color: Arcane.violet.opacity(0.2), radius: 20)

                    VStack(spacing: 4) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 18, weight: .bold))
                        Text(isClockRunning ? "Clock On" : "Paused")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundStyle(Arcane.relicGold.opacity(0.7))
                }
                .frame(width: 72, height: 72)
            }
            .buttonStyle(.plain)

            // Pass turn
            Button(action: onPassTurn) {
                Text("Pass Turn")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        LinearGradient(
                            colors: [Arcane.violet.opacity(0.3), Arcane.violet.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule()
                    )
                    .overlay(Capsule().stroke(Arcane.violet.opacity(0.3), lineWidth: 1))
            }
            .buttonStyle(.plain)

            // Active player label
            Text("\(activePlayerName)'s turn")
                .font(.palatino(10, italic: true))
                .foregroundStyle(Color(hex: "#C8B4DC").opacity(0.5))
        }
        .shadow(color: .black.opacity(0.3), radius: 14, y: 10)
    }
}
```

- [ ] **Step 2: Remove old battlefield views from ContentView.swift**

Remove these from `ContentView.swift`:
1. `private enum TableEdge` (lines 18–36)
2. `private struct BattlefieldScreen` (lines 38–95)
3. `private struct BattlefieldBoard` (lines 97–143)
4. `private struct BattlefieldTile` (lines 145–251)
5. `private struct RotatedLifeFace` (lines 253–291)
6. `private struct LifeAdjustButton` (lines 293–313)
7. `private struct CenterHub` (lines 333–385)
8. `private struct Hexagon` (lines 387–402)

`ContentView.swift` should now only contain `ContentView` (the entry point), `CommandCenterTab` enum, and all the Command Center / sheet views.

- [ ] **Step 3: Build to verify**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED. If there are errors about missing types or access levels, fix them — the most likely issue is that some types were `private` and now need to be found across files.

- [ ] **Step 4: Commit**

```bash
cd /Users/solomon/code/commanderTimer
git add CommanderTimer/BattlefieldViews.swift CommanderTimer/ContentView.swift
git commit -m "feat: extract battlefield views with dark arcane styling and scrying orb hub"
```

---

### Task 5: Create CardViews.swift — Extract and Restyle Card Search

**Files:**
- Create: `CommanderTimer/CardViews.swift`
- Modify: `CommanderTimer/ContentView.swift` (remove old card views)

Extract `CardSearchView`, `CardDetailSheet`, and `AsyncCardImage` from `ContentView.swift`. Replace default `List` with custom styled `ScrollView`.

- [ ] **Step 1: Create CardViews.swift with arcane-styled card views**

```swift
import SwiftUI

// MARK: - Card Search

struct CardSearchView: View {
    @State private var searchText = ""
    @State private var cards: [ScryfallCard] = []
    @State private var selectedCard: ScryfallCard?
    @State private var printings: [ScryfallCard] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Arcane.faded)
                    TextField("Search any MTG card", text: $searchText)
                        .foregroundStyle(Arcane.cream)
                        .onSubmit { Task { await search() } }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(Arcane.bloodRose)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }

                // Results
                LazyVStack(spacing: 6) {
                    ForEach(cards) { card in
                        Button {
                            selectedCard = card
                            Task { await loadPrintings(for: card) }
                        } label: {
                            HStack(spacing: 14) {
                                AsyncCardImage(url: card.displayImageURL)
                                    .frame(width: 52, height: 72)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(card.name)
                                        .font(.georgia(14, bold: true))
                                        .foregroundStyle(Arcane.cream)
                                    Text(card.typeLine)
                                        .font(.subheadline)
                                        .foregroundStyle(Arcane.mist)
                                    Text("\(card.setName) · \(card.displayPrice)")
                                        .font(.caption)
                                        .foregroundStyle(Arcane.relicGold.opacity(0.6))
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.white.opacity(0.02))
                                    .stroke(Color.white.opacity(0.04), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .overlay {
            if isLoading {
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(Arcane.violet)
                    Text("Searching Scryfall…")
                        .font(.palatino(13, italic: true))
                        .foregroundStyle(Arcane.faded)
                }
            }
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
        .sheet(item: $selectedCard) { card in
            CardDetailSheet(card: card, printings: printings)
        }
    }

    private func search() async {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            cards = try await ScryfallService.shared.searchCards(query: searchText)
        } catch {
            errorMessage = "Card lookup failed. Check your connection and try again."
        }
        isLoading = false
    }

    private func loadPrintings(for card: ScryfallCard) async {
        guard let uri = card.printsSearchURI else { return }
        do {
            printings = try await ScryfallService.shared.printings(for: uri)
        } catch {
            printings = []
        }
    }
}

// MARK: - Card Detail

struct CardDetailSheet: View {
    let card: ScryfallCard
    let printings: [ScryfallCard]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    AsyncCardImage(url: card.displayImageURL)
                        .frame(height: 360)
                        .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(card.name)
                            .font(.georgia(30, bold: true))
                            .foregroundStyle(Arcane.cream)
                        Text(card.typeLine)
                            .foregroundStyle(Arcane.mist)
                        Text(card.oracleText ?? card.cardFaces?.compactMap(\.oracleText).joined(separator: "\n\n") ?? "No oracle text available.")
                            .foregroundStyle(Arcane.cream.opacity(0.8))
                    }

                    SectionCard(title: "Market", subtitle: card.displayPrice) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Set: \(card.setName)")
                                .foregroundStyle(Arcane.mist)
                            Text("Collector #: \(card.collectorNumber)")
                                .foregroundStyle(Arcane.mist)
                            Text("Rarity: \(card.rarity.capitalized)")
                                .foregroundStyle(Arcane.relicGold.opacity(0.7))
                        }
                    }

                    SectionCard(title: "Legality", subtitle: "Quick rules lookup") {
                        FlowLayout(items: card.legalities.sorted(by: { $0.key < $1.key }), itemContent: { format, legality in
                            Text("\(format.capitalized): \(legality.capitalized)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(legality == "legal" ? Color.green : Arcane.faded)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    legality == "legal" ? Color.green.opacity(0.12) : Color.white.opacity(0.04),
                                    in: Capsule()
                                )
                        })
                    }

                    if !printings.isEmpty {
                        SectionCard(title: "Printings", subtitle: "Available versions") {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(printings.prefix(12)) { printing in
                                    HStack {
                                        Text(printing.setName)
                                            .foregroundStyle(Arcane.mist)
                                        Spacer()
                                        Text(printing.displayPrice)
                                            .foregroundStyle(Arcane.relicGold.opacity(0.6))
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Arcane.voidToObsidian.ignoresSafeArea())
            .navigationTitle("Card Details")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

// MARK: - Async Card Image

struct AsyncCardImage: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        } placeholder: {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Arcane.dusk)
                .overlay(ProgressView().tint(Arcane.violet))
        }
    }
}
```

- [ ] **Step 2: Remove old card views from ContentView.swift**

Remove these from `ContentView.swift`:
1. `private struct CardSearchView` (lines ~847–921)
2. `private struct CardDetailSheet` (lines ~923–981)
3. `private struct AsyncCardImage` (lines ~1180–1195)

- [ ] **Step 3: Build to verify**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
cd /Users/solomon/code/commanderTimer
git add CommanderTimer/CardViews.swift CommanderTimer/ContentView.swift
git commit -m "feat: extract card views with arcane styling"
```

---

### Task 6: Create CommandCenterViews.swift — Extract and Restyle Command Center

**Files:**
- Create: `CommanderTimer/CommandCenterViews.swift`
- Modify: `CommanderTimer/ContentView.swift` (slim to entry point)

Extract `CommandCenterTab`, `CommandCenterSheet`, `GameCenterView`, `ToolsView`, `ModesView`, `SettingsView`, `PlayerDetailSheet`, `CommanderDamageEditor`, and `ManualLifeSheet`. Apply full arcane treatment: custom tab bar, replace Forms with ScrollViews, dark sections.

- [ ] **Step 1: Create CommandCenterViews.swift with all command center views**

```swift
import PhotosUI
import SwiftUI

// MARK: - Tab Enum

enum CommandCenterTab: Hashable {
    case game, tools, cards, modes, settings

    var label: String {
        switch self {
        case .game: return "Game"
        case .tools: return "Tools"
        case .cards: return "Cards"
        case .modes: return "Modes"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .game: return "person.3.sequence.fill"
        case .tools: return "dice.fill"
        case .cards: return "magnifyingglass"
        case .modes: return "sparkles.rectangle.stack"
        case .settings: return "slider.horizontal.3"
        }
    }

    static let allTabs: [CommandCenterTab] = [.game, .tools, .cards, .modes, .settings]
}

// MARK: - Command Center Shell

struct CommandCenterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: CommandCenterTab
    let onEditPlayer: (PlayerState) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Navigation bar
            HStack {
                Text("Command Center")
                    .font(.georgia(18))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Text("CLOSE")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Arcane.relicGold.opacity(0.6))
                        .tracking(1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            // Custom tab bar
            HStack(spacing: 0) {
                ForEach(CommandCenterTab.allTabs, id: \.self) { tab in
                    Button {
                        selection = tab
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 14))
                            Text(tab.label)
                                .font(.system(size: 10, weight: selection == tab ? .bold : .regular))
                        }
                        .foregroundStyle(selection == tab ? Arcane.lavender : Arcane.faded)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) {
                            if selection == tab {
                                Rectangle()
                                    .fill(Arcane.violet)
                                    .frame(height: 2)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.white.opacity(0.04)).frame(height: 1)
            }

            // Tab content
            Group {
                switch selection {
                case .game:
                    GameCenterView(onEditPlayer: onEditPlayer)
                case .tools:
                    ToolsView()
                case .cards:
                    CardSearchView()
                case .modes:
                    ModesView()
                case .settings:
                    SettingsView()
                }
            }
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}

// MARK: - Game Center

struct GameCenterView: View {
    @EnvironmentObject private var store: GameStore
    let onEditPlayer: (PlayerState) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Match section
                SectionCard(title: "Match", subtitle: "Turn \(store.state.turnNumber)") {
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            MetricPill(title: "Game", value: store.formattedDuration(store.gameElapsed()))
                            MetricPill(title: "Turn", value: store.formattedDuration(store.currentTurnElapsed()))
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }
                        HStack(spacing: 8) {
                            Button("Pass Turn") {
                                store.advanceTurn()
                            }
                            .buttonStyle(ArcaneButtonStyle())

                            Button(store.state.chessClock.isRunning ? "Pause Clock" : "Resume Clock") {
                                store.toggleChessClock()
                            }
                            .buttonStyle(GhostButtonStyle())
                        }
                    }
                }

                // Players section
                SectionCard(title: "Players", subtitle: "\(store.state.players.count) players") {
                    VStack(spacing: 6) {
                        Stepper("Players: \(store.state.players.count)", value: Binding(
                            get: { store.state.players.count },
                            set: { store.setPlayerCount($0) }
                        ), in: 2...10)
                        .foregroundStyle(Arcane.mist)
                        .padding(.bottom, 4)

                        ForEach(store.state.players) { player in
                            Button {
                                onEditPlayer(player)
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(store.state.activePlayerID == player.id ? Arcane.violet : Color.white.opacity(0.15))
                                        .frame(width: 8, height: 8)
                                        .shadow(color: store.state.activePlayerID == player.id ? Arcane.violet.opacity(0.4) : .clear, radius: 4)
                                    Text(player.name)
                                        .foregroundStyle(Arcane.cream.opacity(store.state.activePlayerID == player.id ? 1 : 0.6))
                                    Spacer()
                                    Text("\(player.life)")
                                        .font(.georgia(15))
                                        .monospacedDigit()
                                        .foregroundStyle(Arcane.cream)
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(store.state.activePlayerID == player.id ? Arcane.violet.opacity(0.08) : Color.white.opacity(0.02))
                                        .stroke(store.state.activePlayerID == player.id ? Arcane.violet.opacity(0.15) : Color.white.opacity(0.04), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Reset
                Button("New Game", role: .destructive) {
                    store.resetGame()
                }
                .buttonStyle(DestructiveButtonStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(16)
        }
    }
}

// MARK: - Tools

struct ToolsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var dieSides = 20.0
    @State private var quantity = 1.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionCard(title: "Dice & Coin", subtitle: "D4 through D20, high roll, and quick coin flips") {
                    VStack(spacing: 14) {
                        HStack(spacing: 8) {
                            MetricPill(title: "Sides", value: "d\(Int(dieSides))")
                            MetricPill(title: "Qty", value: "\(Int(quantity))")
                        }
                        Slider(value: $dieSides, in: 4...20, step: 2)
                            .tint(Arcane.violet)
                        Slider(value: $quantity, in: 1...6, step: 1)
                            .tint(Arcane.violet)

                        HStack(spacing: 8) {
                            Button("Roll Dice") {
                                store.rollDice(sides: Int(dieSides), quantity: Int(quantity))
                            }
                            .buttonStyle(ArcaneButtonStyle())

                            Button("High Roll") {
                                store.highRoll()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button("Coin Flip") {
                                store.flipCoin()
                            }
                            .buttonStyle(GhostButtonStyle())
                        }
                    }
                }

                SectionCard(title: "Timers", subtitle: "Game stopwatch, current turn, and speed-chess player banks") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            MetricPill(title: "Game", value: store.formattedDuration(store.gameElapsed()))
                            MetricPill(title: "Turn", value: store.formattedDuration(store.currentTurnElapsed()))
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }

                        HStack(spacing: 8) {
                            Button(store.state.gameClock.runningSince == nil ? "Start Game Clock" : "Pause Game Clock") {
                                store.toggleGameClock()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button(store.state.chessClock.isRunning ? "Pause Chess Clock" : "Resume Chess Clock") {
                                store.toggleChessClock()
                            }
                            .buttonStyle(ArcaneButtonStyle())
                        }
                    }
                }

                SectionCard(title: "History", subtitle: "Latest dice rolls, flips, and timer events") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(store.state.toolHistory) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.message)
                                    .foregroundStyle(Arcane.mist)
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(Arcane.faded)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.white.opacity(0.02))
                                    .stroke(Color.white.opacity(0.04), lineWidth: 1)
                            )
                        }
                        if store.state.toolHistory.isEmpty {
                            Text("No rolls yet.")
                                .font(.palatino(13, italic: true))
                                .foregroundStyle(Arcane.faded)
                        }
                    }
                }
            }
            .padding(16)
        }
    }
}

// MARK: - Modes

struct ModesView: View {
    @EnvironmentObject private var store: GameStore
    @State private var loadingKinds = Set<ModeKind>()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(ModeKind.allCases) { kind in
                    let deck = currentDeck(for: kind)

                    SectionCard(title: kind.title, subtitle: kind.subtitle) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Enabled", isOn: Binding(get: {
                                deck.isEnabled
                            }, set: { _ in
                                store.toggleMode(kind)
                            }))
                            .tint(Arcane.violet)
                            .foregroundStyle(Arcane.mist)

                            if let currentCard = deck.currentCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(currentCard.title)
                                        .font(.georgia(14, bold: true))
                                        .foregroundStyle(Arcane.cream)
                                    if !currentCard.subtitle.isEmpty {
                                        Text(currentCard.subtitle)
                                            .foregroundStyle(Arcane.mist)
                                    }
                                    if !currentCard.detail.isEmpty {
                                        Text(currentCard.detail)
                                            .font(.subheadline)
                                            .foregroundStyle(Arcane.cream.opacity(0.7))
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Arcane.dusk)
                                        .stroke(Arcane.violet.opacity(0.2), lineWidth: 1)
                                )
                                .shadow(color: Arcane.violet.opacity(0.08), radius: 6)
                            } else {
                                Text("No card revealed yet.")
                                    .font(.palatino(13, italic: true))
                                    .foregroundStyle(Arcane.faded)
                            }

                            HStack(spacing: 8) {
                                Button(deck.cards.isEmpty && deck.currentCard == nil ? "Load Deck" : "Draw") {
                                    Task { await loadOrDraw(kind) }
                                }
                                .buttonStyle(ArcaneButtonStyle())

                                Button("Reshuffle") {
                                    store.reshuffleMode(kind)
                                }
                                .buttonStyle(GhostButtonStyle())
                            }

                            Text("Deck \(deck.cards.count) · Discard \(deck.discard.count)")
                                .font(.caption)
                                .foregroundStyle(Arcane.faded)
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    private func currentDeck(for kind: ModeKind) -> ModeDeck {
        switch kind {
        case .planechase: return store.state.modes.planechase
        case .archenemy: return store.state.modes.archenemy
        case .bounty: return store.state.modes.bounty
        }
    }

    private func loadOrDraw(_ kind: ModeKind) async {
        let deck = currentDeck(for: kind)
        if deck.cards.isEmpty && deck.currentCard == nil && !loadingKinds.contains(kind) {
            loadingKinds.insert(kind)
            await loadDeck(kind)
            loadingKinds.remove(kind)
        }
        store.drawModeCard(kind)
    }

    private func loadDeck(_ kind: ModeKind) async {
        do {
            switch kind {
            case .planechase:
                let cards = try await ScryfallService.shared.searchCards(query: "(type:plane OR type:phenomenon) game:paper")
                let modeCards = cards.map {
                    ModeCard(title: $0.name, subtitle: $0.typeLine, detail: $0.oracleText ?? "", imageURL: $0.displayImageURL)
                }
                store.updateModeDeck(kind, cards: modeCards)
            case .archenemy:
                let cards = try await ScryfallService.shared.searchCards(query: "type:scheme game:paper")
                let modeCards = cards.map {
                    ModeCard(title: $0.name, subtitle: $0.typeLine, detail: $0.oracleText ?? "", imageURL: $0.displayImageURL)
                }
                store.updateModeDeck(kind, cards: modeCards)
            case .bounty:
                let cards = await loadBounties()
                store.replaceBountyDeck(with: cards)
            }
        } catch {
            if kind == .bounty {
                store.replaceBountyDeck(with: ModeCard.bountyNames.map {
                    ModeCard(title: $0, subtitle: "Bounty minigame", detail: "Reveal starting on turn three. Only the active player can claim a bounty reward, and rewards grow when bounties go unclaimed.")
                })
            }
        }
    }

    private func loadBounties() async -> [ModeCard] {
        var cards: [ModeCard] = []
        for name in ModeCard.bountyNames {
            if let card = try? await ScryfallService.shared.namedCard(exact: name) {
                cards.append(ModeCard(title: card.name, subtitle: card.typeLine, detail: card.oracleText ?? "Reveal this bounty and claim it when its condition is met on your turn.", imageURL: card.displayImageURL))
            } else {
                cards.append(ModeCard(title: name, subtitle: "Bounty minigame", detail: "Reveal this bounty and claim it when its condition is met on your turn."))
            }
        }
        return cards
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var startingLife: Double = 40
    @State private var defaultPlayers: Double = 4
    @State private var defaultChessMinutes: Double = 20

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SectionCard(title: "Defaults", subtitle: "Configure new game settings") {
                    VStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Starting life")
                                    .foregroundStyle(Arcane.mist)
                                Spacer()
                                Text("\(Int(startingLife))")
                                    .font(.georgia(15))
                                    .foregroundStyle(Arcane.cream)
                            }
                            Slider(value: $startingLife, in: 20...60, step: 5)
                                .tint(Arcane.violet)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Default players")
                                    .foregroundStyle(Arcane.mist)
                                Spacer()
                                Text("\(Int(defaultPlayers))")
                                    .font(.georgia(15))
                                    .foregroundStyle(Arcane.cream)
                            }
                            Slider(value: $defaultPlayers, in: 2...10, step: 1)
                                .tint(Arcane.violet)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Chess clock minutes")
                                    .foregroundStyle(Arcane.mist)
                                Spacer()
                                Text("\(Int(defaultChessMinutes))")
                                    .font(.georgia(15))
                                    .foregroundStyle(Arcane.cream)
                            }
                            Slider(value: $defaultChessMinutes, in: 5...60, step: 1)
                                .tint(Arcane.violet)
                        }
                    }
                }

                SectionCard(title: "Actions", subtitle: "Apply or reset") {
                    VStack(spacing: 10) {
                        Button("Apply Defaults") {
                            store.setStartingLife(Int(startingLife))
                            store.state.settings.defaultPlayerCount = Int(defaultPlayers)
                            store.setChessMinutes(defaultChessMinutes)
                        }
                        .buttonStyle(ArcaneButtonStyle())
                        .frame(maxWidth: .infinity)

                        Button("New Game") {
                            store.resetGame()
                        }
                        .buttonStyle(DestructiveButtonStyle())
                        .frame(maxWidth: .infinity)
                    }
                }

                SectionCard(title: "Feature Set", subtitle: "Included capabilities") {
                    Text("Life totals, commander damage, partner commanders, poison and custom counters, dice and coin tools, Scryfall card search, Planechase, Archenemy, Bounty, a game stopwatch, turn tracker, and a speed-chess style player timer.")
                        .font(.palatino(13, italic: true))
                        .foregroundStyle(Arcane.faded)
                }
            }
            .padding(16)
        }
        .task {
            startingLife = Double(store.state.settings.startingLife)
            defaultPlayers = Double(store.state.settings.defaultPlayerCount)
            defaultChessMinutes = store.state.settings.defaultChessMinutes
        }
    }
}

// MARK: - Player Detail Sheet

struct PlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID

    @State private var name = ""
    @State private var primaryCommander = ""
    @State private var partnerCommander = ""
    @State private var victoryMessage = ""
    @State private var defeatMessage = ""
    @State private var customCounterName = ""
    @State private var selectedTheme: PlayerTheme = PlayerTheme.presets.first!
    @State private var pickerItem: PhotosPickerItem?

    private var player: PlayerState? {
        store.state.players.first(where: { $0.id == playerID })
    }

    var body: some View {
        NavigationStack {
            if let player {
                ScrollView {
                    VStack(spacing: 14) {
                        // Profile
                        SectionCard(title: "Profile", subtitle: "Player identity") {
                            VStack(spacing: 10) {
                                arcaneTextField("Player name", text: $name)
                                arcaneTextField("Commander", text: $primaryCommander)
                                arcaneTextField("Partner commander", text: $partnerCommander)
                                arcaneTextField("Victory message", text: $victoryMessage)
                                arcaneTextField("Defeat message", text: $defeatMessage)
                            }
                        }

                        // Appearance
                        SectionCard(title: "Appearance", subtitle: "Theme and background") {
                            VStack(alignment: .leading, spacing: 12) {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(PlayerTheme.presets, id: \.self) { theme in
                                            Button {
                                                selectedTheme = theme
                                            } label: {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(
                                                        LinearGradient(
                                                            colors: [Color(hex: theme.primaryHex), Color(hex: theme.secondaryHex)],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .frame(width: 52, height: 52)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                            .stroke(selectedTheme == theme ? Arcane.relicGold.opacity(0.4) : .clear, lineWidth: 2)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }

                                PhotosPicker(selection: $pickerItem, matching: .images) {
                                    Label("Choose background image", systemImage: "photo.on.rectangle")
                                        .foregroundStyle(Arcane.lavender)
                                }
                            }
                        }

                        // Counters
                        SectionCard(title: "Counters", subtitle: "Track game counters") {
                            VStack(spacing: 8) {
                                ForEach(player.counters) { counter in
                                    HStack {
                                        Text(counter.name)
                                            .foregroundStyle(Arcane.mist)
                                        Spacer()
                                        Stepper("\(counter.value)", value: binding(for: counter), in: 0...999)
                                            .labelsHidden()
                                        Button(role: .destructive) {
                                            store.removeCounter(for: playerID, counterID: counter.id)
                                        } label: {
                                            Image(systemName: counter.isBuiltIn ? "arrow.counterclockwise" : "trash")
                                                .foregroundStyle(Arcane.bloodRose.opacity(0.7))
                                        }
                                    }
                                }

                                HStack {
                                    TextField("Custom counter", text: $customCounterName)
                                        .foregroundStyle(Arcane.cream)
                                    Button("Add") {
                                        store.addCustomCounter(for: playerID, name: customCounterName)
                                        customCounterName = ""
                                    }
                                    .buttonStyle(ArcaneButtonStyle())
                                }
                            }
                        }

                        // Commander Damage
                        SectionCard(title: "Commander Damage", subtitle: "Incoming damage") {
                            CommanderDamageEditor(playerID: playerID)
                        }
                    }
                    .padding(16)
                }
                .background(Arcane.voidToObsidian.ignoresSafeArea())
                .navigationTitle(player.name)
                .toolbarColorScheme(.dark, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                            .foregroundStyle(Arcane.faded)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            save()
                            dismiss()
                        }
                        .foregroundStyle(Arcane.lavender)
                    }
                }
                .task { load(player) }
                .onChange(of: pickerItem) { _, newValue in
                    guard let newValue else { return }
                    Task {
                        if let data = try? await newValue.loadTransferable(type: Data.self) {
                            selectedTheme.imageData = data
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func arcaneTextField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .foregroundStyle(Arcane.cream)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.03))
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
    }

    private func binding(for counter: CounterValue) -> Binding<Int> {
        Binding {
            player?.counters.first(where: { $0.id == counter.id })?.value ?? counter.value
        } set: { newValue in
            store.setCounter(for: playerID, counterID: counter.id, value: newValue)
        }
    }

    private func load(_ player: PlayerState) {
        name = player.name
        primaryCommander = player.primaryCommanderName
        partnerCommander = player.partnerCommanderName
        victoryMessage = player.victoryMessage
        defeatMessage = player.defeatMessage
        selectedTheme = player.theme
    }

    private func save() {
        store.renamePlayer(playerID, to: name)
        store.setCommanderNames(for: playerID, primary: primaryCommander, partner: partnerCommander)
        store.setMessages(for: playerID, victory: victoryMessage, defeat: defeatMessage)
        store.setTheme(for: playerID, theme: selectedTheme)
    }
}

// MARK: - Commander Damage Editor

struct CommanderDamageEditor: View {
    @EnvironmentObject private var store: GameStore
    let playerID: UUID

    var body: some View {
        let attackers = store.state.players.filter { $0.id != playerID }

        VStack(alignment: .leading, spacing: 14) {
            ForEach(attackers) { attacker in
                VStack(alignment: .leading, spacing: 10) {
                    Text(attacker.name)
                        .font(.georgia(14, bold: true))
                        .foregroundStyle(Arcane.cream)
                    ForEach(CommanderSlot.allCases) { slot in
                        HStack {
                            Text(slot.title)
                                .foregroundStyle(Arcane.mist)
                            Spacer()
                            Stepper("\(currentValue(from: attacker.id, slot: slot))", value: binding(attackerID: attacker.id, slot: slot), in: 0...99)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Button("Reset Commander Damage") {
                store.resetCommanderDamage(for: playerID)
            }
            .buttonStyle(DestructiveButtonStyle())
        }
    }

    private func currentValue(from attackerID: UUID, slot: CommanderSlot) -> Int {
        guard let player = store.state.players.first(where: { $0.id == playerID }) else { return 0 }
        return player.incomingCommanderDamage.first(where: { $0.sourcePlayerID == attackerID && $0.slot == slot })?.amount ?? 0
    }

    private func binding(attackerID: UUID, slot: CommanderSlot) -> Binding<Int> {
        Binding {
            currentValue(from: attackerID, slot: slot)
        } set: { newValue in
            store.setCommanderDamage(targetID: playerID, sourceID: attackerID, slot: slot, amount: newValue)
        }
    }
}

// MARK: - Manual Life Sheet

struct ManualLifeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID
    @State private var value = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Life display
                Text(value.isEmpty ? "0" : value)
                    .font(.georgia(42, bold: true))
                    .foregroundStyle(Arcane.cream)
                    .shadow(color: Arcane.violet.opacity(0.3), radius: 20)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Arcane.obsidian)
                            .stroke(Arcane.relicGold.opacity(0.1), lineWidth: 1)
                    )

                // Numpad
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "⌫", "Set"], id: \.self) { token in
                        Button {
                            handleKey(token)
                        } label: {
                            Text(token)
                                .font(token == "Set" ? .headline.weight(.bold) : .title3.weight(.semibold))
                                .foregroundStyle(token == "Set" ? Arcane.lavender : Arcane.cream.opacity(0.7))
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(token == "Set" ? Arcane.violet.opacity(0.2) : Color.white.opacity(0.04))
                                        .stroke(token == "Set" ? Arcane.violet.opacity(0.3) : Color.white.opacity(0.08), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()
            }
            .padding()
            .background(Arcane.voidToObsidian.ignoresSafeArea())
            .navigationTitle("Manual Life")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(Arcane.faded)
                }
            }
            .task {
                if let player = store.state.players.first(where: { $0.id == playerID }) {
                    value = String(player.life)
                }
            }
        }
    }

    private func handleKey(_ token: String) {
        switch token {
        case "⌫":
            if !value.isEmpty { value.removeLast() }
        case "Set":
            if let life = Int(value) {
                store.setLife(for: playerID, to: life)
                dismiss()
            }
        default:
            if value.count < 4 { value.append(token) }
        }
    }
}
```

- [ ] **Step 2: Slim ContentView.swift to entry point only**

Replace the entire contents of `ContentView.swift` with:

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        BattlefieldScreen()
    }
}
```

- [ ] **Step 3: Build to verify**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`

Expected: BUILD SUCCEEDED. If there are compile errors, they will likely be about access levels (types that were `private` need to be visible across files — the new files use `internal` by default). Fix any remaining errors.

- [ ] **Step 4: Commit**

```bash
cd /Users/solomon/code/commanderTimer
git add CommanderTimer/CommandCenterViews.swift CommanderTimer/ContentView.swift
git commit -m "feat: extract command center views with arcane styling, slim ContentView to entry point"
```

---

### Task 7: Final Build Verification and Cleanup

**Files:**
- Possibly modify: any file with residual issues

- [ ] **Step 1: Full clean build**

Run: `cd /Users/solomon/code/commanderTimer && xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' clean build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED with 0 errors.

- [ ] **Step 2: Verify file structure**

Run: `ls -la /Users/solomon/code/commanderTimer/CommanderTimer/*.swift`

Expected files:
- `ArcaneTheme.swift`
- `BattlefieldViews.swift`
- `CardViews.swift`
- `CommandCenterViews.swift`
- `CommanderTimerApp.swift`
- `ContentView.swift`
- `GameStore.swift`
- `Models.swift`
- `ScryfallService.swift`
- `SharedComponents.swift`

- [ ] **Step 3: Verify ContentView.swift is minimal**

Run: `wc -l /Users/solomon/code/commanderTimer/CommanderTimer/ContentView.swift`

Expected: ~7 lines (just the import + struct).

- [ ] **Step 4: Fix any remaining issues**

If any warnings or errors appeared in step 1, fix them now. Common issues:
- Unused imports (remove `PhotosUI` from files that don't use it)
- Access level mismatches
- Missing type references

- [ ] **Step 5: Commit any cleanup**

```bash
cd /Users/solomon/code/commanderTimer
git add -A
git commit -m "chore: final build cleanup after arcane UI decomposition"
```
