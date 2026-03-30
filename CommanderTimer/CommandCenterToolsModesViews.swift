import SwiftUI

// MARK: - ToolsView

struct ToolsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var dieSides = 20.0
    @State private var quantity = 1.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Dice & Coin", subtitle: "D4 through D20, high roll, and quick coin flips") {
                    VStack(spacing: 14) {
                        HStack(spacing: 10) {
                            MetricPill(title: "Sides", value: "d\(Int(dieSides))")
                            MetricPill(title: "Qty", value: "\(Int(quantity))")
                        }

                        Slider(value: $dieSides, in: 4...20, step: 2)
                            .tint(Arcane.violet)
                        Text("Die sides: d\(Int(dieSides))")
                            .font(.caption)
                            .foregroundStyle(Arcane.mist)

                        Slider(value: $quantity, in: 1...6, step: 1)
                            .tint(Arcane.violet)
                        Text("Quantity: \(Int(quantity))")
                            .font(.caption)
                            .foregroundStyle(Arcane.mist)

                        HStack(spacing: 12) {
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
                        HStack(spacing: 10) {
                            MetricPill(title: "Game", value: store.formattedDuration(store.gameElapsed()))
                            MetricPill(title: "Turn", value: store.formattedDuration(store.currentTurnElapsed()))
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }

                        HStack(spacing: 12) {
                            Button(store.state.gameClock.runningSince == nil ? "Start Game Clock" : "Pause Game Clock") {
                                store.toggleGameClock()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button(store.state.chessClock.isRunning ? "Pause Chess Clock" : "Resume Chess Clock") {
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
                            Toggle("Enabled", isOn: Binding(get: {
                                deck.isEnabled
                            }, set: { _ in
                                store.toggleMode(kind)
                            }))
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
                            } else {
                                Text("No card revealed yet.")
                                    .font(.palatino(14, italic: true))
                                    .foregroundStyle(Arcane.faded)
                            }

                            HStack(spacing: 12) {
                                Button(deck.cards.isEmpty && deck.currentCard == nil ? "Load Deck" : "Draw") {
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
        .alert("Deck Load Failed", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "The requested deck could not be loaded.")
        }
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
