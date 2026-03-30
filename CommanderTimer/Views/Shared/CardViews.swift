import SwiftUI

// MARK: - Card Search View

struct CardSearchView: View {
    @StateObject private var viewModel = CardSearchViewModel()
    @State private var selectedCard: ScryfallCard?

    private var trimmedSearchText: String {
        viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Custom search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Arcane.mist)
                    TextField("Search any MTG card", text: $viewModel.searchText)
                        .foregroundStyle(Arcane.cream)
                        .tint(Arcane.violet)
                        .accessibilityIdentifier("card-search-field")
                        .onSubmit {
                            viewModel.submitSearch()
                        }
                    if !viewModel.searchText.isEmpty {
                        Button {
                            viewModel.clearSearch()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Arcane.mist)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Arcane.dusk)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Arcane.violet.opacity(0.2), lineWidth: 1)
                        )
                )
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)

                Group {
                    if trimmedSearchText.isEmpty && !viewModel.isLoading {
                        AsyncStateCard(
                            icon: "magnifyingglass",
                            title: "Search Any Card",
                            message: "Look up a card name, commander, mechanic, or rules text from Scryfall."
                        )
                        .padding(.horizontal, 16)
                    } else if viewModel.isLoading && viewModel.cards.isEmpty {
                        AsyncStateCard(
                            icon: "magnifyingglass",
                            title: "Searching Scryfall",
                            message: "Fetching the latest matching cards now.",
                            showsProgress: true
                        )
                        .padding(.horizontal, 16)
                    } else if let errorMessage = viewModel.errorMessage {
                        AsyncStateCard(
                            icon: "wifi.exclamationmark",
                            title: "Search Failed",
                            message: errorMessage,
                            actionTitle: "Try Again",
                            action: viewModel.submitSearch
                        )
                        .padding(.horizontal, 16)
                    } else if viewModel.hasSearched && viewModel.cards.isEmpty {
                        AsyncStateCard(
                            icon: "doc.text.magnifyingglass",
                            title: "No Cards Found",
                            message: "Try a different name, set code, or broader search text."
                        )
                        .padding(.horizontal, 16)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(viewModel.cards) { card in
                                Button {
                                    selectedCard = card
                                    viewModel.ensurePrintingsLoaded(for: card)
                                } label: {
                                    HStack(spacing: 14) {
                                        AsyncCardImage(url: card.displayImageURL)
                                            .frame(width: 66, height: 92)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(card.name)
                                                .font(.georgia(16))
                                                .foregroundStyle(Arcane.cream)
                                                .multilineTextAlignment(.leading)
                                            Text(card.typeLine)
                                                .font(.subheadline)
                                                .foregroundStyle(Arcane.mist)
                                                .multilineTextAlignment(.leading)
                                            Text("\(card.setName) • \(card.displayPrice)")
                                                .font(.caption)
                                                .foregroundStyle(Arcane.relicGold.opacity(0.8))
                                        }
                                        Spacer()
                                    }
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Arcane.dusk)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 16)
                                .accessibilityIdentifier("card-result-\(card.id)")
                            }
                        }
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .overlay {
            if viewModel.isLoading && !viewModel.cards.isEmpty {
                ZStack {
                    Color.black.opacity(0.4)
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(Arcane.violet)
                        Text("Searching Scryfall…")
                            .font(.palatino(15, italic: true))
                            .foregroundStyle(Arcane.lavender)
                    }
                    .padding(24)
                    .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .ignoresSafeArea()
            }
        }
        .navigationTitle("Card Search")
        .background(Arcane.voidToObsidian.ignoresSafeArea())
        .onChange(of: selectedCard) { _, card in
            guard let card else { return }
            viewModel.ensurePrintingsLoaded(for: card)
        }
        .sheet(item: $selectedCard) { card in
            CardDetailSheet(
                card: card,
                printings: viewModel.printings(for: card),
                isLoadingPrintings: viewModel.isLoadingPrintings(for: card),
                printingsErrorMessage: viewModel.printingError(for: card),
                onRetryPrintings: {
                    viewModel.retryPrintings(for: card)
                }
            )
        }
        .accessibilityIdentifier("card-search-view")
    }
}

// MARK: - Card Detail Sheet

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
                        Text(card.oracleText ?? card.cardFaces?.compactMap(\.oracleText).joined(separator: "\n\n") ?? "No oracle text available.")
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
                        FlowLayout(items: card.legalities.sorted(by: { $0.key < $1.key }), itemContent: { format, legality in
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
                                        .stroke(legality == "legal" ? Color.green.opacity(0.3) : Color.white.opacity(0.06), lineWidth: 1)
                                )
                        })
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

// MARK: - Async Card Image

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
