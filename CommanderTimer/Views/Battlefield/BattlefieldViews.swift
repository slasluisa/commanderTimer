import SwiftUI

// MARK: - TableEdge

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

// MARK: - BattlefieldScreen

struct BattlefieldScreen: View {
    @EnvironmentObject private var store: GameStore
    @AppStorage("battlefieldOnboardingDismissed") private var onboardingDismissed = false
    @State private var selectedPlayer: PlayerState?
    @State private var manualLifePlayer: PlayerState?
    @State private var showingCommandCenter = false
    @State private var commandCenterTab: CommandCenterTab = .game
    @State private var showingNewGameSheet = false
    @State private var commanderDamageTrackerID: PlayerID?
    @State private var didApplyUITestLaunchOverrides = false

    private var shouldDockCenterHub: Bool {
        store.state.players.count > 4
    }

    private var shouldShowOnboarding: Bool {
        onboardingDismissed == false && ProcessInfo.processInfo.environment["COMMANDER_TIMER_SKIP_ONBOARDING"] != "1"
    }

    private var shouldOpenCommandCenterOnLaunch: Bool {
        ProcessInfo.processInfo.environment["COMMANDER_TIMER_UI_TEST_OPEN_COMMAND_CENTER"] == "1"
    }

    private var shouldStartGameOnLaunch: Bool {
        ProcessInfo.processInfo.environment["COMMANDER_TIMER_UI_TEST_START_GAME"] == "1"
    }

