import SwiftUI

struct CardDetailSheet: View {
    let card: ScryfallCard
    let printings: [ScryfallCard]
    let isLoadingPrintings: Bool
    let printingsErrorMessage: String?
    let onRetryPrintings: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    AsyncCardImage(url: card.displayImageURL)
                        .frame(height: 360)
                        .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(card.name)
                            .font(.georgia(30, bold: true))
                            .foregroundStyle(Arcane.cream)
                        Text(card.typeLine)
                            .foregroundStyle(Arcane.mist)
                        Text(
                            card.oracleText ?? card.cardFaces?.compactMap(\.oracleText).joined(separator: "\n\n")
                                ?? "No oracle text available."
                        )
                        .foregroundStyle(Arcane.lavender)
                    }

                    SectionCard(title: "Market", subtitle: card.displayPrice) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Set: \(card.setName)")
                                .foregroundStyle(Arcane.relicGold.opacity(0.7))
                            Text("Collector #: \(card.collectorNumber)")
                                .foregroundStyle(Arcane.relicGold.opacity(0.7))
                            Text("Rarity: \(card.rarity.capitalized)")
                                .foregroundStyle(Arcane.relicGold.opacity(0.7))
                        }
                    }

                    SectionCard(title: "Legality", subtitle: "Quick rules lookup") {
                        FlowLayout(items: card.legalities.sorted(by: { $0.key < $1.key })) { format, legality in
                            Text("\(format.capitalized): \(legality.capitalized)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(legality == "legal" ? Color.green : Arcane.mist)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    legality == "legal"
                                        ? Color.green.opacity(0.15)
                                        : Arcane.dusk,
                                    in: Capsule()
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            legality == "legal" ? Color.green.opacity(0.3) : Color.white.opacity(0.06),
                                            lineWidth: 1)
                                )
                        }
                    }

                    SectionCard(title: "Printings", subtitle: "Available versions") {
                        if isLoadingPrintings {
                            AsyncStateCard(
                                icon: "square.stack.3d.down.right",
                                title: "Loading Printings",
                                message: "Fetching alternate printings from Scryfall.",
                                showsProgress: true
                            )
                        } else if let printingsErrorMessage {
                            AsyncStateCard(
                                icon: "wifi.exclamationmark",
                                title: "Printings Unavailable",
                                message: printingsErrorMessage,
                                actionTitle: "Try Again",
                                action: onRetryPrintings
                            )
                        } else if printings.isEmpty {
                            AsyncStateCard(
                                icon: "square.stack.3d.down.right",
                                title: "No Alternate Printings",
                                message: "No additional printings were returned for this card.",
                                actionTitle: card.printsSearchURI == nil ? nil : "Reload",
                                action: card.printsSearchURI == nil ? nil : onRetryPrintings
                            )
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(printings.prefix(12)) { printing in
                                    HStack {
                                        Text(printing.setName)
                                            .foregroundStyle(Arcane.cream)
                                        Spacer()
                                        Text(printing.displayPrice)
                                            .foregroundStyle(Arcane.relicGold.opacity(0.7))
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Card Details")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .background(Arcane.voidToObsidian.ignoresSafeArea())
        }
        .accessibilityIdentifier("card-detail-sheet")
    }
}

struct AsyncCardImage: View {
    let url: URL?
    @State private var reloadID = UUID()

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            case .failure:
                Button {
                    reloadID = UUID()
                } label: {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Arcane.dusk)
                        .overlay {
                            VStack(spacing: 6) {
                                Image(systemName: "wifi.exclamationmark")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Arcane.relicGold)
                                Text("Tap to retry")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Arcane.mist)
                            }
                            .padding(8)
                        }
                }
                .buttonStyle(.plain)
            default:
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Arcane.dusk)
                    .overlay(
                        ProgressView()
                            .tint(Arcane.violet)
                    )
            }
        }
        .id(reloadID)
    }
}
