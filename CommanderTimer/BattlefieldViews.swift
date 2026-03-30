import SwiftUI

// MARK: - TableEdge

enum TableEdge {
    case top
    case bottom
    case left
    case right

    var rotation: Double {
        switch self {
        case .top:    return 180
        case .bottom: return 0
        case .left:   return 90
        case .right:  return -90
        }
    }
}

// MARK: - BattlefieldScreen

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

// MARK: - BattlefieldBoard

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

// MARK: - BattlefieldTile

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
                tileBackground

                // Inner radial glow overlay
                RadialGradient(
                    colors: [Color.white.opacity(0.08), Color.clear],
                    center: UnitPoint(x: 0.4, y: 0.3),
                    startRadius: 0,
                    endRadius: geometry.size.width * 0.6
                )

                RotatedLifeFace(
                    player: player,
                    edge: edge,
                    onManualLife: onManualLife
                )
                .padding(geometry.size.width * 0.08)

                VStack {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.name)
                                .font(Font.georgia(14, bold: true))
                                .foregroundStyle(Arcane.cream)
                                .lineLimit(1)
                            Text(clockString)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(Arcane.faded)
                        }
                        Spacer()
                        if isActive {
                            Text("LIVE")
                                .font(.caption2.weight(.black))
                                .foregroundStyle(Arcane.lavender)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(Arcane.violet.opacity(0.25), in: Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(Arcane.violet.opacity(0.5), lineWidth: 1)
                                )
                        }
                    }
                    .padding(16)

                    Spacer()

                    if !nonZeroCounters.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(nonZeroCounters) { counter in
                                SmallCounterBadge(counter: counter)
                            }
                            Spacer()
                        }
                        .padding(16)
                    }
                }

                if player.isEliminated {
                    Arcane.void.opacity(0.75)
                    RadialGradient(colors: [Arcane.bloodRose.opacity(0.1), .clear], center: .center, startRadius: 0, endRadius: 150)
                    VStack(spacing: 6) {
                        Text("DEFEATED")
                            .font(Font.georgia(22, bold: true))
                            .tracking(2)
                            .foregroundStyle(Arcane.bloodRose)
                            .shadow(color: Arcane.bloodRose.opacity(0.6), radius: 12)
                        Text(player.defeatMessage)
                            .font(.palatino(13, italic: true))
                            .foregroundStyle(Color(hex: "#C8B4DC").opacity(0.5))
                    }
                    .padding(20)
                    .multilineTextAlignment(.center)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        isActive ? Arcane.violet.opacity(0.85) : Arcane.relicGold.opacity(0.12),
                        lineWidth: isActive ? 2 : 1
                    )
            )
            .shadow(color: isActive ? Arcane.violet.opacity(0.3) : .clear, radius: 12)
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
                    colors: [Color.black.opacity(0.4), Color(hex: player.theme.primaryHex).opacity(0.5)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            LinearGradient(
                colors: [
                    Color(hex: player.theme.secondaryHex).opacity(0.8),
                    Color(hex: player.theme.primaryHex).opacity(0.9)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(Arcane.void.opacity(0.45))
        }
    }
}

// MARK: - RotatedLifeFace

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
                    .font(Font.georgia(96, bold: true))
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .foregroundStyle(Arcane.cream)
                    .shadow(color: Arcane.violet.opacity(0.6), radius: 16)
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

// MARK: - LifeAdjustButton

struct LifeAdjustButton: View {
    let symbol: String
    let action: () -> Void
    let onLongPress: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .black))
                .foregroundStyle(Color.white.opacity(0.5))
                .frame(width: 44, height: 44)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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

// MARK: - CenterHub

struct CenterHub: View {
    let activePlayerName: String
    let isClockRunning: Bool
    let onOpenMenu: () -> Void
    let onPassTurn: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            // Scrying orb button
            Button(action: onOpenMenu) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Arcane.amethyst, Arcane.void],
                                center: .center,
                                startRadius: 4,
                                endRadius: 36
                            )
                        )
                        .frame(width: 72, height: 72)
                        .overlay(
                            Circle()
                                .stroke(Arcane.relicGold.opacity(0.3), lineWidth: 2)
                        )
                        .shadow(color: Arcane.violet.opacity(0.5), radius: 14)

                    VStack(spacing: 5) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 20, weight: .bold))
                        Text(isClockRunning ? "Clock On" : "Paused")
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(Arcane.relicGold.opacity(0.7))
                }
            }
            .buttonStyle(.plain)

            // Pass Turn capsule
            Button(action: onPassTurn) {
                Text("Pass Turn")
                    .font(.caption.weight(.black))
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Arcane.violet.opacity(0.3), in: Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Arcane.violet.opacity(0.5), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            // Active player label
            Text(activePlayerName)
                .font(Font.palatino(13, italic: true))
                .foregroundStyle(Arcane.lavender)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Arcane.obsidian.opacity(0.85), in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(Arcane.relicGold.opacity(0.25), lineWidth: 1)
                )
        }
        .shadow(color: Arcane.void.opacity(0.6), radius: 14, y: 10)
    }
}
