import PhotosUI
import SwiftUI

// MARK: - SettingsView

struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var startingLife: Double = 40
    @State private var defaultPlayers: Double = 4
    @State private var defaultChessMinutes: Double = 20
    @State private var poisonThreshold: Double = 10
    @State private var commanderDamageThreshold: Double = 21
    @State private var autoEliminateOnZeroLife = true
    @State private var soundEnabled = true
    @State private var orientationLock: OrientationLock = .off
    @State private var completedFlow = false

    private var defaultPlayerRange: ClosedRange<Double> {
        let supportedCounts = AppSettings.supportedPlayerCounts
        return Double(supportedCounts.lowerBound)...Double(supportedCounts.upperBound)
    }

    private var draftSettings: AppSettings {
        AppSettings(
            startingLife: Int(startingLife),
            defaultPlayerCount: Int(defaultPlayers),
            defaultChessMinutes: defaultChessMinutes,
            prefersReducedAnimations: store.state.settings.prefersReducedAnimations,
            soundEnabled: soundEnabled,
            orientationLock: orientationLock,
            poisonThreshold: Int(poisonThreshold),
            commanderDamageThreshold: Int(commanderDamageThreshold),
            autoEliminateOnZeroLife: autoEliminateOnZeroLife
        )
    }

    private var hasUnsavedChanges: Bool {
        draftSettings != store.state.settings
    }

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
                            range: defaultPlayerRange,
                            step: 1
                        )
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
                            isOn: $autoEliminateOnZeroLife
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
                        isOn: $soundEnabled
                    )
                    .tint(Arcane.violet)
                    .foregroundStyle(Arcane.cream)
                }

                SectionCard(
                    title: "Save Changes",
                    subtitle: "Settings only apply after you save them"
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            hasUnsavedChanges
                                ? "You have unsaved changes. Save before leaving this screen to apply them."
                                : "Make changes above, then save to apply them before leaving this screen.",
                            systemImage: hasUnsavedChanges ? "exclamationmark.circle.fill" : "square.and.arrow.down"
                        )
                        .font(.palatino(14, italic: true))
                        .foregroundStyle(hasUnsavedChanges ? Arcane.relicGold : Arcane.mist)
                        .accessibilityIdentifier("settings-save-hint")

                        Button("Save Settings") {
                            completedFlow = true
                            DiagnosticsCenter.shared.completeFlow("settings", metadata: ["action": "save_settings"])
                            store.setStartingLife(Int(startingLife))
                            store.setDefaultPlayerCountSetting(Int(defaultPlayers))
                            store.setChessMinutes(defaultChessMinutes)
                            store.setPoisonThreshold(Int(poisonThreshold))
                            store.setCommanderDamageThreshold(Int(commanderDamageThreshold))
                            store.setAutoEliminateOnZeroLife(autoEliminateOnZeroLife)
                            store.setSoundEnabled(soundEnabled)
                            store.setOrientationLock(orientationLock)
                        }
                        .buttonStyle(ArcaneButtonStyle())
                        .disabled(!hasUnsavedChanges)
                        .opacity(hasUnsavedChanges ? 1 : 0.55)
                        .accessibilityIdentifier("settings-save-button")
                    }
                }

                SectionCard(title: "Orientation", subtitle: "Lock screen rotation") {
                    Picker(
                        "Lock",
                        selection: $orientationLock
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
            autoEliminateOnZeroLife = store.state.settings.autoEliminateOnZeroLife
            soundEnabled = store.state.settings.soundEnabled
            orientationLock = store.state.settings.orientationLock
            completedFlow = false
            DiagnosticsCenter.shared.beginFlow("settings")
        }
        .onDisappear {
            if hasUnsavedChanges || !completedFlow {
                DiagnosticsCenter.shared.abandonFlow("settings")
            }
        }
    }
}
