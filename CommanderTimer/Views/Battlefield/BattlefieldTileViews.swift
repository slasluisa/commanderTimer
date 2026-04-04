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
    @State private var transferProgress: CGFloat = 0
    @State private var transferOpacity: CGFloat = 0
    @State private var transferColor: Color = Arcane.violet
    @State private var transferIncoming = true
    @State private var interruptProgress: CGFloat = 0
    @State private var interruptOpacity: CGFloat = 0
    @State private var interruptColor: Color = Arcane.etherBlue
    @State private var interruptClaiming = false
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

    private var tileLifeRaceStatus: LifeRaceStatus {
        LifeRaceStatus.resolve(
            for: player.id,
            in: store.state.players,
            startingLife: store.state.settings.startingLife
        )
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
        battlefieldEnv.gravity(
            for: player.life,
            startingLife: store.state.settings.startingLife
        )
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

    private var playerUpVector: CGVector {
        switch edge {
        case .bottom:
            return CGVector(dx: 0, dy: -1)
        case .top:
            return CGVector(dx: 0, dy: 1)
        case .left:
            return CGVector(dx: 1, dy: 0)
        case .right:
            return CGVector(dx: -1, dy: 0)
        }
    }

    private var playerRightVector: CGVector {
        switch edge {
        case .bottom:
            return CGVector(dx: 1, dy: 0)
        case .top:
            return CGVector(dx: -1, dy: 0)
        case .left:
            return CGVector(dx: 0, dy: 1)
        case .right:
            return CGVector(dx: 0, dy: -1)
        }
    }

    private func orientedPoint(forward: CGFloat, lateral: CGFloat, base: CGPoint = CGPoint(x: 0.5, y: 0.55)) -> CGPoint {
        CGPoint(
            x: base.x + playerUpVector.dx * forward + playerRightVector.dx * lateral,
            y: base.y + playerUpVector.dy * forward + playerRightVector.dy * lateral
        )
    }

    private func orientedVelocity(forward: CGFloat, lateral: CGFloat) -> (vx: CGFloat, vy: CGFloat) {
        (
            vx: playerUpVector.dx * forward + playerRightVector.dx * lateral,
            vy: playerUpVector.dy * forward + playerRightVector.dy * lateral
        )
    }

    private func gainPalette() -> [Color] {
        [
            Arcane.etherBlue,
            Arcane.lavender,
            Arcane.cream.opacity(0.9)
        ]
    }

    private func damagePalette() -> [Color] {
        [
            Arcane.bloodRose,
            Color(hex: "#FF8A7A"),
            Color(hex: "#5C101C"),
            Arcane.void.opacity(0.9)
        ]
    }

    private func randomColor(from palette: [Color]) -> Color {
        palette.randomElement() ?? palette[0]
    }

    private func emitLifeChangeParticles(delta: Int, magnitude: Int, at now: Date) {
        if delta > 0 {
            emitLifeGainParticles(magnitude: magnitude, at: now)
        } else {
            emitLifeLossParticles(magnitude: magnitude, at: now)
        }
    }

    private func players(restoringLife life: Int) -> [PlayerState] {
        var restoredPlayers = store.state.players
        guard let index = restoredPlayers.firstIndex(where: { $0.id == player.id }) else {
            return restoredPlayers
        }

        restoredPlayers[index].life = life
        if life > 0 {
            restoredPlayers[index].isEliminated = false
        }
        return restoredPlayers
    }

    private func milestoneAfterLifeChange(oldValue: Int, newValue: Int, delta: Int) -> MilestoneType? {
        if newValue == 1 {
            return .critical
        }

        let startingLife = store.state.settings.startingLife
        let oldStatus = LifeRaceStatus.resolve(
            for: player.id,
            in: players(restoringLife: oldValue),
            startingLife: startingLife
        )
        let newStatus = LifeRaceStatus.resolve(
            for: player.id,
            in: store.state.players,
            startingLife: startingLife
        )

        guard newStatus.aliveCount > 1 else { return nil }

        if delta > 0 {
            let tookLead = newStatus.isLeader && !oldStatus.isLeader
            let widenedLead = newStatus.isLeader && newStatus.leadMargin >= max(3, oldStatus.leadMargin + 2)
            let brokeFromPack = newStatus.aheadIntensity >= 0.58 && oldStatus.aheadIntensity < 0.34
            if tookLead || widenedLead || brokeFromPack {
                return .surge
            }
        } else {
            let enteredExposure = newStatus.perilIntensity >= 0.72 && oldStatus.perilIntensity < 0.72
            let droppedToLast = newStatus.isTrailing && !oldStatus.isTrailing
            let separationOpened = newStatus.isTrailing && newStatus.gapToNextAbove >= max(3, oldStatus.gapToNextAbove + 2)
            if enteredExposure || droppedToLast || separationOpened {
                return .exposed
            }
        }

        return nil
    }

    private func emitLifeGainParticles(magnitude: Int, at now: Date) {
        let palette = gainPalette()

        if magnitude <= 2 {
            for _ in 0..<5 {
                let origin = orientedPoint(
                    forward: CGFloat.random(in: -0.02...0.02),
                    lateral: CGFloat.random(in: -0.03...0.03),
                    base: CGPoint(x: 0.5, y: 0.58)
                )
                let velocity = orientedVelocity(
                    forward: CGFloat.random(in: 0.08...0.18),
                    lateral: CGFloat.random(in: -0.04...0.04)
                )
                let accel = orientedVelocity(
                    forward: 0.02,
                    lateral: CGFloat.random(in: -0.015...0.015)
                )
                particles.append(Particle(
                    x: origin.x,
                    y: origin.y,
                    vx: velocity.vx,
                    vy: velocity.vy,
                    ax: accel.vx,
                    ay: accel.vy,
                    drag: 0.95,
                    birth: now,
                    lifetime: Double.random(in: 0.7...1.0),
                    size: CGFloat.random(in: 2...4),
                    color: randomColor(from: palette),
                    startOpacity: CGFloat.random(in: 0.45...0.7),
                    stretch: 1.8,
                    growDuration: 0.08
                ))
            }
            return
        }

        let plumeCount = magnitude <= 9 ? min(magnitude, 8) + 5 : min(magnitude, 14) + 8
        for _ in 0..<plumeCount {
            let origin = orientedPoint(
                forward: CGFloat.random(in: -0.03...0.03),
                lateral: CGFloat.random(in: -0.05...0.05),
                base: CGPoint(x: 0.5, y: 0.57)
            )
            let velocity = orientedVelocity(
                forward: CGFloat.random(in: 0.12...0.34),
                lateral: CGFloat.random(in: -0.08...0.08)
            )
            let accel = orientedVelocity(
                forward: 0.015,
                lateral: CGFloat.random(in: -0.02...0.02)
            )
            particles.append(Particle(
                x: origin.x,
                y: origin.y,
                vx: velocity.vx,
                vy: velocity.vy,
                ax: accel.vx,
                ay: accel.vy,
                drag: magnitude <= 9 ? 0.92 : 0.89,
                birth: now,
                lifetime: Double.random(in: magnitude <= 9 ? 0.9...1.4 : 1.1...1.8),
                size: CGFloat.random(in: magnitude <= 9 ? 2.5...6 : 3...8),
                color: randomColor(from: palette),
                startOpacity: CGFloat.random(in: 0.55...0.85),
                stretch: magnitude <= 9 ? 2.2 : 2.8,
                growDuration: 0.05
            ))
        }

        let moteCount = max(4, plumeCount / 2)
        for _ in 0..<moteCount {
            let origin = orientedPoint(
                forward: CGFloat.random(in: -0.06...0.06),
                lateral: CGFloat.random(in: -0.12...0.12),
                base: CGPoint(x: 0.5, y: 0.54)
            )
            let velocity = orientedVelocity(
                forward: CGFloat.random(in: 0.03...0.12),
                lateral: CGFloat.random(in: -0.03...0.03)
            )
            let accel = orientedVelocity(
                forward: 0.005,
                lateral: CGFloat.random(in: -0.01...0.01)
            )
            particles.append(Particle(
                x: origin.x,
                y: origin.y,
                vx: velocity.vx,
                vy: velocity.vy,
                ax: accel.vx,
                ay: accel.vy,
                drag: 0.97,
                birth: now,
                lifetime: Double.random(in: 1.2...2.4),
                size: CGFloat.random(in: 1.5...3.5),
                color: randomColor(from: palette),
                startOpacity: CGFloat.random(in: 0.25...0.45),
                stretch: 1.1,
                growDuration: 0.18
            ))
        }
    }

    private func emitLifeLossParticles(magnitude: Int, at now: Date) {
        let palette = damagePalette()

        if magnitude <= 2 {
            for _ in 0..<6 {
                let origin = orientedPoint(
                    forward: CGFloat.random(in: -0.02...0.02),
                    lateral: CGFloat.random(in: -0.03...0.03),
                    base: CGPoint(x: 0.5, y: 0.55)
                )
                let velocity = orientedVelocity(
                    forward: CGFloat.random(in: -0.18 ... -0.08),
                    lateral: CGFloat.random(in: -0.1...0.1)
                )
                let accel = orientedVelocity(
                    forward: -0.12,
                    lateral: CGFloat.random(in: -0.01...0.01)
                )
                particles.append(Particle(
                    x: origin.x,
                    y: origin.y,
                    vx: velocity.vx,
                    vy: velocity.vy,
                    ax: accel.vx,
                    ay: accel.vy,
                    drag: 0.92,
                    birth: now,
                    lifetime: Double.random(in: 0.55...0.85),
                    size: CGFloat.random(in: 2...4),
                    color: randomColor(from: palette),
                    startOpacity: CGFloat.random(in: 0.45...0.75),
                    stretch: 2.2,
                    growDuration: 0.05
                ))
            }
            return
        }

        let shardCount = magnitude <= 9 ? min(magnitude, 9) + 6 : min(magnitude, 16) + 10
        for _ in 0..<shardCount {
            let origin = orientedPoint(
                forward: CGFloat.random(in: -0.03...0.03),
                lateral: CGFloat.random(in: -0.06...0.06),
                base: CGPoint(x: 0.5, y: 0.54)
            )
            let forward = CGFloat.random(in: magnitude <= 9 ? -0.42 ... -0.18 : -0.58 ... -0.24)
            let lateral = CGFloat.random(in: magnitude <= 9 ? -0.16...0.16 : -0.22...0.22)
            let velocity = orientedVelocity(forward: forward, lateral: lateral)
            let accel = orientedVelocity(
                forward: magnitude <= 9 ? -0.18 : -0.24,
                lateral: CGFloat.random(in: -0.015...0.015)
            )
            particles.append(Particle(
                x: origin.x,
                y: origin.y,
                vx: velocity.vx,
                vy: velocity.vy,
                ax: accel.vx,
                ay: accel.vy,
                drag: magnitude <= 9 ? 0.89 : 0.85,
                birth: now,
                lifetime: Double.random(in: magnitude <= 9 ? 0.7...1.2 : 0.9...1.5),
                size: CGFloat.random(in: magnitude <= 9 ? 3...7 : 3...10),
                color: randomColor(from: palette),
                startOpacity: CGFloat.random(in: 0.6...0.95),
                stretch: magnitude <= 9 ? 2.8 : 3.2,
                growDuration: 0.04
            ))
        }

        let ashCount = max(4, shardCount / 2)
        for _ in 0..<ashCount {
            let origin = orientedPoint(
                forward: CGFloat.random(in: -0.06...0.06),
                lateral: CGFloat.random(in: -0.14...0.14),
                base: CGPoint(x: 0.5, y: 0.56)
            )
            let velocity = orientedVelocity(
                forward: CGFloat.random(in: -0.16 ... -0.05),
                lateral: CGFloat.random(in: -0.05...0.05)
            )
            let accel = orientedVelocity(
                forward: -0.09,
                lateral: CGFloat.random(in: -0.01...0.01)
            )
            particles.append(Particle(
                x: origin.x,
                y: origin.y,
                vx: velocity.vx,
                vy: velocity.vy,
                ax: accel.vx,
                ay: accel.vy,
                drag: 0.96,
                birth: now,
                lifetime: Double.random(in: 1.3...2.4),
                size: CGFloat.random(in: 1.5...3.5),
                color: randomColor(from: palette),
                startOpacity: CGFloat.random(in: 0.2...0.45),
                stretch: 1.1,
                growDuration: 0.16
            ))
        }
    }

    private func applyDamageImpact(for magnitude: Int) {
        if magnitude >= 5 {
            let shakeIntensity = CGFloat(min(magnitude, 25)) / 25.0 * (magnitude <= 9 ? 8.0 : 12.0)
            let angle = CGFloat.random(in: 0...(2 * .pi))
            shakeOffset = CGSize(
                width: cos(angle) * shakeIntensity,
                height: sin(angle) * shakeIntensity
            )
            withAnimation(.spring(duration: magnitude <= 9 ? 0.4 : 0.5, bounce: magnitude <= 9 ? 0.3 : 0.35)) {
                shakeOffset = .zero
            }
        }

        guard !reduceMotion, magnitude >= 3 else { return }
        aberrationStrength = magnitude <= 9 ? min(CGFloat(magnitude) / 15.0, 1.0) : 1.0
        withAnimation(.easeOut(duration: magnitude <= 9 ? 0.3 : 0.4)) {
            aberrationStrength = 0
        }
    }

    private func emitDefeatParticles(at now: Date) {
        let collapsePalette = [
            Arcane.bloodRose,
            Color(hex: "#4A0D1B"),
            Color(hex: "#261019"),
            Arcane.void.opacity(0.95)
        ]

        for _ in 0..<14 {
            particles.append(Particle(
                x: 0.5 + CGFloat.random(in: -0.08...0.08),
                y: 0.46 + CGFloat.random(in: -0.06...0.06),
                vx: CGFloat.random(in: -0.08...0.08),
                vy: CGFloat.random(in: 0.18...0.34),
                ax: CGFloat.random(in: -0.015...0.015), ay: 0.18,
                drag: 0.9,
                birth: now,
                lifetime: Double.random(in: 0.8...1.3),
                size: CGFloat.random(in: 3...8),
                color: randomColor(from: collapsePalette),
                startOpacity: CGFloat.random(in: 0.55...0.85),
                stretch: 2.9,
                growDuration: 0.04
            ))
        }

        for _ in 0..<20 {
            particles.append(Particle(
                x: CGFloat.random(in: 0.14...0.86),
                y: CGFloat.random(in: 0.24...0.64),
                vx: CGFloat.random(in: -0.03...0.03),
                vy: CGFloat.random(in: 0.05...0.18),
                ax: CGFloat.random(in: -0.01...0.01), ay: 0.12,
                drag: 0.97,
                birth: now,
                lifetime: Double.random(in: 1.8...3.2),
                size: CGFloat.random(in: 1.5...4.5),
                color: randomColor(from: collapsePalette),
                startOpacity: CGFloat.random(in: 0.25...0.55),
                stretch: 1.2,
                growDuration: 0.12
            ))
        }

        shakeOffset = CGSize(width: 0, height: 10)
        withAnimation(.spring(duration: 0.55, bounce: 0.28)) {
            shakeOffset = .zero
        }

        aberrationStrength = 0.9
        withAnimation(.easeOut(duration: 0.5)) {
            aberrationStrength = 0
        }
    }

    private func emitTurnTransferParticles(incoming: Bool, color: Color, at now: Date) {
        let count = incoming ? 10 : 7
        for _ in 0..<count {
            let origin = incoming
                ? orientedPoint(
                    forward: CGFloat.random(in: 0.24...0.36),
                    lateral: CGFloat.random(in: -0.18...0.18),
                    base: CGPoint(x: 0.5, y: 0.5)
                )
                : orientedPoint(
                    forward: CGFloat.random(in: -0.02...0.04),
                    lateral: CGFloat.random(in: -0.12...0.12),
                    base: CGPoint(x: 0.5, y: 0.5)
                )
            let velocity = orientedVelocity(
                forward: incoming ? CGFloat.random(in: -0.36 ... -0.16) : CGFloat.random(in: 0.16...0.32),
                lateral: CGFloat.random(in: -0.05...0.05)
            )
            let accel = orientedVelocity(
                forward: incoming ? -0.02 : 0.015,
                lateral: CGFloat.random(in: -0.008...0.008)
            )
            particles.append(Particle(
                x: origin.x,
                y: origin.y,
                vx: velocity.vx,
                vy: velocity.vy,
                ax: accel.vx,
                ay: accel.vy,
                drag: incoming ? 0.91 : 0.93,
                birth: now,
                lifetime: Double.random(in: incoming ? 0.7...1.1 : 0.6...0.95),
                size: CGFloat.random(in: incoming ? 2.5...6 : 2...4.5),
                color: color,
                startOpacity: CGFloat.random(in: incoming ? 0.4...0.72 : 0.24...0.45),
                stretch: incoming ? 2.6 : 2.1,
                growDuration: 0.08
            ))
        }
    }

    private func emitPriorityParticles(claiming: Bool, at now: Date) {
        let color = claiming ? Arcane.etherBlue : Arcane.bloodRose
        let count = claiming ? 8 : 6
        for _ in 0..<count {
            let origin = claiming
                ? orientedPoint(
                    forward: CGFloat.random(in: -0.04...0.02),
                    lateral: CGFloat.random(in: -0.08...0.08),
                    base: CGPoint(x: 0.5, y: 0.5)
                )
                : orientedPoint(
                    forward: CGFloat.random(in: 0.24...0.34),
                    lateral: CGFloat.random(in: -0.14...0.14),
                    base: CGPoint(x: 0.5, y: 0.5)
                )
            let velocity = orientedVelocity(
                forward: claiming ? CGFloat.random(in: 0.22...0.4) : CGFloat.random(in: -0.28 ... -0.14),
                lateral: CGFloat.random(in: -0.05...0.05)
            )
            let accel = orientedVelocity(
                forward: claiming ? 0.02 : -0.02,
                lateral: CGFloat.random(in: -0.01...0.01)
            )
            particles.append(Particle(
                x: origin.x,
                y: origin.y,
                vx: velocity.vx,
                vy: velocity.vy,
                ax: accel.vx,
                ay: accel.vy,
                drag: 0.9,
                birth: now,
                lifetime: Double.random(in: 0.45...0.8),
                size: CGFloat.random(in: 2...5),
                color: color,
                startOpacity: CGFloat.random(in: 0.45...0.8),
                stretch: 3.0,
                growDuration: 0.04
            ))
        }
    }

    private func triggerTurnTransfer(incoming: Bool, color: Color) {
        transferIncoming = incoming
        transferColor = color
        transferProgress = 0
        transferOpacity = reduceMotion ? 0.18 : 0.95

        let now = Date()
        emitTurnTransferParticles(incoming: incoming, color: color, at: now)

        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .easeInOut(duration: incoming ? 0.6 : 0.45)) {
            transferProgress = 1
            transferOpacity = 0
        }
    }

    private func triggerPriorityInterrupt(claiming: Bool) {
        interruptClaiming = claiming
        interruptColor = claiming ? Arcane.etherBlue : Arcane.bloodRose
        interruptProgress = 0
        interruptOpacity = reduceMotion ? 0.2 : 1

        let now = Date()
        emitPriorityParticles(claiming: claiming, at: now)

        withAnimation(reduceMotion ? .easeOut(duration: 0.22) : .easeOut(duration: claiming ? 0.38 : 0.32)) {
            interruptProgress = 1
            interruptOpacity = 0
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let _ = updateTileSize(geometry.size)
            let tileShape = RoundedRectangle(cornerRadius: 16, style: .continuous)
            ZStack {
                BattlefieldTileBackgroundView(
                    player: player,
                    edge: edge,
                    intensity: effectiveShaderIntensity,
                    tension: battlefieldEnv.tension,
                    gravity: gravity,
                    breathPhase: breathPhase,
                    touchPosition: touchPosition,
                    rippleOrigin: incomingRipple?.origin,
                    rippleStrength: incomingRipple?.strength ?? 0,
                    rippleTime: incomingRipple?.time ?? 0,
                    isActive: isActive,
                    isEliminated: player.isEliminated,
                    isLeading: tileLifeRaceStatus.isLeader && !tileLifeRaceStatus.sharesLead && tileLifeRaceStatus.aliveCount > 1,
                    isInPeril: tileLifeRaceStatus.perilIntensity >= 0.5
                )

                if !reduceMotion {
                    ParticleCanvasView(particles: $particles)
                }

                if !reduceMotion {
                    TurnTransferOverlay(
                        edge: edge,
                        progress: transferProgress,
                        opacity: transferOpacity,
                        color: transferColor,
                        incoming: transferIncoming
                    )

                    PriorityInterruptOverlay(
                        edge: edge,
                        progress: interruptProgress,
                        opacity: interruptOpacity,
                        color: interruptColor,
                        claiming: interruptClaiming
                    )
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
                        onEdit: onEdit,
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
                    EliminationFractureView(
                        progress: defeatedAppear ? 1.0 : 0.0,
                        playerColor: Arcane.bloodRose
                    )

                    Arcane.void.opacity(defeatedAppear ? 0.78 : 0)
                    LinearGradient(
                        colors: [
                            Color.black.opacity(defeatedAppear ? 0.18 : 0),
                            .clear,
                            Color.black.opacity(defeatedAppear ? 0.36 : 0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    RadialGradient(
                        colors: [
                            Arcane.bloodRose.opacity(defeatedAppear ? 0.08 : 0),
                            Arcane.void.opacity(defeatedAppear ? 0.32 : 0),
                            .clear
                        ],
                        center: UnitPoint(x: 0.5, y: 0.42),
                        startRadius: 0,
                        endRadius: 220
                    )
                    VStack(spacing: 6) {
                        ArcaneGlyph(
                            kind: .defeat,
                            primary: Arcane.bloodRose.opacity(0.7),
                            secondary: Arcane.cream.opacity(0.8),
                            lineWidth: 1.9,
                            ornamentOpacity: 0.12
                        )
                        .frame(width: 34, height: 34)
                        .shadow(color: Arcane.bloodRose.opacity(0.4), radius: 12)
                        Text("DEFEATED")
                            .font(Font.displaySerif(22, bold: true))
                            .tracking(3)
                            .foregroundStyle(Arcane.bloodRose)
                            .shadow(color: Arcane.bloodRose.opacity(0.6), radius: 12)
                        Text(player.defeatMessage)
                            .font(.palatino(13, italic: true))
                            .foregroundStyle(Color(hex: "#C8B4DC").opacity(0.5))
                    }
                    .padding(20)
                    .multilineTextAlignment(.center)
                    .scaleEffect(defeatedAppear ? 1 : 0.88)
                    .opacity(defeatedAppear ? 1 : 0)
                    .offset(y: defeatedAppear ? 0 : -18)
                    .blur(radius: defeatedBlur)
                    .onAppear {
                        if reduceMotion {
                            defeatedAppear = true
                            defeatedBlur = 0
                        } else {
                            withAnimation(.spring(duration: 0.72, bounce: 0.16)) {
                                defeatedAppear = true
                            }
                            withAnimation(.easeOut(duration: 0.65)) {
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
                        ArcaneGlyph(
                            kind: .victory,
                            primary: Arcane.relicGold,
                            secondary: Arcane.cream,
                            lineWidth: 2.1,
                            ornamentOpacity: 0.14
                        )
                        .frame(width: 38, height: 38)
                        .shadow(color: Arcane.relicGold.opacity(0.8), radius: 16)
                        Text("VICTORY")
                            .font(Font.displaySerif(22, bold: true))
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
            .clipShape(tileShape)
            .overlay(
                TileEdgeGlowView(
                    primaryColor: edgeColor,
                    intensity: effectiveShaderIntensity,
                    breathValue: breathValue
                )
                .clipShape(tileShape)
            )
            .shadow(
                color: Arcane.void.opacity(0.22 + Double(currentPriority.shaderIntensity) * 0.1),
                radius: CGFloat(8 + currentPriority.shaderIntensity * 6),
                y: 2
            )
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: isRouletteHighlighted)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: isRouletteWinner)
            .contentShape(tileShape)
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
            .onChange(of: store.state.activePlayerID) { oldValue, newValue in
                guard oldValue != newValue else { return }

                if newValue == player.id {
                    activePulse = true
                    if !reduceMotion {
                        triggerTurnTransfer(incoming: true, color: Arcane.violet)
                    }
                }

                if oldValue == player.id && newValue != player.id {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) {
                        activePulse = false
                    }
                    if !reduceMotion {
                        triggerTurnTransfer(
                            incoming: false,
                            color: Color(hex: player.theme.primaryHex).scaledSaturation(1.1)
                        )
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
                emitLifeChangeParticles(delta: delta, magnitude: magnitude, at: now)
                if !isGain {
                    applyDamageImpact(for: magnitude)
                }

                // Milestones
                let newMilestone = milestoneAfterLifeChange(
                    oldValue: oldValue,
                    newValue: newValue,
                    delta: delta
                )
                if let milestone = newMilestone {
                    withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
                        activeMilestone = milestone
                    }
                    switch milestone {
                    case .surge: store.playFeedback(.success)
                    case .exposed: store.playFeedback(.warning)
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
                guard oldValue != newValue else { return }

                if let newValue {
                    if newValue == player.id {
                        battlefieldEnv.emitRipple(fromSeat: player.seat, damage: 10)
                        if !reduceMotion {
                            triggerPriorityInterrupt(claiming: true)
                        }
                    } else if store.state.activePlayerID == player.id {
                        if !reduceMotion {
                            triggerPriorityInterrupt(claiming: false)
                        }
                    }
                } else if oldValue != nil, store.state.activePlayerID == player.id {
                    if !reduceMotion {
                        triggerTurnTransfer(incoming: true, color: Arcane.violet.opacity(0.9))
                    }
                }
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
                emitDefeatParticles(at: now)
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
            let origin = orientedPoint(
                forward: CGFloat.random(in: -0.42 ... -0.24),
                lateral: CGFloat.random(in: -0.38...0.38),
                base: CGPoint(x: 0.5, y: 0.5)
            )
            let velocity = orientedVelocity(
                forward: CGFloat.random(in: 0.03...0.08),
                lateral: CGFloat.random(in: -0.02...0.02)
            )
            let plife: Double = .random(in: 3...5)
            let psize: CGFloat = .random(in: 3...6)
            let popacity: CGFloat = .random(in: 0.25...0.45)
            let accel = orientedVelocity(
                forward: 0.005,
                lateral: CGFloat.random(in: -0.008...0.008)
            )
            let particle = Particle(
                x: origin.x, y: origin.y,
                vx: velocity.vx, vy: velocity.vy,
                ax: accel.vx, ay: accel.vy,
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
