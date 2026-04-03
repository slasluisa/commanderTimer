import SwiftUI

// MARK: - BattlefieldTile

struct BattlefieldTile: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var clockTicker: ClockTicker
    @EnvironmentObject private var battlefieldEnv: BattlefieldEnvironment
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var activePulse = false
    @State private var clockPulse = false
    @State private var lifeFlash = false
    @State private var lifeDelta: Int = 0
    @State private var showDelta = false
    @State private var defeatedAppear = false
    @State private var particles: [Particle] = []
    @State private var shakeOffset: CGSize = .zero
    @State private var aberrationStrength: CGFloat = 0
    @State private var defeatedBlur: CGFloat = 8
    @State private var sweepProgress: CGFloat = -0.3
    @State private var activeMilestone: MilestoneType? = nil
    @State private var breathPhase: Float = Float.random(in: 0...(2 * .pi))
    @State private var breathValue: CGFloat = 0
    @State private var victoryBurst = false
    @State private var touchPosition: CGPoint? = nil
    @State private var tileSizeForTouch: CGSize? = nil

    let player: PlayerState
    let edge: TableEdge
    let onEdit: () -> Void
    let onManualLife: () -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void
    let onTakePriority: () -> Void
    let onReleasePriority: () -> Void
    let commanderDamageTrackerID: PlayerID?
    let requestingEdge: TableEdge?
    let onCommanderDamage: () -> Void
    let onDismissCommanderDamage: () -> Void

    private var isInCommanderDamageMode: Bool {
        commanderDamageTrackerID != nil
    }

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

    private var remainingSeconds: TimeInterval {
        store.remainingClock(for: player.id, at: clockTicker.now)
    }

    private var isClockLow: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 60
    }

    private var isClockCritical: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 15
    }

    private var isGameWinner: Bool {
        store.state.isGameStarted
            && !player.isEliminated
            && GameOutcomeRules.winnerID(players: store.state.players) == player.id
    }

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    private var currentPriority: VisualPriority {
        VisualPriority.resolve(
            isEliminated: player.isEliminated,
            isGameWinner: isGameWinner,
            isClockCritical: isClockCritical,
            isClockLow: isClockLow,
            activeMilestone: activeMilestone,
            isRouletteWinner: isRouletteWinner,
            isActive: isActive,
            hasPriority: store.state.priorityPlayerID == player.id,
            isRouletteHighlighted: isRouletteHighlighted
        )
    }

    private var edgeColor: Color {
        let base: Color
        switch currentPriority {
        case .critical:
            base = player.isEliminated ? Arcane.bloodRose : Arcane.relicGold
        case .urgent:
            base = Arcane.bloodRose
        case .alert:
            if isClockLow { base = Arcane.relicGold }
            else if isRouletteWinner { base = Arcane.relicGold }
            else { base = Arcane.violet }
        case .active:
            base = Arcane.violet
        case .ambient:
            base = Color(hex: player.theme.primaryHex)
        }
        return base.scaledSaturation(currentPriority.saturationFactor)
    }

    private var gravity: Float {
        let allLives = store.state.players.filter { !$0.isEliminated }.map(\.life)
        return battlefieldEnv.gravity(for: player.life, allLives: allLives)
    }

    private var effectiveShaderIntensity: Float {
        if isInCommanderDamageMode {
            if commanderDamageTrackerID == player.id {
                return max(currentPriority.shaderIntensity, 0.6)
            } else {
                return 0.08
            }
        }
        return currentPriority.shaderIntensity
    }

    private var incomingRipple: (origin: CGPoint, strength: Float, time: Float)? {
        guard let latestRipple = battlefieldEnv.ripples.last,
              latestRipple.originSeat != player.seat else { return nil }

        let distance = abs(latestRipple.originSeat - player.seat)
        let strength = DamageRipple.attenuate(damage: latestRipple.damage, distance: distance)
        guard strength > 0 else { return nil }

        let elapsed = Float(Date().timeIntervalSince(latestRipple.timestamp))
        let duration: Float = 0.8
        guard elapsed < duration else { return nil }

        let originUV: CGPoint = latestRipple.originSeat < player.seat
            ? CGPoint(x: 0.0, y: 0.5)
            : CGPoint(x: 1.0, y: 0.5)

        return (origin: originUV, strength: strength, time: elapsed / duration)
    }

    private func updateTileSize(_ size: CGSize) {
        if tileSizeForTouch != size {
            DispatchQueue.main.async {
                tileSizeForTouch = size
            }
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let _ = updateTileSize(geometry.size)
            ZStack {
                BattlefieldTileBackgroundView(
                    player: player,
                    intensity: effectiveShaderIntensity,
                    tension: battlefieldEnv.tension,
                    gravity: gravity,
                    breathPhase: breathPhase,
                    touchPosition: touchPosition,
                    rippleOrigin: incomingRipple?.origin,
                    rippleStrength: incomingRipple?.strength ?? 0,
                    rippleTime: incomingRipple?.time ?? 0
                )

                if !reduceMotion {
                    ParticleCanvasView(particles: $particles)
                }

                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: .white.opacity(0.08), location: 0.4),
                                .init(color: .white.opacity(0.12), location: 0.5),
                                .init(color: .white.opacity(0.08), location: 0.6),
                                .init(color: .clear, location: 1),
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width * 0.4)
                        .offset(x: geo.size.width * (sweepProgress - 0.2))
                        .allowsHitTesting(false)
                    }
                    .clipped()
                }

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
                        onCommanderDamage: onCommanderDamage,
                        onTakePriority: onTakePriority,
                        onReleasePriority: onReleasePriority
                    )
                    .padding(geometry.size.width * 0.06)
                }

                if !isInCommanderDamageMode {
                    BattlefieldTileNormalModeOverlays(
                        showDelta: showDelta,
                        lifeDelta: lifeDelta,
                        edge: edge,
                        hasMonarch: store.state.tokens.monarchID == player.id,
                        hasInitiative: store.state.tokens.initiativeID == player.id,
                        counters: nonZeroCounters,
                        lifeFlash: lifeFlash,
                        isClockCritical: isClockCritical,
                        isClockLow: isClockLow,
                        clockPulse: clockPulse,
                        isRouletteHighlighted: isRouletteHighlighted,
                        isRouletteWinner: isRouletteWinner,
                        milestone: activeMilestone,
                        priority: currentPriority
                    )
                }

                if player.isEliminated {
                    // Fracture lines expanding from center
                    EliminationFractureView(
                        progress: defeatedAppear ? 1.0 : 0.0,
                        playerColor: Arcane.bloodRose
                    )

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
                    .scaleEffect(defeatedAppear ? 1 : 0.5)
                    .opacity(defeatedAppear ? 1 : 0)
                    .blur(radius: defeatedBlur)
                    .onAppear {
                        if reduceMotion {
                            defeatedAppear = true
                            defeatedBlur = 0
                        } else {
                            withAnimation(.spring(duration: 0.6, bounce: 0.2)) {
                                defeatedAppear = true
                            }
                            withAnimation(.easeOut(duration: 0.5)) {
                                defeatedBlur = 0
                            }
                        }
                    }
                    .onDisappear {
                        defeatedAppear = false
                    }
                }

                if isGameWinner {
                    Arcane.void.opacity(victoryBurst ? 0.6 : 0)

                    RadialGradient(
                        colors: [
                            Arcane.relicGold.opacity(victoryBurst ? 0.4 : 0),
                            Arcane.relicGold.opacity(victoryBurst ? 0.15 : 0),
                            .clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: victoryBurst ? 300 : 50
                    )

                    VStack(spacing: 6) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(Arcane.relicGold)
                            .shadow(color: Arcane.relicGold.opacity(0.8), radius: 16)
                        Text("VICTORY")
                            .font(Font.georgia(22, bold: true))
                            .tracking(3)
                            .foregroundStyle(Arcane.relicGold)
                            .shadow(color: Arcane.relicGold.opacity(0.8), radius: 16)
                        Text(player.victoryMessage)
                            .font(.palatino(13, italic: true))
                            .foregroundStyle(Arcane.cream.opacity(0.6))
                    }
                    .padding(20)
                    .multilineTextAlignment(.center)
                    .scaleEffect(victoryBurst ? 1.0 : 0.3)
                    .opacity(victoryBurst ? 1 : 0)
                    .onAppear {
                        if reduceMotion {
                            victoryBurst = true
                        } else {
                            let now = Date()
                            for _ in 0..<20 {
                                let angle = CGFloat.random(in: 0...(2 * .pi))
                                let speed = CGFloat.random(in: 0.3...0.7)
                                particles.append(Particle(
                                    x: 0.5, y: 0.5,
                                    vx: cos(angle) * speed,
                                    vy: sin(angle) * speed - 0.1,
                                    ax: 0, ay: 0.15,
                                    drag: 0.88,
                                    birth: now,
                                    lifetime: Double.random(in: 1.2...2.5),
                                    size: CGFloat.random(in: 3...8),
                                    color: Arcane.relicGold,
                                    startOpacity: CGFloat.random(in: 0.7...1.0),
                                    stretch: 2.5,
                                    growDuration: 0.05
                                ))
                            }
                            withAnimation(.spring(duration: 0.8, bounce: 0.25)) {
                                victoryBurst = true
                            }
                        }
                    }
                }
            }
            .offset(shakeOffset)
            .layerEffect(
                ShaderLibrary.chromaticAberration(
                    .float2(geometry.size.width, geometry.size.height),
                    .float(Float(aberrationStrength))
                ),
                maxSampleOffset: CGSize(width: 8, height: 8)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                TileEdgeGlowView(
                    primaryColor: edgeColor,
                    intensity: effectiveShaderIntensity,
                    breathValue: breathValue
                )
            )
            .shadow(
                color: edgeColor.opacity(Double(currentPriority.shaderIntensity) * 0.4),
                radius: CGFloat(8 + currentPriority.shaderIntensity * 12)
            )
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: isRouletteHighlighted)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: isRouletteWinner)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard let size = tileSizeForTouch else { return }
                        touchPosition = CGPoint(
                            x: value.location.x / size.width,
                            y: value.location.y / size.height
                        )
                    }
                    .onEnded { _ in
                        withAnimation(.easeOut(duration: 0.5)) {
                            touchPosition = nil
                        }
                    }
            )
            .onLongPressGesture(minimumDuration: 0.45, perform: onEdit)
            .accessibilityAction(named: "Edit Player") {
                onEdit()
            }
            .onChange(of: isActive) { wasActive, nowActive in
                if nowActive {
                    // Incoming: energy wave arrival
                    store.playFeedback(.tick)

                    if reduceMotion {
                        activePulse = true
                    } else {
                        // Sweep shader intensity up
                        sweepProgress = -0.3
                        withAnimation(.easeInOut(duration: 0.5)) {
                            sweepProgress = 1.3
                        }
                        // Stir ambient particles briefly
                        let now = Date()
                        for _ in 0..<8 {
                            particles.append(Particle(
                                x: CGFloat.random(in: 0.1...0.9),
                                y: CGFloat.random(in: 0.3...0.7),
                                vx: CGFloat.random(in: -0.1...0.1),
                                vy: CGFloat.random(in: -0.25 ... -0.05),
                                ax: CGFloat.random(in: -0.02...0.02), ay: -0.03,
                                drag: 0.93,
                                birth: now,
                                lifetime: Double.random(in: 0.6...1.0),
                                size: CGFloat.random(in: 2...5),
                                color: Color(hex: player.theme.primaryHex),
                                startOpacity: CGFloat.random(in: 0.3...0.6),
                                stretch: 1.8,
                                growDuration: 0.15
                            ))
                        }
                        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                            activePulse = true
                        }
                        withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) {
                            breathValue = 1.0
                        }
                    }
                } else if wasActive {
                    // Outgoing: energy exhale
                    if !reduceMotion {
                        let now = Date()
                        for _ in 0..<6 {
                            let angle = CGFloat.random(in: 0...(2 * .pi))
                            particles.append(Particle(
                                x: 0.5 + cos(angle) * 0.2,
                                y: 0.5 + sin(angle) * 0.2,
                                vx: cos(angle) * 0.15,
                                vy: sin(angle) * 0.15,
                                drag: 0.90,
                                birth: now,
                                lifetime: Double.random(in: 0.6...1.0),
                                size: CGFloat.random(in: 2...5),
                                color: Color(hex: player.theme.primaryHex),
                                startOpacity: CGFloat.random(in: 0.2...0.4),
                                stretch: 2.0
                            ))
                        }
                    }

                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) {
                        activePulse = false
                    }
                }
            }
            .onChange(of: player.life) { oldValue, newValue in
                let delta = newValue - oldValue
                guard delta != 0 else { return }
                let magnitude = abs(delta)

                // Emit ripple for damage
                if delta < 0 {
                    battlefieldEnv.emitRipple(fromSeat: player.seat, damage: magnitude)
                }

                lifeDelta = delta

                // Show delta overlay
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                    lifeFlash = true
                    showDelta = true
                }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4).delay(0.15)) {
                    lifeFlash = false
                }

                guard !reduceMotion else {
                    withAnimation(.easeOut(duration: 0.3).delay(1.2)) { showDelta = false }
                    return
                }

                let isGain = delta > 0
                let now = Date()

                if magnitude <= 2 {
                    // MINOR: small particle puff
                    for _ in 0..<5 {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        particles.append(Particle(
                            x: 0.5 + CGFloat.random(in: -0.03...0.03),
                            y: 0.5 + CGFloat.random(in: -0.03...0.03),
                            vx: cos(angle) * 0.12,
                            vy: sin(angle) * 0.12 + (isGain ? -0.08 : 0.08),
                            ax: 0, ay: isGain ? -0.05 : 0.12,
                            drag: 0.91,
                            birth: now, lifetime: 0.6,
                            size: CGFloat.random(in: 2...4),
                            color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
                            startOpacity: CGFloat.random(in: 0.4...0.7),
                            stretch: isGain ? 1.5 : 2.0
                        ))
                    }
                } else if magnitude <= 9 {
                    // MODERATE: directional burst
                    let count = min(magnitude, 10) + 5
                    for _ in 0..<count {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        let speed = CGFloat.random(in: 0.15...0.4)
                        particles.append(Particle(
                            x: 0.5 + CGFloat.random(in: -0.05...0.05),
                            y: 0.5 + CGFloat.random(in: -0.05...0.05),
                            vx: cos(angle) * speed * 1.3,
                            vy: sin(angle) * speed * 1.3 + (isGain ? -0.15 : 0.15),
                            ax: 0, ay: isGain ? -0.04 : 0.18,
                            drag: 0.89,
                            birth: now,
                            lifetime: Double.random(in: 0.7...1.2),
                            size: CGFloat.random(in: 3...7),
                            color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
                            startOpacity: CGFloat.random(in: 0.6...0.9),
                            stretch: 2.5,
                            growDuration: 0.05
                        ))
                    }
                    // Moderate shake for damage
                    if !isGain && magnitude >= 5 {
                        let intensity = CGFloat(magnitude) / 20.0 * 8.0
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        shakeOffset = CGSize(
                            width: cos(angle) * intensity,
                            height: sin(angle) * intensity
                        )
                        withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
                            shakeOffset = .zero
                        }
                    }
                    // Chromatic aberration flash
                    if !reduceMotion {
                        aberrationStrength = min(CGFloat(magnitude) / 15.0, 1.0)
                        withAnimation(.easeOut(duration: 0.3)) {
                            aberrationStrength = 0
                        }
                    }
                } else {
                    // MASSIVE (10+): explosion, heavy shake
                    let count = min(magnitude, 20) + 10
                    for _ in 0..<count {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        let speed = CGFloat.random(in: 0.2...0.6)
                        particles.append(Particle(
                            x: 0.5 + CGFloat.random(in: -0.08...0.08),
                            y: 0.5 + CGFloat.random(in: -0.08...0.08),
                            vx: cos(angle) * speed * 1.5,
                            vy: sin(angle) * speed * 1.5 + (isGain ? -0.2 : 0.2),
                            ax: 0, ay: isGain ? -0.05 : 0.22,
                            drag: 0.86,
                            birth: now,
                            lifetime: Double.random(in: 0.8...1.5),
                            size: CGFloat.random(in: 3...10),
                            color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
                            startOpacity: CGFloat.random(in: 0.7...1.0),
                            stretch: 3.0,
                            growDuration: 0.03
                        ))
                    }
                    // Residual embers — slower, smaller, longer lived
                    for _ in 0..<(count / 2) {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        particles.append(Particle(
                            x: 0.5 + CGFloat.random(in: -0.12...0.12),
                            y: 0.5 + CGFloat.random(in: -0.08...0.08),
                            vx: cos(angle) * CGFloat.random(in: 0.02...0.08),
                            vy: sin(angle) * CGFloat.random(in: 0.02...0.08) + (isGain ? -0.03 : 0.06),
                            ax: 0, ay: isGain ? 0 : 0.08,
                            drag: 0.95,
                            birth: now,
                            lifetime: Double.random(in: 1.5...2.5),
                            size: CGFloat.random(in: 1.5...3),
                            color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
                            startOpacity: CGFloat.random(in: 0.3...0.5),
                            stretch: 1.2,
                            growDuration: 0.2
                        ))
                    }
                    if !isGain {
                        let shakeIntensity = CGFloat(min(magnitude, 25)) / 25.0 * 12.0
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        shakeOffset = CGSize(
                            width: cos(angle) * shakeIntensity,
                            height: sin(angle) * shakeIntensity
                        )
                        withAnimation(.spring(duration: 0.5, bounce: 0.35)) {
                            shakeOffset = .zero
                        }
                    }
                    // Strong chromatic aberration
                    if !reduceMotion {
                        aberrationStrength = 1.0
                        withAnimation(.easeOut(duration: 0.4)) {
                            aberrationStrength = 0
                        }
                    }
                }

                // Milestones
                let newMilestone: MilestoneType? = {
                    if newValue > 40 && oldValue <= 40 { return .golden }
                    if newValue < 10 && oldValue >= 10 { return .danger }
                    if newValue == 1 { return .critical }
                    return nil
                }()
                if let milestone = newMilestone {
                    withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
                        activeMilestone = milestone
                    }
                    switch milestone {
                    case .golden: store.playFeedback(.success)
                    case .danger: store.playFeedback(.warning)
                    case .critical: store.playFeedback(.error)
                    }
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(milestone == .critical ? 1.5 : 1.0))
                        withAnimation(.easeOut(duration: 0.3)) {
                            activeMilestone = nil
                        }
                    }
                }

                withAnimation(.easeOut(duration: 0.3).delay(1.2)) {
                    showDelta = false
                }
            }
            .onAppear {
                if isActive {
                    if reduceMotion {
                        activePulse = true
                    } else {
                        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                            activePulse = true
                        }
                    }
                }
                if !reduceMotion {
                    let breathDuration = isActive ? 4.5 : Double.random(in: 8...12)
                    withAnimation(.easeInOut(duration: breathDuration).repeatForever(autoreverses: true)) {
                        breathValue = 1.0
                    }
                }
            }
            .onChange(of: isClockCritical) { _, critical in
                if critical {
                    if reduceMotion {
                        clockPulse = true
                    } else {
                        withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                            clockPulse = true
                        }
                    }
                } else {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
                        clockPulse = false
                    }
                }
            }
            .onChange(of: store.state.priorityPlayerID) { oldValue, newValue in
                guard let newValue, newValue == player.id else { return }
                store.playFeedback(.priorityGrab)
                battlefieldEnv.emitRipple(fromSeat: player.seat, damage: 10)
            }
            .onChange(of: player.isEliminated) { _, eliminated in
                guard eliminated else {
                    defeatedBlur = 8
                    return
                }
                store.playFeedback(.doom)
                // Battlefield tremor
                battlefieldEnv.emitRipple(fromSeat: player.seat, damage: 21)
                guard !reduceMotion else { return }
                let now = Date()
                for _ in 0..<30 {
                    particles.append(Particle(
                        x: CGFloat.random(in: 0.1...0.9),
                        y: CGFloat.random(in: 0.2...0.6),
                        vx: CGFloat.random(in: -0.05...0.05),
                        vy: CGFloat.random(in: 0.05...0.15),
                        ax: 0, ay: 0.12,
                        drag: 0.96,
                        birth: now,
                        lifetime: Double.random(in: 1.5...3.0),
                        size: CGFloat.random(in: 2...7),
                        color: [Arcane.bloodRose, Arcane.void, Color(hex: "#3A0A18")].randomElement()!,
                        startOpacity: CGFloat.random(in: 0.4...0.8),
                        stretch: 2.0,
                        growDuration: 0.1
                    ))
                }
            }
            .task {
                await spawnAmbientParticles()
            }
        }
    }

    private func spawnAmbientParticles() async {
        guard !reduceMotion else { return }
        while !Task.isCancelled {
            guard !player.isEliminated else {
                try? await Task.sleep(for: .seconds(1))
                continue
            }
            let now = Date()
            let themeColor = Color(hex: player.theme.secondaryHex)
            let px: CGFloat = .random(in: 0.1...0.9)
            let py: CGFloat = .random(in: 0.7...0.95)
            let pvx: CGFloat = .random(in: -0.02...0.02)
            let pvy: CGFloat = .random(in: -0.08 ... -0.03)
            let plife: Double = .random(in: 3...5)
            let psize: CGFloat = .random(in: 3...6)
            let popacity: CGFloat = .random(in: 0.25...0.45)
            let wobbleAx = CGFloat.random(in: -0.008...0.008)
            let particle = Particle(
                x: px, y: py, vx: pvx, vy: pvy,
                ax: wobbleAx, ay: -0.005,
                drag: 0.98,
                birth: now, lifetime: plife,
                size: psize, color: themeColor,
                startOpacity: popacity,
                stretch: 1.3,
                growDuration: 0.2
            )
            particles.append(particle)
            let baseInterval = Double.random(in: 0.5...1.0)
            let breathMod = 1.0 - Double(breathValue) * 0.3
            try? await Task.sleep(for: .seconds(baseInterval * breathMod))
        }
    }
}
