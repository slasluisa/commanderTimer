import SwiftUI

// MARK: - LiveBadge

struct LiveBadge: View {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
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
            if accessibilityReduceMotion {
                pulse = true
            } else {
                withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - RotatedLifeFace

struct RotatedLifeFace: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    let player: PlayerState
    let edge: TableEdge
    let isActive: Bool
    let isGameStarted: Bool
    let remainingSeconds: TimeInterval
    let onManualLife: () -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void
    let onCommanderDamage: () -> Void
    let onTakePriority: () -> Void
    let onReleasePriority: () -> Void

    private var clockString: String {
        store.formattedDuration(remainingSeconds)
    }

    private var isClockLow: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 60
    }

    private var isClockCritical: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 15
    }

    private var hasPriority: Bool {
        store.state.priorityPlayerID == player.id
    }

    private var canTakePriority: Bool {
        isGameStarted && !isActive && !player.isEliminated && store.state.priorityPlayerID == nil
    }

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    var body: some View {
        VStack(spacing: 4) {
            Spacer()

            HStack(alignment: .center) {
                Text(player.name)
                    .font(Font.georgia(14, bold: true))
                    .foregroundStyle(Arcane.cream)
                    .lineLimit(1)

                if !player.isEliminated {
                    Button(action: onCommanderDamage) {
                        Image(systemName: "shield.lefthalf.filled.slash")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Arcane.bloodRose.opacity(0.7))
                            .frame(width: 28, height: 28)
                            .background(Arcane.bloodRose.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(Arcane.bloodRose.opacity(0.25), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Track commander damage for \(player.name)")
                    .accessibilityIdentifier("commander-damage-button-\(player.seat)")
                }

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

            if isGameStarted && store.state.chessClock.isEnabled {
                Text(clockString)
                    .font(Font.georgia(42, bold: true))
                    .minimumScaleFactor(0.3)
                    .lineLimit(1)
                    .monospacedDigit()
                    .foregroundStyle(
                        isClockCritical ? Arcane.bloodRose : isClockLow ? Arcane.relicGold : Arcane.lavender
                    )
                    .shadow(
                        color: isClockCritical
                            ? Arcane.bloodRose.opacity(0.5)
                            : isClockLow ? Arcane.relicGold.opacity(0.4) : Arcane.violet.opacity(0.3),
                        radius: 12
                    )
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityLabel("\(player.name) chess clock")
                    .accessibilityValue(Text(clockString))
            }

            HStack(spacing: 16) {
                LifeAdjustButton(
                    symbol: "minus",
                    accessibilityLabel: "Decrease \(player.name) life",
                    accessibilityHint: "Double tap to lose 1 life. Long press to lose 10."
                ) {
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
                            player.life <= 0 ? Arcane.bloodRose : player.life <= 5 ? Arcane.relicGold : Arcane.cream
                        )
                        .shadow(color: Arcane.violet.opacity(0.5), radius: 16)
                        .contentTransition(reduceMotion ? .identity : .numericText())
                        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: player.life)
                }
                .buttonStyle(.plain)
                .frame(minWidth: 88, minHeight: 88)
                .accessibilityIdentifier("life-total-button-\(player.seat)")
                .accessibilityLabel("\(player.name) life total")
                .accessibilityValue(Text("\(player.life)"))
                .accessibilityHint("Opens manual life entry.")

                LifeAdjustButton(
                    symbol: "plus",
                    accessibilityLabel: "Increase \(player.name) life",
                    accessibilityHint: "Double tap to gain 1 life. Long press to gain 10."
                ) {
                    store.adjustLife(for: player.id, by: 1)
                } onLongPress: {
                    store.adjustLife(for: player.id, by: 10)
                }
            }

            if isActive {
                if !isGameStarted {
                    Button(action: onStartGame) {
                        Text(UXCopy.startGame)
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
                    .frame(minHeight: 44)
                    .accessibilityLabel("Start game")
                    .accessibilityHint("Begins the match with \(player.name) taking the first turn.")
                    .accessibilityIdentifier("start-game-button-\(player.seat)")
                } else {
                    Button(action: onPassTurn) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.system(size: 14, weight: .semibold))
                            Text(UXCopy.passTurn)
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
                    .frame(minHeight: 44)
                    .accessibilityLabel("Pass turn")
                    .accessibilityHint("Ends \(player.name)'s turn and advances to the next player.")
                    .accessibilityIdentifier("pass-turn-button-\(player.seat)")
                }
            } else if hasPriority {
                Button(action: onReleasePriority) {
                    HStack(spacing: 6) {
                        Image(systemName: "hand.raised.slash.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Release Priority")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(Arcane.cream)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Arcane.bloodRose.opacity(0.35),
                        in: Capsule()
                    )
                    .overlay(Capsule().stroke(Arcane.bloodRose.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityLabel("Release priority")
                .accessibilityHint("Stops \(player.name)'s priority and returns the clock to the active player.")
                .accessibilityIdentifier("release-priority-button-\(player.seat)")
            } else if canTakePriority {
                Button(action: onTakePriority) {
                    HStack(spacing: 6) {
                        Image(systemName: "hand.raised.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Priority")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(Arcane.etherBlue)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Arcane.etherBlue.opacity(0.15),
                        in: Capsule()
                    )
                    .overlay(Capsule().stroke(Arcane.etherBlue.opacity(0.3), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityLabel("Take priority")
                .accessibilityHint("Starts \(player.name)'s clock while acting on another player's turn.")
                .accessibilityIdentifier("take-priority-button-\(player.seat)")
            }

            Spacer()
        }
        .rotationEffect(.degrees(edge.rotation))
    }
}

// MARK: - LifeAdjustButton

struct LifeAdjustButton: View {
    let symbol: String
    let accessibilityLabel: String
    let accessibilityHint: String
    let action: () -> Void
    let onLongPress: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.78))
                .frame(width: 56, height: 56)
                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                onLongPress()
            }
        )
    }
}
