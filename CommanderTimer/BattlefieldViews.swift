import SwiftUI

// MARK: - TableEdge

enum TableEdge {
    case top, bottom, left, right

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
                        onManualLife: { manualLifePlayer = $0 },
                        onPassTurn: { store.advanceTurn() },
                        onStartGame: { store.startGame() }
                    )
                    .ignoresSafeArea()

                    // Small menu orb in center
                    CenterHub(onOpenMenu: { showingCommandCenter = true })
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                }
            }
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
    let onPassTurn: () -> Void
    let onStartGame: () -> Void

    private let divider: CGFloat = 4

    var body: some View {
        Group {
            switch players.count {
            case 2:
                VStack(spacing: divider) {
                    tile(for: 0, edge: .top)
                    tile(for: 1, edge: .bottom)
                }
            case 3:
                VStack(spacing: divider) {
                    tile(for: 0, edge: .top)
                    HStack(spacing: divider) {
                        tile(for: 1, edge: .left)
                        tile(for: 2, edge: .right)
                    }
                }
            case 4:
                VStack(spacing: divider) {
                    HStack(spacing: divider) {
                        tile(for: 0, edge: .left)
                        tile(for: 1, edge: .right)
                    }
                    HStack(spacing: divider) {
                        tile(for: 2, edge: .left)
                        tile(for: 3, edge: .right)
                    }
                }
            default:
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: divider) {
                        ForEach(Array(players.enumerated()), id: \.element.id) { index, _ in
                            tile(for: index, edge: .bottom)
                                .frame(minHeight: 220)
                        }
                    }
                    .padding(4)
                }
            }
        }
    }

    @ViewBuilder
    private func tile(for index: Int, edge: TableEdge) -> some View {
        let player = players[index]
        BattlefieldTile(
            player: player,
            edge: edge,
            onEdit: { onEdit(player) },
            onManualLife: { onManualLife(player) },
            onPassTurn: onPassTurn,
            onStartGame: onStartGame
        )
    }
}

// MARK: - BattlefieldTile

struct BattlefieldTile: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let edge: TableEdge
    let onEdit: () -> Void
    let onManualLife: () -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void

    private var nonZeroCounters: [CounterValue] {
        player.counters.filter { $0.value > 0 }.prefix(3).map { $0 }
    }

    private var clockString: String {
        store.formattedDuration(store.remainingClock(for: player.id))
    }

    private var isActive: Bool {
        store.state.activePlayerID == player.id
    }

    private var isGameStarted: Bool {
        store.state.isGameStarted
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                tileBackground

                RadialGradient(
                    colors: [Color.white.opacity(0.08), Color.clear],
                    center: UnitPoint(x: 0.4, y: 0.3),
                    startRadius: 0,
                    endRadius: geometry.size.width * 0.6
                )

                // Life face with horizontal +/- buttons
                RotatedLifeFace(
                    player: player,
                    edge: edge,
                    isActive: isActive,
                    isGameStarted: isGameStarted,
                    onManualLife: onManualLife,
                    onPassTurn: onPassTurn,
                    onStartGame: onStartGame
                )
                .padding(geometry.size.width * 0.06)

                // Header: name + clock + LIVE badge
                VStack {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(player.name)
                                .font(Font.georgia(14, bold: true))
                                .foregroundStyle(Arcane.cream)
                                .lineLimit(1)
                            if isGameStarted {
                                Text(clockString)
                                    .font(.system(size: 10).monospacedDigit())
                                    .foregroundStyle(Arcane.faded)
                            }
                        }
                        Spacer()
                        if isActive && isGameStarted {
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
                        } else if isActive && !isGameStarted {
                            Text("FIRST")
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(Arcane.relicGold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    Arcane.relicGold.opacity(0.15),
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .stroke(Arcane.relicGold.opacity(0.3), lineWidth: 1)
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
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isActive ? Arcane.violet.opacity(0.7) : Arcane.relicGold.opacity(0.08),
                        lineWidth: isActive ? 2 : 0.5
                    )
            )
            .shadow(color: isActive ? Arcane.violet.opacity(0.25) : .clear, radius: 8)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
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
    let isActive: Bool
    let isGameStarted: Bool
    let onManualLife: () -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Spacer()

            // Life total with horizontal +/- buttons
            HStack(spacing: 16) {
                LifeAdjustButton(symbol: "minus") {
                    store.adjustLife(for: player.id, by: -1)
                } onLongPress: {
                    store.adjustLife(for: player.id, by: -10)
                }

                Button(action: onManualLife) {
                    Text("\(player.life)")
                        .font(Font.georgia(80, bold: true))
                        .minimumScaleFactor(0.3)
                        .lineLimit(1)
                        .foregroundStyle(Arcane.cream)
                        .shadow(color: Arcane.violet.opacity(0.5), radius: 16)
                        .contentTransition(.numericText())
                }
                .buttonStyle(.plain)

                LifeAdjustButton(symbol: "plus") {
                    store.adjustLife(for: player.id, by: 1)
                } onLongPress: {
                    store.adjustLife(for: player.id, by: 10)
                }
            }

            // Action button: Start Game or Pass Turn (only on active player's tile)
            if isActive {
                if !isGameStarted {
                    Button(action: onStartGame) {
                        Text("Start Game")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(Arcane.void)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                LinearGradient(
                                    colors: [Arcane.relicGold, Arcane.relicGold.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: Capsule()
                            )
                            .shadow(color: Arcane.relicGold.opacity(0.3), radius: 8)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: onPassTurn) {
                        Text("Pass Turn")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Arcane.lavender)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Arcane.violet.opacity(0.25),
                                in: Capsule()
                            )
                            .overlay(Capsule().stroke(Arcane.violet.opacity(0.4), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()
        }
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
                .font(.system(size: 22, weight: .bold))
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

// MARK: - CenterHub (small menu orb only)

struct CenterHub: View {
    let onOpenMenu: () -> Void

    var body: some View {
        Button(action: onOpenMenu) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Arcane.amethyst, Arcane.void],
                            center: UnitPoint(x: 0.35, y: 0.35),
                            startRadius: 0,
                            endRadius: 22
                        )
                    )
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle()
                            .stroke(Arcane.relicGold.opacity(0.3), lineWidth: 1.5)
                    )
                    .shadow(color: Arcane.violet.opacity(0.3), radius: 10)

                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Arcane.relicGold.opacity(0.7))
            }
        }
        .buttonStyle(.plain)
    }
}
