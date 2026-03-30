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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Defaults", subtitle: "Starting conditions for each new game") {
                    VStack(spacing: 14) {
                        arcaneSliderRow(label: "Starting life", value: "\(Int(startingLife))", binding: $startingLife, range: 20...60, step: 5)
                        Divider().background(Color.white.opacity(0.08))
                        arcaneSliderRow(label: "Default players", value: "\(Int(defaultPlayers))", binding: $defaultPlayers, range: 2...10, step: 1)
                        Divider().background(Color.white.opacity(0.08))
                        arcaneSliderRow(label: "Chess clock (min)", value: "\(Int(defaultChessMinutes))", binding: $defaultChessMinutes, range: 1...60, step: 1)
                    }
                }

                SectionCard(title: "Elimination Rules", subtitle: "Auto-eliminate when thresholds are reached") {
                    VStack(spacing: 14) {
                        Toggle("Eliminate at 0 life", isOn: Binding(
                            get: { store.state.settings.autoEliminateOnZeroLife },
                            set: { store.state.settings.autoEliminateOnZeroLife = $0 }
                        ))
                        .tint(Arcane.violet)
                        .foregroundStyle(Arcane.cream)

                        Divider().background(Color.white.opacity(0.08))
                        arcaneSliderRow(label: "Poison threshold", value: "\(Int(poisonThreshold))", binding: $poisonThreshold, range: 1...20, step: 1)
                        Divider().background(Color.white.opacity(0.08))
                        arcaneSliderRow(label: "Commander damage threshold", value: "\(Int(commanderDamageThreshold))", binding: $commanderDamageThreshold, range: 1...40, step: 1)
                    }
                }

                SectionCard(title: "Sound", subtitle: "Toggle sound effects on or off") {
                    Toggle("Sound effects", isOn: Binding(
                        get: { store.state.settings.soundEnabled },
                        set: { store.setSoundEnabled($0) }
                    ))
                    .tint(Arcane.violet)
                    .foregroundStyle(Arcane.cream)
                }

                SectionCard(title: "Actions", subtitle: "Apply configuration or start fresh") {
                    HStack(spacing: 12) {
                        Button("Apply Defaults") {
                            store.setStartingLife(Int(startingLife))
                            store.state.settings.defaultPlayerCount = Int(defaultPlayers)
                            store.setChessMinutes(defaultChessMinutes)
                            store.state.settings.poisonThreshold = Int(poisonThreshold)
                            store.state.settings.commanderDamageThreshold = Int(commanderDamageThreshold)
                        }
                        .buttonStyle(ArcaneButtonStyle())

                        Button("New Game") {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                store.resetGame()
                            }
                        }
                        .buttonStyle(DestructiveButtonStyle())
                    }
                }

                SectionCard(title: "Orientation", subtitle: "Lock screen rotation") {
                    Picker("Lock", selection: Binding(
                        get: { store.state.settings.orientationLock },
                        set: { store.setOrientationLock($0) }
                    )) {
                        ForEach(OrientationLock.allCases, id: \.self) { lock in
                            Text(lock.label).tag(lock)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                SectionCard(title: "Included Feature Set", subtitle: "What's in this app") {
                    Text("Life totals, commander damage, partner commanders, poison and custom counters, dice and coin tools, Scryfall card search, Planechase, Archenemy, Bounty, a game stopwatch, turn tracker, and a speed-chess style player timer.")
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
        }
    }

    @ViewBuilder
    private func arcaneSliderRow(label: String, value: String, binding: Binding<Double>, range: ClosedRange<Double>, step: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                Text(value)
                    .font(.georgia(16, bold: true))
                    .foregroundStyle(Arcane.lavender)
                    .monospacedDigit()
            }
            Slider(value: binding, in: range, step: step)
                .tint(Arcane.violet)
        }
    }
}

// MARK: - PlayerDetailSheet

