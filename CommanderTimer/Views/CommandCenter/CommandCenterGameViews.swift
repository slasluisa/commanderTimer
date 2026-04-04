import SwiftUI

// MARK: - GameCenterView

struct GameCenterView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var clockTicker: ClockTicker
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let onEditPlayer: (PlayerState) -> Void
    private let uiTestGameSection = ProcessInfo.processInfo.environment["COMMANDER_TIMER_UI_TEST_GAME_SECTION"]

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
        ScrollViewReader { proxy in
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
                            CommandCenterTokenAssignmentSection(
                                glyph: .monarch,
                                label: "Monarch",
                                tint: Arcane.relicGold,
                                players: store.state.players,
                                currentID: store.state.tokens.monarchID,
                                onSelect: { store.setMonarch($0) }
                            )

                            Divider().background(Color.white.opacity(0.08))

                            CommandCenterTokenAssignmentSection(
                                glyph: .initiative,
                                label: "Initiative",
                                tint: Arcane.etherBlue,
                                players: store.state.players,
                                currentID: store.state.tokens.initiativeID,
                                onSelect: { store.setInitiative($0) }
                            )

                            Divider().background(Color.white.opacity(0.08))

                            HStack {
                                ArcaneGlyph(
                                    kind: store.state.tokens.dayNight == .night ? .night : .day,
                                    primary: store.state.tokens.dayNight == .night ? Arcane.lavender : Arcane.relicGold,
                                    secondary: Arcane.cream,
                                    lineWidth: 1.5,
                                    ornamentOpacity: 0.08
                                )
                                .frame(width: 18, height: 18)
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
                    .id("command-center-game-section-tokens")

                    SectionCard(title: "Players", subtitle: "Life totals and player management") {
                        VStack(spacing: 12) {
                            Stepper(
                                "Players: \(store.state.players.count)",
                                value: Binding(
                                    get: { store.state.players.count },
                                    set: { store.setPlayerCount($0) }
                                ),
                                in: AppSettings.supportedPlayerCounts
                            )
                            .foregroundStyle(Arcane.cream)

                            ForEach(store.state.players) { player in
                                Button {
                                    onEditPlayer(player)
                                } label: {
                                    CommandCenterPlayerRow(
                                        player: player,
                                        isActive: store.activePlayer?.id == player.id,
                                        showLifeRace: store.state.isGameStarted,
                                        players: store.state.players,
                                        startingLife: store.state.settings.startingLife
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
            .accessibilityIdentifier("command-center-game-scroll")
            .onAppear {
                guard uiTestGameSection == "tokens" else { return }
                DispatchQueue.main.async {
                    proxy.scrollTo("command-center-game-section-tokens", anchor: .top)
                }
            }
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}

private struct CommandCenterPlayerRow: View {
    let player: PlayerState
    let isActive: Bool
    let showLifeRace: Bool
    let players: [PlayerState]
    let startingLife: Int

    private var lifeStatus: LifeRaceStatus {
        LifeRaceStatus.resolve(for: player.id, in: players, startingLife: startingLife)
    }

    private var accent: Color {
        if player.isEliminated {
            return Arcane.bloodRose
        }
        if isActive {
            return Arcane.violet
        }
        if lifeStatus.aheadIntensity > max(lifeStatus.behindIntensity, lifeStatus.perilIntensity) {
            return Arcane.relicGold
        }
        if max(lifeStatus.behindIntensity, lifeStatus.perilIntensity) > 0.2 {
            return Arcane.bloodRose
        }
        return Arcane.lavender
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(accent.opacity(player.isEliminated ? 0.75 : 0.92))
                .frame(width: 4, height: 42)
                .shadow(color: accent.opacity(0.35), radius: 5)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(player.name)
                        .font(.georgia(15, bold: true))
                        .foregroundStyle(Arcane.cream)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    if showLifeRace, !player.isEliminated {
                        if let badgeText = lifeStatus.badgeText {
                            LifeRaceBadge(text: badgeText, tone: lifeStatus.badgeTone)
                        }
                    }
                }

                Text(player.isEliminated ? "ELIMINATED" : (isActive ? "ACTIVE PLAYER" : "OPEN PLAYER"))
                    .font(.chrome(8, weight: .black))
                    .tracking(1.6)
                    .foregroundStyle(accent.opacity(0.78))
            }

            Spacer()

            Text("\(player.life)")
                .font(.georgia(24, bold: true))
                .monospacedDigit()
                .foregroundStyle(player.life <= 5 ? Arcane.bloodRose : Arcane.cream)
                .shadow(color: accent.opacity(0.24), radius: 8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Arcane.dusk.opacity(0.96),
                            Arcane.obsidian.opacity(0.9)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            accent.opacity(0.22),
                            Color.white.opacity(0.05),
                            Arcane.void.opacity(0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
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
