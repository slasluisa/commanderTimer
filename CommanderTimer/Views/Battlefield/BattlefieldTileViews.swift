import SwiftUI

// MARK: - BattlefieldTile

struct BattlefieldTile: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var clockTicker: ClockTicker
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var activePulse = false
    @State private var clockPulse = false
    @State private var lifeFlash = false
    @State private var lifeDelta: Int = 0
    @State private var showDelta = false
    @State private var defeatedAppear = false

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

    private var hasTokenBadge: Bool {
        store.state.tokens.monarchID == player.id || store.state.tokens.initiativeID == player.id
    }

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                BattlefieldTileBackgroundView(player: player)

                RadialGradient(
                    colors: [Color.white.opacity(0.08), Color.clear],
                    center: UnitPoint(x: 0.4, y: 0.3),
                    startRadius: 0,
                    endRadius: geometry.size.width * 0.6
                )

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
                    normalModeOverlays
                }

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
                        lineWidth: isRouletteWinner
                            ? 3
                            : isRouletteHighlighted
                                ? 2.5
                                : isClockCritical ? 2.5 : isClockLow ? 2 : isActive && !isRouletteRunning ? 2.5 : 0.5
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
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: isRouletteHighlighted)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: isRouletteWinner)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .onLongPressGesture(minimumDuration: 0.45, perform: onEdit)
            .accessibilityAction(named: "Edit Player") {
                onEdit()
            }
            .onChange(of: isActive) { _, active in
                if active {
                    if reduceMotion {
                        activePulse = true
                    } else {
                        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                            activePulse = true
                        }
                    }
                } else {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
                        activePulse = false
                    }
                }
            }
            .onChange(of: player.life) { oldValue, newValue in
                let delta = newValue - oldValue
                guard delta != 0 else { return }
                lifeDelta = delta
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                    lifeFlash = true
                    showDelta = true
                }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4).delay(0.15)) {
                    lifeFlash = false
                }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3).delay(1.2)) {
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
        }
    }

    @ViewBuilder
    private var normalModeOverlays: some View {
        if showDelta {
            Text(lifeDelta > 0 ? "+\(lifeDelta)" : "\(lifeDelta)")
                .font(.system(size: 14, weight: .black).monospacedDigit())
                .foregroundStyle(lifeDelta > 0 ? Arcane.etherBlue : Arcane.bloodRose)
                .shadow(color: (lifeDelta > 0 ? Arcane.etherBlue : Arcane.bloodRose).opacity(0.5), radius: 8)
                .transition(
                    .asymmetric(
                        insertion: .scale(scale: 0.5).combined(with: .opacity),
                        removal: .opacity
                    )
                )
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

        if lifeFlash {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    lifeDelta > 0
                        ? Arcane.etherBlue.opacity(0.08)
                        : Arcane.bloodRose.opacity(0.1)
                )
                .allowsHitTesting(false)
        }

        if isClockCritical {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Arcane.bloodRose.opacity(clockPulse ? 0.12 : 0.04))
                .allowsHitTesting(false)
        } else if isClockLow {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Arcane.relicGold.opacity(0.06))
                .allowsHitTesting(false)
        }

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
    }
}
