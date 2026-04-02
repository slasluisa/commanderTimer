import PhotosUI
import SwiftUI

// MARK: - SettingsView

struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var startingLife: Double = 40
    @State private var defaultPlayers: Double = 4
    @State private var defaultChessMinutes: Double = 20
    @State private var poisonThreshold: Double = 10
    @State private var commanderDamageThreshold: Double = 21
    @State private var completedFlow = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Defaults", subtitle: "Starting conditions for each new game") {
                    VStack(spacing: 14) {
                        ArcaneSliderRow(
                            label: "Starting life", valueText: "\(Int(startingLife))", value: $startingLife,
                            range: 20...60, step: 5)
                        Divider().background(Color.white.opacity(0.08))
                        ArcaneSliderRow(
                            label: "Default players", valueText: "\(Int(defaultPlayers))", value: $defaultPlayers,
                            range: Double(AppSettings.supportedPlayerCounts.lowerBound)...Double(AppSettings.supportedPlayerCounts.upperBound), step: 1)
                        Divider().background(Color.white.opacity(0.08))
                        ArcaneSliderRow(
                            label: "Chess clock (min)", valueText: "\(Int(defaultChessMinutes))",
                            value: $defaultChessMinutes, range: 1...60, step: 1)
                    }
                }

                SectionCard(title: "Elimination Rules", subtitle: "Auto-eliminate when thresholds are reached") {
                    VStack(spacing: 14) {
                        Toggle(
                            "Eliminate at 0 life",
                            isOn: Binding(
                                get: { store.state.settings.autoEliminateOnZeroLife },
                                set: { store.setAutoEliminateOnZeroLife($0) }
                            )
                        )
                        .tint(Arcane.violet)
                        .foregroundStyle(Arcane.cream)

                        Divider().background(Color.white.opacity(0.08))
                        ArcaneSliderRow(
                            label: "Poison threshold", valueText: "\(Int(poisonThreshold))", value: $poisonThreshold,
                            range: 1...20, step: 1)
                        Divider().background(Color.white.opacity(0.08))
                        ArcaneSliderRow(
                            label: "Commander damage threshold", valueText: "\(Int(commanderDamageThreshold))",
                            value: $commanderDamageThreshold, range: 1...40, step: 1)
                    }
                }

                SectionCard(title: "Sound", subtitle: "Toggle sound effects on or off") {
                    Toggle(
                        "Sound effects",
                        isOn: Binding(
                            get: { store.state.settings.soundEnabled },
                            set: { store.setSoundEnabled($0) }
                        )
                    )
                    .tint(Arcane.violet)
                    .foregroundStyle(Arcane.cream)
                }

                SectionCard(title: "Actions", subtitle: "Apply configuration or start fresh") {
                    HStack(spacing: 12) {
                        Button("Apply Defaults") {
                            completedFlow = true
                            DiagnosticsCenter.shared.completeFlow("settings", metadata: ["action": "apply_defaults"])
                            store.setStartingLife(Int(startingLife))
                            store.setDefaultPlayerCountSetting(Int(defaultPlayers))
                            store.setChessMinutes(defaultChessMinutes)
                            store.setPoisonThreshold(Int(poisonThreshold))
                            store.setCommanderDamageThreshold(Int(commanderDamageThreshold))
                        }
                        .buttonStyle(ArcaneButtonStyle())

                        Button(UXCopy.newGame) {
                            completedFlow = true
                            DiagnosticsCenter.shared.completeFlow("settings", metadata: ["action": "new_game"])
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                store.resetGame()
                            }
                        }
                        .buttonStyle(DestructiveButtonStyle())
                    }
                }

                SectionCard(title: "Orientation", subtitle: "Lock screen rotation") {
                    Picker(
                        "Lock",
                        selection: Binding(
                            get: { store.state.settings.orientationLock },
                            set: { store.setOrientationLock($0) }
                        )
                    ) {
                        ForEach(OrientationLock.allCases, id: \.self) { lock in
                            Text(lock.label).tag(lock)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                SectionCard(title: "Included Feature Set", subtitle: "What's in this app") {
                    Text(
                        "Life totals, commander damage, partner commanders, poison and custom counters, dice and coin tools, Scryfall card search, Planechase, Archenemy, Bounty, a game stopwatch, turn tracker, and a speed-chess style player timer."
                    )
                    .font(.palatino(14, italic: true))
                    .foregroundStyle(Arcane.mist)
                    .lineSpacing(4)
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
        .task {
            startingLife = Double(store.state.settings.startingLife)
            defaultPlayers = Double(store.state.settings.defaultPlayerCount)
            defaultChessMinutes = store.state.settings.defaultChessMinutes
            poisonThreshold = Double(store.state.settings.poisonThreshold)
            commanderDamageThreshold = Double(store.state.settings.commanderDamageThreshold)
            completedFlow = false
            DiagnosticsCenter.shared.beginFlow("settings")
        }
        .onDisappear {
            if !completedFlow {
                DiagnosticsCenter.shared.abandonFlow("settings")
            }
        }
    }
}
