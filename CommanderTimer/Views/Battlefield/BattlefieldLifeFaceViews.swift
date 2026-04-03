import SwiftUI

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

                if isActive && !isGameStarted {
                    Text("FIRST")
                        .font(.chrome(9, weight: .black))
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
                    .font(Font.instrument(38))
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
                            .font(.chrome(13, weight: .black))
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
                                .font(.chrome(15, weight: .bold))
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
                            .font(.chrome(13, weight: .bold))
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
                            .font(.chrome(13, weight: .bold))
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

            if !player.isEliminated && isGameStarted {
                Button(action: onCommanderDamage) {
                    HStack(spacing: 6) {
                        Image(systemName: "shield.lefthalf.filled.slash")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Commander Damage")
                            .font(.chrome(12, weight: .bold))
                    }
                    .foregroundStyle(Arcane.bloodRose.opacity(0.85))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        Arcane.bloodRose.opacity(0.12),
                        in: Capsule()
                    )
                    .overlay(Capsule().stroke(Arcane.bloodRose.opacity(0.3), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Track commander damage for \(player.name)")
                .accessibilityIdentifier("commander-damage-button-\(player.seat)")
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

    @State private var didLongPress = false
    private var accent: Color {
        symbol == "plus" ? Arcane.etherBlue : Arcane.bloodRose
    }

    var body: some View {
        Button {
            if didLongPress {
                didLongPress = false
            } else {
                action()
            }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Arcane.cream.opacity(0.84))
                .frame(width: 56, height: 56)
        }
        .buttonStyle(LifeAdjustButtonStyle(accent: accent))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                didLongPress = true
                onLongPress()
            }
        )
    }
}

struct LifeAdjustButtonStyle: ButtonStyle {
    let accent: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Arcane.obsidian.opacity(configuration.isPressed ? 0.96 : 0.88),
                                Arcane.void.opacity(configuration.isPressed ? 0.94 : 0.84)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                accent.opacity(configuration.isPressed ? 0.55 : 0.18),
                                Color.white.opacity(configuration.isPressed ? 0.12 : 0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(accent.opacity(configuration.isPressed ? 0.16 : 0.04))
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .shadow(color: accent.opacity(configuration.isPressed ? 0.22 : 0.08), radius: configuration.isPressed ? 8 : 4)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
