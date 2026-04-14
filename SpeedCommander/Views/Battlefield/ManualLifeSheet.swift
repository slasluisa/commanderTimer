import SwiftUI

// MARK: - ManualLifeSheet

struct ManualLifeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: PlayerID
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
                    Button(UXCopy.close) {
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
