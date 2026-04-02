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
    @State private var showingNewGameConfirm = false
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
                        }
                    )
                    .ignoresSafeArea()

                    if shouldDockCenterHub {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                CenterHub(
                                    onOpenMenu: { showingCommandCenter = true },
                                    onNewGame: { showingNewGameConfirm = true }
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 20)
                    } else {
                        CenterHub(
                            onOpenMenu: { showingCommandCenter = true },
                            onNewGame: { showingNewGameConfirm = true }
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
        .alert(UXCopy.newGame, isPresented: $showingNewGameConfirm) {
            Button(UXCopy.newGame, role: .destructive) {
                store.resetGame()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Start a new game? Current game will be lost.")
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
                    if size.width > size.height {
                        HStack(spacing: divider) {
                            tile(for: 0, edge: .left, size: size)
                            VStack(spacing: divider) {
                                tile(for: 1, edge: .top, size: size)
                                tile(for: 2, edge: .bottom, size: size)
                            }
                        }
                    } else {
                        VStack(spacing: divider) {
                            tile(for: 0, edge: .top, size: size)
                            HStack(spacing: divider) {
                                tile(for: 1, edge: .left, size: size)
                                tile(for: 2, edge: .right, size: size)
                            }
                        }
                    }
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

    private func gridColumnCount(for size: CGSize) -> Int {
        if size.width >= 1180 {
            return 4
        }
        if size.width >= 800 || size.width > size.height {
            return 3
        }
        return 2
    }
}