struct PlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID

    @State private var name = ""
    @State private var primaryCommander = ""
    @State private var partnerCommander = ""
    @State private var victoryMessage = ""
    @State private var defeatMessage = ""
    @State private var customCounterName = ""
    @State private var selectedTheme: PlayerTheme = PlayerTheme.presets.first!
    @State private var pickerItem: PhotosPickerItem?
    @State private var imageErrorMessage: String?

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
                            Button("Close") {
                                dismiss()
                            }
                            .foregroundStyle(Arcane.mist)
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                save()
                                dismiss()
                            }
                            .foregroundStyle(Arcane.relicGold)
                            .accessibilityIdentifier("player-detail-save")
                        }
                    }
                    .task {
                        load(player)
                    }
                    .onChange(of: pickerItem) { _, newValue in
                        guard let newValue else { return }
                        Task {
                            if let data = try? await newValue.loadTransferable(type: Data.self) {
                                let previousAsset = unsavedSelectedImageAssetID()
                                do {
                                    let assetID = try ThemeImageStore.shared.storeImageData(data, for: playerID)
                                    selectedTheme.imageAssetID = assetID
                                    ThemeImageStore.shared.deleteImage(assetID: previousAsset)
                                } catch {
                                    imageErrorMessage = error.localizedDescription
                                }
                            }
                        }
                    }
                    .onDisappear {
                        if selectedTheme.imageAssetID != player.theme.imageAssetID {
                            ThemeImageStore.shared.deleteImage(assetID: selectedTheme.imageAssetID)
                        }
                    }
                    .alert("Image Error", isPresented: Binding(
                        get: { imageErrorMessage != nil },
                        set: { newValue in
                            if !newValue {
                                imageErrorMessage = nil
                            }
                        }
                    )) {
                        Button("OK", role: .cancel) {
                            imageErrorMessage = nil
                        }
                    } message: {
                        Text(imageErrorMessage ?? "The selected image could not be used.")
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

// MARK: - CommanderDamageEditor

struct CommanderDamageEditor: View {
    @EnvironmentObject private var store: GameStore
    let playerID: UUID

    var body: some View {
        let attackers = store.state.players.filter { $0.id != playerID }

        VStack(alignment: .leading, spacing: 14) {
            ForEach(attackers) { attacker in
                VStack(alignment: .leading, spacing: 10) {
                    Text(attacker.name)
                        .font(.georgia(15, bold: true))
                        .foregroundStyle(Arcane.cream)

                    ForEach(CommanderSlot.allCases) { slot in
                        HStack {
                            Text(slot.title)
                                .font(.system(size: 13))
                                .foregroundStyle(Arcane.mist)
                            Spacer()
                            Stepper(
                                "\(currentValue(from: attacker.id, slot: slot))",
                                value: binding(attackerID: attacker.id, slot: slot),
                                in: 0...99
                            )
                            .foregroundStyle(Arcane.lavender)
                        }
                    }
                }
                .padding(.vertical, 4)

                if attacker.id != attackers.last?.id {
                    Divider()
                        .background(Color.white.opacity(0.08))
                }
            }

            Button("Reset Commander Damage") {
                store.resetCommanderDamage(for: playerID)
            }
            .buttonStyle(DestructiveButtonStyle())
        }
    }

    private func currentValue(from attackerID: UUID, slot: CommanderSlot) -> Int {
        guard let player = store.state.players.first(where: { $0.id == playerID }) else { return 0 }
        return player.incomingCommanderDamage.first(where: { $0.sourcePlayerID == attackerID && $0.slot == slot })?.amount ?? 0
    }

    private func binding(attackerID: UUID, slot: CommanderSlot) -> Binding<Int> {
        Binding {
            currentValue(from: attackerID, slot: slot)
        } set: { newValue in
            store.setCommanderDamage(targetID: playerID, sourceID: attackerID, slot: slot, amount: newValue)
        }
    }
}

private struct ThemePresetSwatch: View {
    let theme: PlayerTheme
    let isSelected: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [Color(hex: theme.primaryHex), Color(hex: theme.secondaryHex)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 64, height: 64)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Arcane.relicGold : Color.white.opacity(0.1), lineWidth: isSelected ? 2.5 : 1)
            )
            .shadow(color: isSelected ? Arcane.relicGold.opacity(0.5) : .clear, radius: 6)
    }
}

