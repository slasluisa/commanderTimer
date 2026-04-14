import SwiftUI

// MARK: - CommandCenterTokenAssignmentSection

struct CommandCenterTokenAssignmentSection: View {
    let glyph: ArcaneGlyphKind
    let label: String
    let tint: Color
    let players: [PlayerState]
    let currentID: PlayerID?
    let onSelect: (PlayerID) -> Void

    private var alivePlayers: [PlayerState] {
        players.filter { !$0.isEliminated }
    }

    private var currentName: String? {
        guard let currentID else { return nil }
        return players.first(where: { $0.id == currentID })?.name
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                ArcaneGlyph(
                    kind: glyph,
                    primary: tint,
                    secondary: Arcane.cream,
                    lineWidth: 1.5,
                    ornamentOpacity: 0.1
                )
                .frame(width: 18, height: 18)
                Text(label)
                    .font(.georgia(14, bold: true))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                if let currentName {
                    Text(currentName)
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
                            .background(currentID == player.id ? tint : Arcane.dusk, in: Capsule())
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
