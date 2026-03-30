import SwiftUI

// MARK: - GameCenterView

struct GameCenterView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var clockTicker: ClockTicker
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let onEditPlayer: (PlayerState) -> Void

    private var shouldStackMetrics: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    private var gameDurationLabel: String {
        store.formattedDuration(store.gameElapsed(at: clockTicker.now))
    }

    private var turnDurationLabel: String {
        store.formattedDuration(store.currentTurnElapsed(at: clockTicker.now))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Match", subtitle: "Active player, game clock, and turn timer") {
                    VStack(spacing: 14) {
                        AdaptiveStack(isVertical: shouldStackMetrics, spacing: 10) {
                            MetricPill(title: "Game", value: gameDurationLabel)
                            MetricPill(title: "Turn", value: turnDurationLabel)
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }

                        AdaptiveStack(isVertical: shouldStackMetrics, spacing: 12) {
                            Button(UXCopy.passTurn) {
                                store.advanceTurn()
                            }
                            .buttonStyle(ArcaneButtonStyle())
                            .frame(minHeight: 44)
                            .accessibilityHint("Ends the current turn and moves to the next player.")
                            .accessibilityIdentifier("game-pass-turn-button")

                            Button(UXCopy.clockAction(isRunning: store.state.chessClock.isRunning)) {
                                store.toggleChessClock()
                            }
                            .buttonStyle(GhostButtonStyle())
                            .frame(minHeight: 44)
                            .accessibilityHint(
                                store.state.chessClock.isRunning
                                    ? "Stops the active chess clock." : "Restarts the active chess clock."
                            )
                            .accessibilityIdentifier("game-clock-toggle")
                        }
                    }
                }

                SectionCard(title: "Tokens", subtitle: "Monarch, initiative, and day/night cycle") {
                    VStack(alignment: .leading, spacing: 12) {
                        tokenRow(
                            icon: "crown.fill",
                            label: "Monarch",
                            tint: Arcane.relicGold,
                            currentID: store.state.tokens.monarchID,
                            onSelect: { store.setMonarch($0) }
                        )

                        Divider().background(Color.white.opacity(0.08))

                        tokenRow(
                            icon: "shield.lefthalf.filled",
                            label: "Initiative",
                            tint: Arcane.etherBlue,
                            currentID: store.state.tokens.initiativeID,
                            onSelect: { store.setInitiative($0) }
                        )

                        Divider().background(Color.white.opacity(0.08))

                        HStack {
                            Image(systemName: store.state.tokens.dayNight == .night ? "moon.fill" : "sun.max.fill")
                                .foregroundStyle(
                                    store.state.tokens.dayNight == .night ? Arcane.lavender : Arcane.relicGold)
                            Text("Day / Night")
                                .font(.georgia(14, bold: true))
                                .foregroundStyle(Arcane.cream)
                            Spacer()
                            if store.state.tokens.dayNight != .none {
                                Text(store.state.tokens.dayNight == .day ? "Day" : "Night")
                                    .font(.georgia(14))
                                    .foregroundStyle(
                                        store.state.tokens.dayNight == .day ? Arcane.relicGold : Arcane.lavender
                                    )
                                    .accessibilityIdentifier("token-day-night-state")
                            }
                        }
                        HStack(spacing: 12) {
                            Button(store.state.tokens.dayNight == .none ? "Set Day" : "Toggle") {
                                store.toggleDayNight()
                            }
                            .buttonStyle(ArcaneButtonStyle())
                            .frame(minHeight: 44)
                            .accessibilityLabel(store.state.tokens.dayNight == .none ? "Set day" : "Toggle day night")
                            .accessibilityHint("Updates the shared day and night state.")
                            .accessibilityIdentifier("token-day-night-toggle")

                            if store.state.tokens.dayNight != .none {
                                Button("Clear") {
                                    store.clearDayNight()
                                }
                                .buttonStyle(GhostButtonStyle())
                                .frame(minHeight: 44)
                                .accessibilityHint("Removes the current day and night state.")
                                .accessibilityIdentifier("token-day-night-clear")
                            }
                        }
                    }
                }

                SectionCard(title: "Players", subtitle: "Life totals and player management") {
                    VStack(spacing: 12) {
                        Stepper(
                            "Players: \(store.state.players.count)",
                            value: Binding(
                                get: { store.state.players.count },
                                set: { store.setPlayerCount($0) }
                            ),
                            in: 2...10
                        )
                        .foregroundStyle(Arcane.cream)

                        ForEach(store.state.players) { player in
                            Button {
                                onEditPlayer(player)
                            } label: {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(store.activePlayer?.id == player.id ? Arcane.violet : Color.clear)
                                        .overlay(
                                            Circle()
                                                .stroke(
                                                    store.activePlayer?.id == player.id
                                                        ? Arcane.violet.opacity(0.5) : Color.white.opacity(0.15),
                                                    lineWidth: 1
                                                )
                                        )
                                        .frame(width: 8, height: 8)
                                        .shadow(
                                            color: Arcane.violet.opacity(store.activePlayer?.id == player.id ? 0.8 : 0),
                                            radius: 4)

                                    Text(player.name)
                                        .font(.georgia(15))
                                        .foregroundStyle(Arcane.cream)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)

                                    Spacer()

                                    Text("\(player.life)")
                                        .font(.georgia(22, bold: true))
                                        .monospacedDigit()
                                        .foregroundStyle(player.life <= 5 ? Arcane.bloodRose : Arcane.lavender)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .accessibilityLabel(player.name)
                            .accessibilityValue(
                                Text(
                                    "\(player.life) life\(store.activePlayer?.id == player.id ? ", active player" : "")"
                                )
                            )
                            .accessibilityHint("Opens player details.")
                            .accessibilityIdentifier("player-row-\(player.seat)")
                        }
                    }
                }

                SectionCard(title: "Reset", subtitle: "Start a fresh game with current settings") {
                    Button(UXCopy.newGame) {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            store.resetGame()
                        }
                    }
                    .buttonStyle(DestructiveButtonStyle())
                    .frame(minHeight: 44)
                    .accessibilityHint("Resets the current match and keeps the current settings.")
                    .accessibilityIdentifier("game-new-game-button")
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }

    @ViewBuilder
    private func tokenRow(
        icon: String, label: String, tint: Color, currentID: UUID?, onSelect: @escaping (UUID) -> Void
    ) -> some View {
        let alivePlayers = store.state.players.filter { !$0.isEliminated }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(label)
                    .font(.georgia(14, bold: true))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                if let currentID, let name = store.state.players.first(where: { $0.id == currentID })?.name {
                    Text(name)
                        .font(.georgia(14))
                        .foregroundStyle(tint)
                        .accessibilityIdentifier("token-\(label.lowercased())-current")
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(alivePlayers) { player in
                    Button {
                        onSelect(player.id)
                    } label: {
                        Text(player.name)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(currentID == player.id ? Arcane.void : Arcane.cream)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                currentID == player.id ? tint : Arcane.dusk,
                                in: Capsule()
                            )
                            .overlay(Capsule().stroke(tint.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                    .accessibilityLabel("\(label): \(player.name)")
                    .accessibilityHint(
                        currentID == player.id
                            ? "\(player.name) already has \(label.lowercased())."
                            : "Assigns \(label.lowercased()) to \(player.name)."
                    )
                    .accessibilityIdentifier("token-\(label.lowercased())-player-\(player.seat)")
                }
            }
        }
    }
}

// MARK: - GameLogView

struct GameLogView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Combat Log", subtitle: "Life changes, damage, eliminations, and turn events") {
                    VStack(alignment: .leading, spacing: 8) {
                        if store.state.gameLog.isEmpty {
                            Text("No events yet. Start playing to see the log.")
                                .font(.palatino(14, italic: true))
                                .foregroundStyle(Arcane.faded)
                        } else {
                            ForEach(store.state.gameLog) { entry in
                                HStack(alignment: .top, spacing: 10) {
                                    Text("T\(entry.turnNumber)")
                                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                                        .foregroundStyle(Arcane.violet)
                                        .frame(width: 30, alignment: .trailing)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.message)
                                            .font(.georgia(13))
                                            .foregroundStyle(Arcane.cream)
                                        Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                            .font(.caption2)
                                            .foregroundStyle(Arcane.faded)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}
