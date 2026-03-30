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
    @State private var showingNewGameConfirm = false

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
                    CenterHub(
                        onOpenMenu: { showingCommandCenter = true },
                        onNewGame: { showingNewGameConfirm = true }
                    )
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
        .alert("New Game", isPresented: $showingNewGameConfirm) {
            Button("New Game", role: .destructive) {
                store.resetGame()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Start a new game? Current game will be lost.")
        }
        .alert("Recovered Saved Data", isPresented: Binding(
            get: { !store.persistenceRecoveryMessages.isEmpty },
            set: { newValue in
                if !newValue {
                    store.persistenceRecoveryMessages.removeAll()
                }
            }
        )) {
            Button("OK", role: .cancel) {
                store.persistenceRecoveryMessages.removeAll()
            }
        } message: {
            Text(store.persistenceRecoveryMessages.joined(separator: "\n"))
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
            store.rollDice(sides: 20, quantity: 1)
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
                        tile(for: 0, edge: .top)
                        tile(for: 1, edge: .top)
                    }
                    HStack(spacing: divider) {
                        tile(for: 3, edge: .bottom)
                        tile(for: 2, edge: .bottom)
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
    @State private var activePulse = false
    @State private var clockPulse = false
    @State private var lifeFlash = false
    @State private var previousLife: Int? = nil
    @State private var lifeDelta: Int = 0
    @State private var showDelta = false
    @State private var defeatedAppear = false

    let player: PlayerState
    let edge: TableEdge
    let onEdit: () -> Void
    let onManualLife: () -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void

    private var nonZeroCounters: [CounterValue] {
        player.counters.filter { $0.value > 0 }.prefix(3).map { $0 }
    }

    private var isActive: Bool {
        store.state.activePlayerID == player.id
    }

    private var isGameStarted: Bool {
        store.state.isGameStarted
    }

    private var isRouletteHighlighted: Bool {
        store.rouletteHighlightID == player.id
    }

    private var isRouletteWinner: Bool {
        store.rouletteFinished && store.rouletteHighlightID == player.id
    }

    private var isRouletteRunning: Bool {
        store.rouletteHighlightID != nil
    }

    private var isClockLow: Bool {
        store.state.chessClock.isEnabled && store.remainingClock(for: player.id) > 0 && store.remainingClock(for: player.id) <= 60
    }

    private var isClockCritical: Bool {
        store.state.chessClock.isEnabled && store.remainingClock(for: player.id) > 0 && store.remainingClock(for: player.id) <= 15
    }

    private var hasTokenBadge: Bool {
        store.state.tokens.monarchID == player.id || store.state.tokens.initiativeID == player.id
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

                // Life delta indicator
                if showDelta {
                    Text(lifeDelta > 0 ? "+\(lifeDelta)" : "\(lifeDelta)")
                        .font(.system(size: 14, weight: .black).monospacedDigit())
                        .foregroundStyle(lifeDelta > 0 ? Arcane.etherBlue : Arcane.bloodRose)
                        .shadow(color: (lifeDelta > 0 ? Arcane.etherBlue : Arcane.bloodRose).opacity(0.5), radius: 8)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.5).combined(with: .opacity),
                            removal: .opacity
                        ))
                        .rotationEffect(.degrees(edge.rotation))
                }

                if !nonZeroCounters.isEmpty || hasTokenBadge {
                    HStack(spacing: 6) {
                        if store.state.tokens.monarchID == player.id {
                            TokenBadge(icon: "crown.fill", label: "Monarch", tint: Arcane.relicGold)
                        }
                        if store.state.tokens.initiativeID == player.id {
                            TokenBadge(icon: "shield.lefthalf.filled", label: "Initiative", tint: Arcane.etherBlue)
                        }
                        ForEach(nonZeroCounters) { counter in
                            SmallCounterBadge(counter: counter)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .rotationEffect(.degrees(edge.rotation))
                }

                // Life flash overlay
                if lifeFlash {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            lifeDelta > 0
                                ? Arcane.etherBlue.opacity(0.08)
                                : Arcane.bloodRose.opacity(0.1)
                        )
                        .allowsHitTesting(false)
                }

                // Clock warning overlay
                if isClockCritical {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Arcane.bloodRose.opacity(clockPulse ? 0.12 : 0.04))
                        .allowsHitTesting(false)
                } else if isClockLow {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Arcane.relicGold.opacity(0.06))
                        .allowsHitTesting(false)
                }

                // Roulette highlight overlay
                if isRouletteHighlighted {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            isRouletteWinner
                                ? Arcane.relicGold.opacity(0.15)
                                : Arcane.violet.opacity(0.1)
                        )
                        .allowsHitTesting(false)

                    if isRouletteWinner {
                        VStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(Arcane.relicGold)
                                .shadow(color: Arcane.relicGold.opacity(0.6), radius: 12)
                        }
                        .rotationEffect(.degrees(edge.rotation))
                        .transition(.scale.combined(with: .opacity))
                    }
                }

                // Eliminated overlay
                if player.isEliminated {
                    Arcane.void.opacity(defeatedAppear ? 0.8 : 0)
                    RadialGradient(
                        colors: [Arcane.bloodRose.opacity(defeatedAppear ? 0.12 : 0), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 150
                    )
                    VStack(spacing: 6) {
                        Image(systemName: "xmark.seal.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(Arcane.bloodRose.opacity(0.6))
                            .shadow(color: Arcane.bloodRose.opacity(0.4), radius: 12)
                        Text("DEFEATED")
                            .font(Font.georgia(22, bold: true))
                            .tracking(3)
                            .foregroundStyle(Arcane.bloodRose)
                            .shadow(color: Arcane.bloodRose.opacity(0.6), radius: 12)
                        Text(player.defeatMessage)
                            .font(.palatino(13, italic: true))
                            .foregroundStyle(Color(hex: "#C8B4DC").opacity(0.5))
                    }
                    .padding(20)
                    .multilineTextAlignment(.center)
                    .scaleEffect(defeatedAppear ? 1 : 0.8)
                    .opacity(defeatedAppear ? 1 : 0)
                    .onAppear {
                        withAnimation(.easeOut(duration: 0.4)) {
                            defeatedAppear = true
                        }
                    }
                    .onDisappear {
                        defeatedAppear = false
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isRouletteWinner
                            ? Arcane.relicGold.opacity(0.9)
                            : isRouletteHighlighted
                                ? Arcane.violet.opacity(0.7)
                                : isClockCritical
                                    ? Arcane.bloodRose.opacity(clockPulse ? 0.9 : 0.4)
                                    : isClockLow
                                        ? Arcane.relicGold.opacity(0.5)
                                        : isActive && !isRouletteRunning
                                            ? Arcane.violet.opacity(activePulse ? 0.8 : 0.4)
                                            : Arcane.relicGold.opacity(0.08),
                        lineWidth: isRouletteWinner ? 3 : isRouletteHighlighted ? 2.5 : isClockCritical ? 2.5 : isClockLow ? 2 : isActive && !isRouletteRunning ? 2.5 : 0.5
                    )
            )
            .shadow(
                color: isRouletteWinner
                    ? Arcane.relicGold.opacity(0.5)
                    : isRouletteHighlighted
                        ? Arcane.violet.opacity(0.3)
                        : isActive && !isRouletteRunning
                            ? Arcane.violet.opacity(activePulse ? 0.35 : 0.15)
                            : .clear,
                radius: isRouletteWinner ? 16 : 12
            )
            .animation(.easeOut(duration: 0.08), value: isRouletteHighlighted)
            .animation(.easeOut(duration: 0.3), value: isRouletteWinner)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .onLongPressGesture(minimumDuration: 0.45, perform: onEdit)
            .onChange(of: isActive) { _, active in
                if active {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                        activePulse = true
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.3)) {
                        activePulse = false
                    }
                }
            }
            .onChange(of: player.life) { oldValue, newValue in
                let delta = newValue - oldValue
                guard delta != 0 else { return }
                lifeDelta = delta
                withAnimation(.easeOut(duration: 0.15)) {
                    lifeFlash = true
                    showDelta = true
                }
                withAnimation(.easeOut(duration: 0.4).delay(0.15)) {
                    lifeFlash = false
                }
                withAnimation(.easeOut(duration: 0.3).delay(1.2)) {
                    showDelta = false
                }
            }
            .onAppear {
                if isActive {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                        activePulse = true
                    }
                }
            }
            .onChange(of: isClockCritical) { _, critical in
                if critical {
                    withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                        clockPulse = true
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.3)) {
                        clockPulse = false
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var tileBackground: some View {
        if let uiImage = ThemeImageStore.shared.uiImage(for: player.theme.imageAssetID) {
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
            ZStack {
                LinearGradient(
                    colors: [
                        Color(hex: player.theme.secondaryHex).opacity(0.8),
                        Color(hex: player.theme.primaryHex).opacity(0.9)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(Arcane.void.opacity(0.45))

                // Subtle inner texture
                RadialGradient(
                    colors: [
                        Color(hex: player.theme.primaryHex).opacity(0.15),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.7, y: 0.8),
                    startRadius: 0,
                    endRadius: 300
                )
            }
        }
    }
}

// MARK: - LiveBadge

struct LiveBadge: View {
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(Arcane.violet)
                .frame(width: 6, height: 6)
                .shadow(color: Arcane.violet.opacity(pulse ? 0.8 : 0.3), radius: pulse ? 6 : 3)
            Text("LIVE")
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(Arcane.lavender)
        }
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
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                pulse = true
            }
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

    private var remainingSeconds: TimeInterval {
        store.remainingClock(for: player.id)
    }

    private var clockString: String {
        store.formattedDuration(remainingSeconds)
    }

    private var isClockLow: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 60
    }

    private var isClockCritical: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 15
    }

    var body: some View {
        VStack(spacing: 4) {
            Spacer()

            // Player name + badge
            HStack(alignment: .center) {
                Text(player.name)
                    .font(Font.georgia(14, bold: true))
                    .foregroundStyle(Arcane.cream)
                    .lineLimit(1)
                if isActive && isGameStarted {
                    LiveBadge()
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

            // Clock timer above life total
            if isGameStarted && store.state.chessClock.isEnabled {
                Text(clockString)
                    .font(Font.georgia(42, bold: true))
                    .minimumScaleFactor(0.3)
                    .lineLimit(1)
                    .monospacedDigit()
                    .foregroundStyle(
                        isClockCritical ? Arcane.bloodRose :
                        isClockLow ? Arcane.relicGold :
                        Arcane.lavender
                    )
                    .shadow(
                        color: isClockCritical ? Arcane.bloodRose.opacity(0.5) :
                               isClockLow ? Arcane.relicGold.opacity(0.4) :
                               Arcane.violet.opacity(0.3),
                        radius: 12
                    )
                    .contentTransition(.numericText())
            }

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
                        .foregroundStyle(
                            player.life <= 0 ? Arcane.bloodRose :
                            player.life <= 5 ? Arcane.relicGold :
                            Arcane.cream
                        )
                        .shadow(color: Arcane.violet.opacity(0.5), radius: 16)
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.25), value: player.life)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("life-total-button-\(player.seat)")
                .accessibilityLabel("\(player.name) life total \(player.life)")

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
                    .accessibilityIdentifier("start-game-button-\(player.seat)")
                } else {
                    Button(action: onPassTurn) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Pass Turn")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundStyle(Arcane.lavender)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            Arcane.violet.opacity(0.25),
                            in: Capsule()
                        )
                        .overlay(Capsule().stroke(Arcane.violet.opacity(0.4), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("pass-turn-button-\(player.seat)")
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
                .frame(width: 48, height: 48)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(symbol == "minus" ? "Decrease life" : "Increase life")
        .accessibilityHint("Long press to change life by ten.")
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                onLongPress()
            }
        )
    }
}

