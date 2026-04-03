import SwiftUI

// MARK: - CommanderDamageEditor

struct PlayerDetailTextField: View {
    let placeholder: String
    @Binding var text: String

    init(_ placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        _text = text
    }

    var body: some View {
        TextField(placeholder, text: $text)
            .font(.georgia(15))
            .foregroundStyle(Arcane.cream)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .accessibilityIdentifier(accessibilityIdentifier)
    }

    private var accessibilityIdentifier: String {
        switch placeholder {
        case "Player name":
            "player-name-field"
        case "Commander":
            "player-commander-field"
        case "Partner commander":
            "player-partner-field"
        case "Victory message":
            "player-victory-field"
        case "Defeat message":
            "player-defeat-field"
        case "Custom counter":
            "player-custom-counter-field"
        default:
            placeholder
        }
    }
}

struct CommanderDamageEditor: View {
    @EnvironmentObject private var store: GameStore
    let playerID: PlayerID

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

    private func currentValue(from attackerID: PlayerID, slot: CommanderSlot) -> Int {
        guard let player = store.state.players.first(where: { $0.id == playerID }) else { return 0 }
        return player.incomingCommanderDamage.first(where: { $0.sourcePlayerID == attackerID && $0.slot == slot })?
            .amount ?? 0
    }

    private func binding(attackerID: PlayerID, slot: CommanderSlot) -> Binding<Int> {
        Binding {
            currentValue(from: attackerID, slot: slot)
        } set: { newValue in
            store.setCommanderDamage(targetID: playerID, sourceID: attackerID, slot: slot, amount: newValue)
        }
    }
}

// MARK: - CommanderTextField

struct CommanderTextField: View {
    let placeholder: String
    @Binding var text: String
    let accessibilityID: String

    @State private var suggestions: [String] = []
    @State private var showSuggestions = false
    @State private var searchTask: Task<Void, Never>?
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField(placeholder, text: $text)
                .font(.georgia(15))
                .foregroundStyle(Arcane.cream)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
                .accessibilityIdentifier(accessibilityID)
                .focused($isFocused)
                .onChange(of: text) { _, newValue in
                    searchTask?.cancel()
                    let query = newValue.trimmingCharacters(in: .whitespaces)
                    guard query.count >= 2 else {
                        suggestions = []
                        showSuggestions = false
                        return
                    }
                    searchTask = Task {
                        try? await Task.sleep(nanoseconds: 250_000_000)
                        guard !Task.isCancelled else { return }
                        do {
                            let results = try await ScryfallService.shared.autocomplete(query: query)
                            guard !Task.isCancelled else { return }
                            await MainActor.run {
                                suggestions = Array(results.prefix(6))
                                showSuggestions = !suggestions.isEmpty
                            }
                        } catch {
                            // Silently fail — user can still type manually
                        }
                    }
                }
                .onChange(of: isFocused) { _, focused in
                    if !focused {
                        // Delay hiding so tap on suggestion registers
                        Task {
                            try? await Task.sleep(nanoseconds: 200_000_000)
                            showSuggestions = false
                        }
                    }
                }

            if showSuggestions {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(suggestions, id: \.self) { name in
                        Button {
                            text = name
                            suggestions = []
                            showSuggestions = false
                            isFocused = false
                        } label: {
                            Text(name)
                                .font(.georgia(14))
                                .foregroundStyle(Arcane.cream)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                        }
                        .buttonStyle(.plain)

                        if name != suggestions.last {
                            Divider()
                                .background(Color.white.opacity(0.06))
                        }
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Arcane.obsidian)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Arcane.violet.opacity(0.25), lineWidth: 1)
                )
                .padding(.top, 4)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeOut(duration: 0.15), value: showSuggestions)
    }
}

struct ThemePresetSwatch: View {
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

struct ThemePresetButton: View {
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

struct PlayerCounterRow: View {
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