    private var uiTestCommandCenterTab: CommandCenterTab? {
        guard let rawValue = ProcessInfo.processInfo.environment["COMMANDER_TIMER_UI_TEST_COMMAND_CENTER_TAB"] else {
            return nil
        }

        switch rawValue.lowercased() {
        case "game": return .game
        case "log": return .log
        case "tools": return .tools
        case "cards": return .cards
        case "modes": return .modes
        case "history": return .history
        case "settings": return .settings
        default: return nil
        }
    }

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
                        onStartGame: { store.startGame() },
                        onTakePriority: { player in
                            store.takePriority(playerID: player.id)
                        },
                        onReleasePriority: { store.releasePriority() },
                        commanderDamageTrackerID: commanderDamageTrackerID,
                        onCommanderDamage: { player in
                            commanderDamageTrackerID = player.id
                        },
                        onDismissCommanderDamage: {
                            commanderDamageTrackerID = nil
                        },
                        ghostSeatIndex: store.state.ghostSeatIndex
                    )
                    .ignoresSafeArea()

                    if shouldDockCenterHub {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                CenterHub(
                                    onOpenMenu: { showingCommandCenter = true },
                                    onNewGame: { showingNewGameSheet = true }
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 20)
                    } else {
                        CenterHub(
                            onOpenMenu: { showingCommandCenter = true },
                            onNewGame: { showingNewGameSheet = true }
                        )
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    }
                }
            }
        }
        .sheet(item: $selectedPlayer) { player in
            PlayerDetailSheet(playerID: player.id)
                .presentationDetents(UXSheetDetents.playerDetail)
        }
        .sheet(item: $manualLifePlayer) { player in
            ManualLifeSheet(playerID: player.id)
                .presentationDetents(UXSheetDetents.manualLife)
        }
        .fullScreenCover(isPresented: $showingCommandCenter) {
            CommandCenterSheet(selection: $commandCenterTab) { player in
                showingCommandCenter = false
                selectedPlayer = player
            }
        }
        .sheet(isPresented: $showingNewGameSheet) {
            NewGameSheet()
        }
        .alert(
            UXCopy.recoveredSavedData,
            isPresented: Binding(
                get: { !store.persistenceRecoveryMessages.isEmpty },
                set: { newValue in
                    if !newValue {
                        store.clearPersistenceRecoveryMessages()
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                store.clearPersistenceRecoveryMessages()
            }
        } message: {
            Text(store.persistenceRecoveryMessages.joined(separator: "\n"))
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
            store.rollDice(sides: 20, quantity: 1)
        }
        .overlay {
            if shouldShowOnboarding {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()

                WelcomeOverlay {
                    onboardingDismissed = true
                }
                .padding(20)
            }
        }
        .onAppear {
            guard didApplyUITestLaunchOverrides == false else { return }
            didApplyUITestLaunchOverrides = true
            let shouldStartGameOnLaunch = shouldStartGameOnLaunch
            let shouldOpenCommandCenterOnLaunch = shouldOpenCommandCenterOnLaunch
            let uiTestCommandCenterTab = uiTestCommandCenterTab
            DispatchQueue.main.async {
                LaunchPerformanceTracker.shared.recordInteractiveBattlefieldIfNeeded()
                if shouldStartGameOnLaunch {
                    store.startGame()
                }
                if let uiTestCommandCenterTab {
                    commandCenterTab = uiTestCommandCenterTab
                }
                if shouldOpenCommandCenterOnLaunch {
                    showingCommandCenter = true
                }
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
    let onTakePriority: (PlayerState) -> Void
    let onReleasePriority: () -> Void
    var commanderDamageTrackerID: PlayerID?
    let onCommanderDamage: (PlayerState) -> Void
    let onDismissCommanderDamage: () -> Void
    var ghostSeatIndex: Int?

    private let divider: CGFloat = 4

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            Group {
                switch players.count {
                case 2:
                    if size.width > size.height {
                        HStack(spacing: divider) {
                            tile(for: 0, edge: .left, size: size)
                            tile(for: 1, edge: .right, size: size)
                        }
                    } else {
                        VStack(spacing: divider) {
                            tile(for: 0, edge: .top, size: size)
                            tile(for: 1, edge: .bottom, size: size)
                        }
                    }
                case 3:
                    ghostAwareFourGrid(size: size)
                case 4:
                    VStack(spacing: divider) {
                        HStack(spacing: divider) {
                            tile(for: 0, edge: .top, size: size)
                            tile(for: 1, edge: .top, size: size)
                        }
                        HStack(spacing: divider) {
                            tile(for: 3, edge: .bottom, size: size)
                            tile(for: 2, edge: .bottom, size: size)
                        }
                    }
                default:
                    let columns = gridColumnCount(for: size)
                    let rows = CGFloat((players.count + columns - 1) / columns)
                    let minTileHeight = max(180, (size.height - ((rows + 1) * divider) - 8) / rows)

                    ScrollView {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: divider), count: columns),
                            spacing: divider
                        ) {
                            ForEach(Array(players.enumerated()), id: \.element.id) { index, _ in
                                tile(for: index, edge: .bottom, size: size)
                                    .frame(minHeight: minTileHeight)
                            }
                        }
                        .padding(4)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tile(for index: Int, edge: TableEdge, size: CGSize) -> some View {
        let player = players[index]
        BattlefieldTile(
            player: player,
            edge: edge,
            onEdit: { onEdit(player) },
            onManualLife: { onManualLife(player) },
            onPassTurn: onPassTurn,
            onStartGame: onStartGame,
            onTakePriority: { onTakePriority(player) },
            onReleasePriority: onReleasePriority,
            commanderDamageTrackerID: commanderDamageTrackerID,
            requestingEdge: requestingEdge(for: size),
            onCommanderDamage: { onCommanderDamage(player) },
            onDismissCommanderDamage: onDismissCommanderDamage
        )
    }

    private func requestingEdge(for size: CGSize) -> TableEdge? {
        guard let trackerID = commanderDamageTrackerID,
              let trackerIndex = players.firstIndex(where: { $0.id == trackerID }) else {
            return nil
        }
        return edgeForPlayer(at: trackerIndex, size: size)
    }

    private func edgeForPlayer(at index: Int, size: CGSize? = nil) -> TableEdge {
        let isLandscape = (size?.width ?? 0) > (size?.height ?? 0)
        switch players.count {
        case 2:
            if isLandscape {
                return index == 0 ? .left : .right
            }
            return index == 0 ? .top : .bottom
        case 3:
            let ghost = ghostSeatIndex ?? 0
            let slots = ghostSlotMapping(ghostIndex: ghost)
            if let gridPos = slots.firstIndex(where: { $0 == index }) {
                return gridPos < 2 ? .top : .bottom
            }
            return .bottom
        case 4:
            return index < 2 ? .top : .bottom
        default:
            return .bottom
        }
    }

    private func gridColumnCount(for size: CGSize) -> Int {
        if size.width >= 1180 {
            return 4
        }
        if size.width >= 800 || size.width > size.height {
            return 3
        }
        return 2
    }

    // MARK: - 3-Player Ghost Layout

    /// Renders a 2x2 grid with 3 real player tiles and 1 ghost (black) tile.
    /// The ghost tile occupies the slot at `ghostSeatIndex` (0-3).
    /// Grid positions: 0=top-left, 1=top-right, 2=bottom-right, 3=bottom-left.
    @ViewBuilder
    private func ghostAwareFourGrid(size: CGSize) -> some View {
        let ghost = ghostSeatIndex ?? 0
        let slots = ghostSlotMapping(ghostIndex: ghost)

        VStack(spacing: divider) {
            HStack(spacing: divider) {
                slotView(slots[0], edge: .top, size: size)
                slotView(slots[1], edge: .top, size: size)
            }
            HStack(spacing: divider) {
                slotView(slots[3], edge: .bottom, size: size)
                slotView(slots[2], edge: .bottom, size: size)
            }
        }
    }

    /// Maps grid positions 0-3 to either a player index or nil (ghost).
    private func ghostSlotMapping(ghostIndex: Int) -> [Int?] {
        var slots: [Int?] = Array(repeating: nil, count: 4)
        var playerIndex = 0
        for gridPos in 0..<4 {
            if gridPos == ghostIndex {
                slots[gridPos] = nil
            } else {
                slots[gridPos] = playerIndex
                playerIndex += 1
            }
        }
        return slots
    }

    @ViewBuilder
    private func slotView(_ playerIndex: Int?, edge: TableEdge, size: CGSize) -> some View {
        if let playerIndex {
            tile(for: playerIndex, edge: edge, size: size)
        } else {
            GhostTile()
        }
    }
}

// MARK: - GhostTile

struct GhostTile: View {
    var body: some View {
        ZStack {
            Color.black
            Arcane.void.opacity(0.6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.04), lineWidth: 1)
        )
    }
}
