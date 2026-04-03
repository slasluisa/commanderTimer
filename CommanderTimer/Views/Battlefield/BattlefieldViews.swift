import SwiftUI

// MARK: - BattlefieldScreen

struct BattlefieldScreen: View {
    @EnvironmentObject private var store: GameStore
    @StateObject private var battlefieldEnv = BattlefieldEnvironment()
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
        .environmentObject(battlefieldEnv)
        .onChange(of: store.state.players.map(\.life)) { _, _ in
            battlefieldEnv.update(
                players: store.state.players,
                turnNumber: store.state.turnNumber
            )
        }
        .onChange(of: store.state.turnNumber) { _, _ in
            battlefieldEnv.update(
                players: store.state.players,
                turnNumber: store.state.turnNumber
            )
        }
        .onAppear {
            battlefieldEnv.update(
                players: store.state.players,
                turnNumber: store.state.turnNumber
            )
        }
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
