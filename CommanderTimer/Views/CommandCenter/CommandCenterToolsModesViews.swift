import SwiftUI

// MARK: - ToolsView

struct ToolsView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var clockTicker: ClockTicker
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var dieSides = 20.0
    @State private var quantity = 1.0

    private var shouldStackActions: Bool {
        horizontalSizeClass == .compact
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
                SectionCard(title: "Dice & Coin", subtitle: "D4 through D20, high roll, and quick coin flips") {
                    VStack(spacing: 14) {
                        AdaptiveStack(isVertical: shouldStackActions, spacing: 10) {
                            MetricPill(title: "Sides", value: "d\(Int(dieSides))")
                            MetricPill(title: "Qty", value: "\(Int(quantity))")
                        }

                        ArcaneSliderRow(
                            label: "Die sides", valueText: "d\(Int(dieSides))", value: $dieSides, range: 4...20, step: 2
                        )
                        ArcaneSliderRow(
                            label: "Quantity", valueText: "\(Int(quantity))", value: $quantity, range: 1...6, step: 1)

                        AdaptiveStack(isVertical: shouldStackActions, spacing: 12) {
                            Button("Roll Dice") {
                                store.rollDice(sides: Int(dieSides), quantity: Int(quantity))
                            }
                            .buttonStyle(ArcaneButtonStyle())

                            Button("High Roll") {
                                store.highRoll()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button("Coin Flip") {
                                store.flipCoin()
                            }
                            .buttonStyle(GhostButtonStyle())
                        }
                    }
                }

                SectionCard(title: "Timers", subtitle: "Game stopwatch, current turn, and speed-chess player banks") {
                    VStack(alignment: .leading, spacing: 12) {
                        AdaptiveStack(isVertical: shouldStackActions, spacing: 10) {
                            MetricPill(title: "Game", value: gameDurationLabel)
                            MetricPill(title: "Turn", value: turnDurationLabel)
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }

                        AdaptiveStack(isVertical: shouldStackActions, spacing: 12) {
                            Button(UXCopy.gameClockAction(isRunning: store.state.gameClock.runningSince != nil)) {
                                store.toggleGameClock()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button(UXCopy.clockAction(isRunning: store.state.chessClock.isRunning)) {
                                store.toggleChessClock()
                            }
                            .buttonStyle(ArcaneButtonStyle())
                        }
                    }
                }

                SectionCard(title: "History", subtitle: "Latest dice rolls, flips, and timer events") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(store.state.toolHistory) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.message)
                                    .font(.georgia(14))
                                    .foregroundStyle(Arcane.mist)
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(Arcane.faded)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                            )
                        }
                        if store.state.toolHistory.isEmpty {
                            Text("No rolls yet.")
                                .font(.palatino(14, italic: true))
                                .foregroundStyle(Arcane.faded)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}

// MARK: - ModesView

struct ModesView: View {
    @EnvironmentObject private var store: GameStore
    @StateObject private var viewModel = ModesViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(ModeKind.allCases) { kind in
                    let deck = currentDeck(for: kind)

                    SectionCard(title: kind.title, subtitle: kind.subtitle) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(
                                "Enabled",
                                isOn: Binding(
                                    get: {
                                        deck.isEnabled
                                    },
                                    set: { _ in
                                        store.toggleMode(kind)
                                    })
                            )
                            .tint(Arcane.violet)
                            .foregroundStyle(Arcane.cream)

                            if let currentCard = deck.currentCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(currentCard.title)
                                        .font(.georgia(16, bold: true))
                                        .foregroundStyle(Arcane.cream)
                                    if !currentCard.subtitle.isEmpty {
                                        Text(currentCard.subtitle)
                                            .font(.system(size: 13))
                                            .foregroundStyle(Arcane.mist)
                                    }
                                    if !currentCard.detail.isEmpty {
                                        Text(currentCard.detail)
                                            .font(.palatino(14))
                                            .foregroundStyle(Arcane.lavender)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Arcane.violet.opacity(0.3), lineWidth: 1)
                                )
                            } else if viewModel.isLoading(kind) {
                                AsyncStateCard(
                                    icon: "sparkles.rectangle.stack",
                                    title: "Loading \(kind.title)",
                                    message: "Fetching the deck and preparing the first draw.",
                                    showsProgress: true
                                )
                            } else if let errorMessage = viewModel.errorMessage(for: kind) {
                                AsyncStateCard(
                                    icon: "wifi.exclamationmark",
                                    title: "\(kind.title) Unavailable",
                                    message: errorMessage,
                                    actionTitle: "Try Again",
                                    action: {
                                        viewModel.retryLoad(kind, store: store)
                                    }
                                )
                            } else if deck.cards.isEmpty {
                                AsyncStateCard(
                                    icon: "sparkles.rectangle.stack",
                                    title: "Deck Not Loaded",
                                    message: "Load the \(kind.title) deck before drawing cards.",
                                    actionTitle: UXCopy.loadDeck,
                                    action: {
                                        viewModel.retryLoad(kind, store: store)
                                    }
                                )
                            } else {
                                AsyncStateCard(
                                    icon: "rectangle.stack.fill",
                                    title: "Deck Ready",
                                    message: "The deck is ready. Draw a card to reveal the first card."
                                )
                            }

                            HStack(spacing: 12) {
                                Button(
                                    viewModel.isLoading(kind)
                                        ? "Loading..."
                                        : (deck.cards.isEmpty && deck.currentCard == nil
                                            ? UXCopy.loadDeck : UXCopy.drawCard)
                                ) {
                                    viewModel.loadOrDraw(kind, store: store)
                                }
                                .buttonStyle(ArcaneButtonStyle())
                                .disabled(viewModel.isLoading(kind))
                                .accessibilityIdentifier("mode-primary-action-\(kind.rawValue)")

                                Button("Reshuffle") {
                                    store.reshuffleMode(kind)
                                }
                                .buttonStyle(GhostButtonStyle())
                                .accessibilityIdentifier("mode-reshuffle-\(kind.rawValue)")
                            }

                            Text("Deck \(deck.cards.count) • Discard \(deck.discard.count)")
                                .font(.caption)
                                .foregroundStyle(Arcane.faded)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Color.clear)
    }

    private func currentDeck(for kind: ModeKind) -> ModeDeck {
        switch kind {
        case .planechase:
            return store.state.modes.planechase
        case .archenemy:
            return store.state.modes.archenemy
        case .bounty:
            return store.state.modes.bounty
        }
    }
}