// MARK: - CenterHub (small menu orb only)

struct CenterHub: View {
    @EnvironmentObject private var store: GameStore
    @State private var breathing = false
    @State private var didLongPress = false
    let onOpenMenu: () -> Void
    let onNewGame: () -> Void

    var body: some View {
        ZStack {
            // Outer glow ring
            Circle()
                .fill(Arcane.violet.opacity(breathing ? 0.12 : 0.06))
                .frame(width: 56, height: 56)
                .blur(radius: 4)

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
                        .stroke(
                            LinearGradient(
                                colors: [Arcane.relicGold.opacity(0.5), Arcane.relicGold.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
                .shadow(color: Arcane.violet.opacity(0.3), radius: 10)

            Image(systemName: "sparkle")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Arcane.relicGold.opacity(0.8))
                .shadow(color: Arcane.relicGold.opacity(0.4), radius: 4)
        }
        .contentShape(Circle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Command center")
        .accessibilityHint("Tap to open menu. Long press to start a new game.")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("command-center-button")
        .onTapGesture {
            if !didLongPress {
                onOpenMenu()
            }
            didLongPress = false
        }
        .onLongPressGesture(minimumDuration: 0.5) {
            didLongPress = true
            onNewGame()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .overlay(alignment: .bottom) {
            if store.canUndo {
                Button {
                    store.undo()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 10, weight: .bold))
                        Text("Undo")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Arcane.obsidian.opacity(0.9), in: Capsule())
                    .overlay(Capsule().stroke(Arcane.violet.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("undo-button")
                .transition(.scale.combined(with: .opacity))
                .offset(y: 36)
            }
        }
        .animation(.easeOut(duration: 0.2), value: store.canUndo)
    }
}
