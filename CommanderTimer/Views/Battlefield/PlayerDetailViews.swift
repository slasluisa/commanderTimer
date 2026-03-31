import PhotosUI
import SwiftUI

struct PlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: PlayerID

    @State private var name = ""
    @State private var primaryCommander = ""
    @State private var partnerCommander = ""
    @State private var victoryMessage = ""
    @State private var defeatMessage = ""
    @State private var customCounterName = ""
    @State private var selectedTheme: PlayerTheme = PlayerTheme.presets.first!
    @State private var pickerItem: PhotosPickerItem?
    @State private var isImportingImage = false
    @State private var imageErrorMessage: String?
    @State private var completedFlow = false

    private var player: PlayerState? {
        store.state.players.first(where: { $0.id == playerID })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Arcane.voidToObsidian.ignoresSafeArea()

                if let player {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            SectionCard(title: "Commander Damage", subtitle: "Incoming damage per commander slot") {
                                CommanderDamageEditor(playerID: playerID)
                            }

                            SectionCard(title: "Profile", subtitle: "Name, commander, and flavor messages") {
                                profileSection(for: player)
                            }

                            appearanceSection
                            countersSection(for: player)
                        }
                        .padding(16)
                    }
                    .navigationTitle(player.name)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarColorScheme(.dark, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(UXCopy.close) {
                                dismiss()
                            }
                            .foregroundStyle(Arcane.mist)
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                completedFlow = true
                                DiagnosticsCenter.shared.completeFlow(
                                    "player_detail",
                                    metadata: ["action": "save", "playerID": playerID.rawValue.uuidString]
                                )
                                save()
                                dismiss()
                            }
                            .foregroundStyle(Arcane.relicGold)
                            .accessibilityIdentifier("player-detail-save")
                        }
                    }
                    .task {
                        completedFlow = false
                        DiagnosticsCenter.shared.beginFlow(
                            "player_detail",
                            metadata: ["playerID": playerID.rawValue.uuidString]
                        )
                        load(player)
                    }
                    .onChange(of: pickerItem) { _, newValue in
                        guard let newValue else { return }
                        Task {
                            isImportingImage = true
                            imageErrorMessage = nil
                            defer { isImportingImage = false }

                            do {
                                guard let data = try await newValue.loadTransferable(type: Data.self) else {
                                    throw NSError(
                                        domain: "PlayerDetailSheet", code: 1,
                                        userInfo: [NSLocalizedDescriptionKey: "The selected image could not be read."])
                                }

                                let previousAsset = unsavedSelectedImageAssetID()
                                let assetID = try ThemeImageStore.shared.storeImageData(data, for: playerID.rawValue)
                                selectedTheme.imageAssetID = assetID
                                ThemeImageStore.shared.deleteImage(assetID: previousAsset)
                            } catch {
                                imageErrorMessage = error.localizedDescription
                                DiagnosticsCenter.shared.recordFailure(
                                    category: "player_image_import", message: error.localizedDescription,
                                    metadata: ["playerID": playerID.rawValue.uuidString])
                            }
                        }
                    }
                    .onDisappear {
                        if !completedFlow {
                            DiagnosticsCenter.shared.abandonFlow(
                                "player_detail", metadata: ["playerID": playerID.rawValue.uuidString])
                        }
                        if selectedTheme.imageAssetID != player.theme.imageAssetID {
                            ThemeImageStore.shared.deleteImage(assetID: selectedTheme.imageAssetID)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func arcaneTextField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .font(.georgia(15))
            .foregroundStyle(Arcane.cream)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .accessibilityIdentifier(textFieldIdentifier(for: placeholder))
    }

    private func binding(for counter: CounterValue) -> Binding<Int> {
        Binding {
            player?.counters.first(where: { $0.id == counter.id })?.value ?? counter.value
        } set: { newValue in
            store.setCounter(for: playerID, counterID: counter.id, value: newValue)
        }
    }

    private func load(_ player: PlayerState) {
        name = player.name
        primaryCommander = player.primaryCommanderName
        partnerCommander = player.partnerCommanderName
        victoryMessage = player.victoryMessage
        defeatMessage = player.defeatMessage
        selectedTheme = player.theme
    }

    private func save() {
        store.renamePlayer(playerID, to: name)
        store.setCommanderNames(for: playerID, primary: primaryCommander, partner: partnerCommander)
        store.setMessages(for: playerID, victory: victoryMessage, defeat: defeatMessage)
        store.setTheme(for: playerID, theme: selectedTheme)
    }

    private func commanderTax(for player: PlayerState) -> Int {
        player.counters.first(where: { $0.name == "Commander Tax" })?.value ?? 0
    }

    @ViewBuilder
    private func profileSection(for player: PlayerState) -> some View {
        VStack(spacing: 12) {
            arcaneTextField("Player name", text: $name)
            arcaneTextField("Commander", text: $primaryCommander)
            arcaneTextField("Partner commander", text: $partnerCommander)

            commanderTaxButton(for: player)

            arcaneTextField("Victory message", text: $victoryMessage)
            arcaneTextField("Defeat message", text: $defeatMessage)
        }
    }

    @ViewBuilder
    private var appearanceSection: some View {
        SectionCard(title: "Appearance", subtitle: "Color theme and background image") {
            VStack(alignment: .leading, spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(PlayerTheme.presets.enumerated()), id: \.offset) { _, theme in
                            ThemePresetButton(theme: theme, isSelected: selectedTheme == theme) {
                                deleteUnsavedSelectedImageIfNeeded()
                                selectedTheme = theme
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label("Choose background image", systemImage: "photo.on.rectangle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Arcane.lavender)
                }

                if isImportingImage {
                    AsyncStateCard(
                        icon: "photo.on.rectangle",
                        title: "Importing Image",
                        message: "Preparing the selected background image for this player.",
                        showsProgress: true
                    )
                } else if let imageErrorMessage {
                    AsyncStateCard(
                        icon: "exclamationmark.triangle",
                        title: "Image Couldn't Be Used",
                        message: imageErrorMessage,
                        actionTitle: "Dismiss",
                        action: {
                            self.imageErrorMessage = nil
                        }
                    )
                } else if selectedTheme.imageAssetID == nil {
                    AsyncStateCard(
                        icon: "photo",
                        title: "No Custom Image",
                        message: "Choose a background image to personalize this player, or keep using a preset theme."
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func countersSection(for player: PlayerState) -> some View {
        SectionCard(title: "Counters", subtitle: "Track poison, energy, and custom values") {
            VStack(spacing: 10) {
                ForEach(player.counters) { counter in
                    PlayerCounterRow(
                        counter: counter,
                        value: binding(for: counter),
                        onResetOrDelete: { store.removeCounter(for: playerID, counterID: counter.id) }
                    )
                }

                HStack(spacing: 10) {
                    arcaneTextField("Custom counter", text: $customCounterName)
                    Button("Add") {
                        store.addCustomCounter(for: playerID, name: customCounterName)
                        customCounterName = ""
                    }
                    .buttonStyle(ArcaneButtonStyle())
                }
            }
        }
    }

    @ViewBuilder
    private func commanderTaxButton(for player: PlayerState) -> some View {
        Button {
            store.castCommander(for: playerID)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                Text("Cast Commander (+2 Tax)")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Text("\(commanderTax(for: player))")
                    .font(.georgia(16, bold: true))
                    .monospacedDigit()
                    .foregroundStyle(Arcane.lavender)
            }
            .foregroundStyle(Arcane.cream)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Arcane.violet.opacity(0.2), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Arcane.violet.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func unsavedSelectedImageAssetID() -> String? {
        guard let currentPlayer = player else { return selectedTheme.imageAssetID }
        return selectedTheme.imageAssetID == currentPlayer.theme.imageAssetID ? nil : selectedTheme.imageAssetID
    }

    private func deleteUnsavedSelectedImageIfNeeded() {
        ThemeImageStore.shared.deleteImage(assetID: unsavedSelectedImageAssetID())
    }

    private func textFieldIdentifier(for placeholder: String) -> String {
        switch placeholder {
        case "Player name":
            return "player-name-field"
        case "Commander":
            return "player-commander-field"
        case "Partner commander":
            return "player-partner-field"
        case "Victory message":
            return "player-victory-field"
        case "Defeat message":
            return "player-defeat-field"
        case "Custom counter":
            return "player-custom-counter-field"
        default:
            return placeholder
        }
    }
}
