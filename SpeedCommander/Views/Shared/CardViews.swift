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
