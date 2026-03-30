import SwiftUI

// MARK: - Card Search View

struct CardSearchView: View {
    @State private var searchText = ""
    @State private var cards: [ScryfallCard] = []
    @State private var selectedCard: ScryfallCard?
    @State private var printings: [ScryfallCard] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Custom search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Arcane.mist)
                    TextField("Search any MTG card", text: $searchText)
                        .foregroundStyle(Arcane.cream)
                        .tint(Arcane.violet)
                        .onSubmit {
                            Task { await search() }
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                            cards = []
                            errorMessage = nil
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

                if let errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(Arcane.bloodRose)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                LazyVStack(spacing: 10) {
                    ForEach(cards) { card in
                        Button {
                            selectedCard = card
                            Task {
                                await loadPrintings(for: card)
                            }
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
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .overlay {
            if isLoading {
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
        .sheet(item: $selectedCard) { card in
            CardDetailSheet(card: card, printings: printings)
        }
    }

    private func search() async {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            cards = try await ScryfallService.shared.searchCards(query: searchText)
        } catch {
            errorMessage = "Card lookup failed. Check your connection and try again."
        }
        isLoading = false
    }

    private func loadPrintings(for card: ScryfallCard) async {
        guard let uri = card.printsSearchURI else { return }
        do {
            printings = try await ScryfallService.shared.printings(for: uri)
        } catch {
            printings = []
        }
    }
}

// MARK: - Card Detail Sheet

struct CardDetailSheet: View {
    let card: ScryfallCard
    let printings: [ScryfallCard]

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

                    if !printings.isEmpty {
                        SectionCard(title: "Printings", subtitle: "Available versions") {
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
    }
}

// MARK: - Async Card Image

struct AsyncCardImage: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        } placeholder: {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Arcane.dusk)
                .overlay(
                    ProgressView()
                        .tint(Arcane.violet)
                )
        }
    }
}
