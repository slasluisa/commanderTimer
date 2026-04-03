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

    // Board choreography state
    @State private var boardFlashOpacity: CGFloat = 0
    @State private var boardFlashColor: Color = .clear
    @State private var gameStartPulseProgress: CGFloat = 0
    @State private var gameStartPulseOpacity: CGFloat = 0
    @State private var previousActivePlayerID: PlayerID?
    @State private var previousAliveCount: Int?
    @State private var previousIsGameStarted = false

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

                // Ambient atmosphere — floating dust motes
                if !reduceMotion {
                    AmbientAtmosphereView(tension: battlefieldEnv.tension)
                }

                // Board edge frame — ornamental border
                BoardEdgeFrame(tension: battlefieldEnv.tension)

                // Board-level choreography overlays
                BoardChoreographyOverlay(
                    flashOpacity: boardFlashOpacity,
                    flashColor: boardFlashColor,
                    pulseProgress: gameStartPulseProgress,
                    pulseOpacity: gameStartPulseOpacity,
                    desaturation: battlefieldEnv.boardDesaturation,
                    tension: battlefieldEnv.tension
                )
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
            previousActivePlayerID = store.state.activePlayerID
            previousAliveCount = store.state.players.filter { !$0.isEliminated }.count
            previousIsGameStarted = store.state.isGameStarted
        }
        .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
            store.rollDice(sides: 20, quantity: 1)
        }
        .onChange(of: showingCommandCenter) { _, isShowing in
            store.playFeedback(isShowing ? .commandOpen : .commandClose)
        }
        // Turn transfer choreography
        .onChange(of: store.state.activePlayerID) { oldID, newID in
            guard store.state.isGameStarted, let oldID, let newID, oldID != newID else {
                previousActivePlayerID = newID
                return
            }
            let fromSeat = store.state.players.first(where: { $0.id == oldID })?.seat ?? 0
            let toSeat = store.state.players.first(where: { $0.id == newID })?.seat ?? 0
            battlefieldEnv.emitTurnTransfer(fromSeat: fromSeat, toSeat: toSeat)

            // Board flash for turn transfer
            guard !reduceMotion else { return }
            boardFlashColor = Arcane.violet
            withAnimation(.easeOut(duration: 0.12)) { boardFlashOpacity = 0.06 }
            withAnimation(.easeOut(duration: 0.5).delay(0.12)) { boardFlashOpacity = 0 }

            previousActivePlayerID = newID
        }
        // Elimination choreography
        .onChange(of: store.state.players.filter({ !$0.isEliminated }).count) { oldCount, newCount in
            guard let oldCount = previousAliveCount, newCount < oldCount, store.state.isGameStarted else {
                previousAliveCount = newCount
                return
            }
            previousAliveCount = newCount

            guard !reduceMotion else { return }
            // Brief desaturation flash
            battlefieldEnv.flashDesaturation()
            // Red board flash
            boardFlashColor = Arcane.bloodRose
            withAnimation(.easeOut(duration: 0.08)) { boardFlashOpacity = 0.12 }
            withAnimation(.easeOut(duration: 0.45).delay(0.08)) { boardFlashOpacity = 0 }
        }
        // Game start ceremony
        .onChange(of: store.state.isGameStarted) { wasStarted, isStarted in
            guard isStarted, !previousIsGameStarted else {
                previousIsGameStarted = isStarted
                return
            }
            previousIsGameStarted = isStarted

            guard !reduceMotion else { return }
            gameStartPulseProgress = 0
            gameStartPulseOpacity = 0.5
            withAnimation(.easeOut(duration: 0.9)) { gameStartPulseProgress = 1 }
            withAnimation(.easeOut(duration: 0.5).delay(0.5)) { gameStartPulseOpacity = 0 }

            // Gold board wash
            boardFlashColor = Arcane.relicGold
            withAnimation(.easeOut(duration: 0.15)) { boardFlashOpacity = 0.08 }
            withAnimation(.easeOut(duration: 0.8).delay(0.15)) { boardFlashOpacity = 0 }
        }
        // Priority grab choreography
        .onChange(of: store.state.priorityPlayerID) { oldVal, newVal in
            guard newVal != nil, oldVal == nil else { return }
            guard !reduceMotion else { return }
            boardFlashColor = Arcane.etherBlue
            withAnimation(.easeOut(duration: 0.08)) { boardFlashOpacity = 0.08 }
            withAnimation(.easeOut(duration: 0.35).delay(0.08)) { boardFlashOpacity = 0 }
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

// MARK: - Board Choreography Overlay

private struct BoardChoreographyOverlay: View {
    let flashOpacity: CGFloat
    let flashColor: Color
    let pulseProgress: CGFloat
    let pulseOpacity: CGFloat
    let desaturation: CGFloat
    var tension: Float = 0

    var body: some View {
        ZStack {
            // Board-wide color flash (turn transfer, elimination, priority, game start)
            if flashOpacity > 0.001 {
                flashColor
                    .opacity(flashOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .blendMode(.screen)
            }

            // Game start radial pulse from center outward
            if pulseOpacity > 0.001 {
                GeometryReader { geo in
                    let maxRadius = max(geo.size.width, geo.size.height) * 0.9
                    Circle()
                        .stroke(
                            Arcane.relicGold.opacity(0.3 * pulseOpacity),
                            lineWidth: 6 + pulseProgress * 12
                        )
                        .frame(
                            width: pulseProgress * maxRadius * 2,
                            height: pulseProgress * maxRadius * 2
                        )
                        .blur(radius: 8 + pulseProgress * 16)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea()
            }

            // Desaturation flash (elimination)
            if desaturation > 0.001 {
                Color.white
                    .opacity(desaturation * 0.06)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .blendMode(.saturation)
            }

            // Atmospheric tension — warm tint at high tension
            if tension > 0.3 {
                LinearGradient(
                    colors: [
                        Arcane.bloodRose.opacity(Double(tension - 0.3) * 0.04),
                        .clear,
                        Arcane.bloodRose.opacity(Double(tension - 0.3) * 0.03)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .blendMode(.overlay)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Board Edge Frame

private struct BoardEdgeFrame: View {
    let tension: Float

    var body: some View {
        GeometryReader { geo in
            let cornerSize: CGFloat = 18
            let strokeOpacity = 0.12 + Double(tension) * 0.1

            ZStack {
                // Outer border — dark metallic frame
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Arcane.relicGold.opacity(strokeOpacity * 0.6),
                                Arcane.dusk.opacity(strokeOpacity),
                                Arcane.relicGold.opacity(strokeOpacity * 0.4),
                                Arcane.dusk.opacity(strokeOpacity)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
                    .padding(1)

                // Inner edge shadow
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(Arcane.void.opacity(0.4), lineWidth: 3)
                    .blur(radius: 2)
                    .padding(2)

                // Corner accents
                ForEach(0..<4, id: \.self) { corner in
                    BoardCornerAccent(tension: tension)
                        .frame(width: cornerSize, height: cornerSize)
                        .position(
                            x: corner % 2 == 0 ? cornerSize / 2 + 4 : geo.size.width - cornerSize / 2 - 4,
                            y: corner < 2 ? cornerSize / 2 + 4 : geo.size.height - cornerSize / 2 - 4
                        )
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

private struct BoardCornerAccent: View {
    let tension: Float

    var body: some View {
        let opacity = 0.18 + Double(tension) * 0.14

        ZStack {
            // Horizontal bar
            Capsule()
                .fill(Arcane.relicGold.opacity(opacity))
                .frame(width: 14, height: 1.5)
                .offset(y: -3)

            // Vertical bar
            Capsule()
                .fill(Arcane.relicGold.opacity(opacity))
                .frame(width: 1.5, height: 14)
                .offset(x: -3)

            // Corner dot
            Circle()
                .fill(Arcane.relicGold.opacity(opacity * 0.8))
                .frame(width: 3, height: 3)
                .offset(x: -3, y: -3)
        }
    }
}

// MARK: - Ambient Atmosphere Particles

struct AmbientAtmosphereView: View {
    let tension: Float
    @State private var particles: [AmbientMote] = []
    @State private var initialized = false

    struct AmbientMote: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        let size: CGFloat
        let opacity: CGFloat
        let speed: CGFloat
        let drift: CGFloat
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let _ = timeline.date
                for mote in particles {
                    let rect = CGRect(
                        x: mote.x * size.width - mote.size / 2,
                        y: mote.y * size.height - mote.size / 2,
                        width: mote.size,
                        height: mote.size
                    )
                    context.opacity = mote.opacity * (0.5 + Double(tension) * 0.5)
                    context.fill(
                        Circle().path(in: rect),
                        with: .color(Arcane.lavender.opacity(0.6))
                    )
                }
            }
        }
        .onAppear {
            guard !initialized else { return }
            initialized = true
            particles = (0..<20).map { _ in
                AmbientMote(
                    x: CGFloat.random(in: 0...1),
                    y: CGFloat.random(in: 0...1),
                    size: CGFloat.random(in: 1.5...3.5),
                    opacity: CGFloat.random(in: 0.04...0.12),
                    speed: CGFloat.random(in: 0.002...0.008),
                    drift: CGFloat.random(in: -0.001...0.001)
                )
            }
            startDrift()
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }

    private func startDrift() {
        Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { _ in
            DispatchQueue.main.async {
                for i in particles.indices {
                    particles[i].y -= particles[i].speed * (1.0 / 30.0)
                    particles[i].x += particles[i].drift

                    // Wrap around
                    if particles[i].y < -0.02 {
                        particles[i].y = 1.02
                        particles[i].x = CGFloat.random(in: 0...1)
                    }
                    if particles[i].x < -0.02 { particles[i].x = 1.02 }
                    if particles[i].x > 1.02 { particles[i].x = -0.02 }
                }
            }
        }
    }
}
