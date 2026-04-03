import SwiftUI

// MARK: - BattlefieldScreen

struct BattlefieldScreen: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @StateObject private var battlefieldEnv = BattlefieldEnvironment()
    @AppStorage("battlefieldOnboardingDismissed") private var onboardingDismissed = false
    @State private var selectedPlayer: PlayerState?
    @State private var manualLifePlayer: PlayerState?
    @State private var showingCommandCenter = false
    @State private var commandCenterTab: CommandCenterTab = .game
    @State private var showingNewGameSheet = false
    @State private var commanderDamageTrackerID: PlayerID?
    @State private var didApplyUITestLaunchOverrides = false
    @State private var matchEndWinnerID: PlayerID?
    @State private var showMatchEndVeil = false
    @State private var matchEndVeilEnergized = false
    @State private var matchEndSequence = 0

    private var shouldDockCenterHub: Bool {
        store.state.players.count > 4
    }

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    private var currentWinnerID: PlayerID? {
        guard store.state.isGameStarted else { return nil }
        return GameOutcomeRules.winnerID(players: store.state.players)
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
        .overlay {
            if showMatchEndVeil,
               let winnerID = matchEndWinnerID,
               let winner = store.state.players.first(where: { $0.id == winnerID }) {
                MatchEndVeilView(
                    winner: winner,
                    energized: matchEndVeilEnergized,
                    reduceMotion: reduceMotion
                ) {
                    dismissMatchEndVeil()
                }
                .transition(.opacity)
                .zIndex(20)
            }
        }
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
        .onChange(of: showingCommandCenter) { _, isShowing in
            store.playFeedback(isShowing ? .commandOpen : .commandClose)
        }
        .onChange(of: currentWinnerID) { _, winnerID in
            guard let winnerID else {
                dismissMatchEndVeil()
                return
            }
            triggerMatchEndVeil(for: winnerID)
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

    private func triggerMatchEndVeil(for winnerID: PlayerID) {
        guard matchEndWinnerID != winnerID || showMatchEndVeil == false else { return }
        matchEndSequence += 1
        let sequence = matchEndSequence
        matchEndWinnerID = winnerID
        matchEndVeilEnergized = false

        withAnimation(.easeOut(duration: reduceMotion ? 0.14 : 0.28)) {
            showMatchEndVeil = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.02 : 0.12)) {
            guard matchEndSequence == sequence else { return }
            withAnimation(.easeOut(duration: reduceMotion ? 0.14 : 0.42)) {
                matchEndVeilEnergized = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 1.25 : 2.3)) {
            guard matchEndSequence == sequence else { return }
            dismissMatchEndVeil()
        }
    }

    private func dismissMatchEndVeil() {
        matchEndSequence += 1
        let sequence = matchEndSequence
        withAnimation(.easeOut(duration: reduceMotion ? 0.14 : 0.3)) {
            matchEndVeilEnergized = false
            showMatchEndVeil = false
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.16 : 0.34)) {
            guard matchEndSequence == sequence, !showMatchEndVeil else { return }
            if !showMatchEndVeil {
                matchEndWinnerID = nil
            }
        }
    }
}

private struct MatchEndVeilView: View {
    let winner: PlayerState
    let energized: Bool
    let reduceMotion: Bool
    let onDismiss: () -> Void

    private var primary: Color { Color(hex: winner.theme.primaryHex) }
    private var secondary: Color { Color(hex: winner.theme.secondaryHex) }

    var body: some View {
        ZStack {
            Arcane.void.opacity(energized ? 0.82 : 0.64)
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    primary.opacity(energized ? 0.2 : 0.08),
                    Arcane.void.opacity(0.1),
                    secondary.opacity(energized ? 0.18 : 0.07)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .blur(radius: energized ? 18 : 30)

            ZStack {
                Circle()
                    .stroke(Arcane.relicGold.opacity(energized ? 0.42 : 0.18), lineWidth: 1.2)
                    .frame(width: energized ? 228 : 186, height: energized ? 228 : 186)
                    .blur(radius: 0.4)

                Circle()
                    .stroke(primary.opacity(energized ? 0.3 : 0.12), lineWidth: 10)
                    .frame(width: energized ? 184 : 156, height: energized ? 184 : 156)
                    .blur(radius: energized ? 18 : 26)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Arcane.obsidian.opacity(0.96),
                                Arcane.void.opacity(0.98)
                            ],
                            center: .center,
                            startRadius: 8,
                            endRadius: 90
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "crown.fill")
                    .font(.system(size: 34, weight: .black))
                    .foregroundStyle(Arcane.relicGold)
                    .shadow(color: Arcane.relicGold.opacity(0.7), radius: 18)
            }

            VStack(spacing: 12) {
                Text("MATCH CONCLUDED")
                    .font(.chrome(11, weight: .black))
                    .tracking(4)
                    .foregroundStyle(Arcane.relicGold.opacity(0.86))

                Text(winner.name)
                    .font(.georgia(34, bold: true))
                    .foregroundStyle(Arcane.cream)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                Text(winner.victoryMessage)
                    .font(.palatino(18, italic: true))
                    .foregroundStyle(Arcane.cream.opacity(0.74))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                Text("Tap to continue")
                    .font(.chrome(9, weight: .black))
                    .tracking(2.4)
                    .foregroundStyle(primary.opacity(0.82))
                    .opacity(reduceMotion ? 1 : (energized ? 0.86 : 0.4))
                    .padding(.top, 6)
            }
            .padding(.top, 240)
        }
        .opacity(energized ? 1 : 0.86)
        .scaleEffect(energized ? 1 : 1.03)
        .animation(reduceMotion ? .easeOut(duration: 0.14) : .easeInOut(duration: 0.45), value: energized)
        .contentShape(Rectangle())
        .onTapGesture(perform: onDismiss)
    }
}