private struct ThemePresetButton: View {
    let theme: PlayerTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ThemePresetSwatch(theme: theme, isSelected: isSelected)
        }
        .buttonStyle(.plain)
    }
}

private struct PlayerCounterRow: View {
    let counter: CounterValue
    let value: Binding<Int>
    let onResetOrDelete: () -> Void

    var body: some View {
        HStack {
            Text(counter.name)
                .font(.georgia(14))
                .foregroundStyle(Arcane.cream)
            Spacer()
            Stepper("\(value.wrappedValue)", value: value, in: 0...999)
                .labelsHidden()
                .foregroundStyle(Arcane.lavender)
            Button(role: counter.isBuiltIn ? nil : .destructive) {
                onResetOrDelete()
            } label: {
                Image(systemName: counter.isBuiltIn ? "arrow.counterclockwise" : "trash")
                    .foregroundStyle(counter.isBuiltIn ? Arcane.mist : Arcane.bloodRose)
            }
            .padding(.leading, 6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

// MARK: - ManualLifeSheet

struct ManualLifeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID
    @State private var value = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Arcane.voidToObsidian.ignoresSafeArea()

                VStack(spacing: 24) {
                    Text(value.isEmpty ? "—" : value)
                        .font(.georgia(42, bold: true))
                        .monospacedDigit()
                        .foregroundStyle(Arcane.cream)
                        .frame(minWidth: 160, minHeight: 80)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Arcane.violet.opacity(0.4), lineWidth: 1.5)
                        )
                        .shadow(color: Arcane.violet.opacity(0.2), radius: 12)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        .accessibilityIdentifier("manual-life-display")

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                        spacing: 12
                    ) {
                        ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "⌫", "Set"], id: \.self) { token in
                            Button {
                                handleKey(token)
                            } label: {
                                Text(token)
                                    .font(.georgia(20, bold: token == "Set"))
                                    .foregroundStyle(token == "Set" ? Arcane.lavender : Arcane.cream)
                                    .frame(maxWidth: .infinity, minHeight: 64)
                                    .background(
                                        token == "Set"
                                            ? Arcane.violet.opacity(0.25)
                                            : Color.white.opacity(0.05),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(
                                                token == "Set"
                                                    ? Arcane.violet.opacity(0.4)
                                                    : Color.white.opacity(0.08),
                                                lineWidth: 1
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(accessibilityLabel(for: token))
                            .accessibilityIdentifier(accessibilityIdentifier(for: token))
                        }
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Manual Life")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundStyle(Arcane.mist)
                }
            }
            .task {
                if let player = store.state.players.first(where: { $0.id == playerID }) {
                    value = String(player.life)
                }
            }
        }
        .accessibilityIdentifier("manual-life-sheet")
    }

    private func handleKey(_ token: String) {
        switch token {
        case "⌫":
            if !value.isEmpty {
                value.removeLast()
            }
        case "Set":
            if let life = Int(value) {
                store.setLife(for: playerID, to: life)
                dismiss()
            }
        default:
            if value.count < 4 {
                value.append(token)
            }
        }
    }

    private func accessibilityLabel(for token: String) -> String {
        switch token {
        case "⌫":
            return "Delete digit"
        case "Set":
            return "Set life total"
        default:
            return "Digit \(token)"
        }
    }

    private func accessibilityIdentifier(for token: String) -> String {
        switch token {
        case "⌫":
            return "manual-life-key-delete"
        case "Set":
            return "manual-life-key-set"
        default:
            return "manual-life-key-\(token)"
        }
    }
}
