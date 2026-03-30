import Foundation

@MainActor
final class ModesViewModel: ObservableObject {
    @Published private(set) var loadingKinds = Set<ModeKind>()
    @Published var errorMessage: String?

    func isLoading(_ kind: ModeKind) -> Bool {
        loadingKinds.contains(kind)
    }

    func loadOrDraw(_ kind: ModeKind, store: GameStore) {
        Task {
            await loadOrDrawAsync(kind, store: store)
        }
    }

    private func loadOrDrawAsync(_ kind: ModeKind, store: GameStore) async {
        let deck = currentDeck(for: kind, store: store)
        if deck.cards.isEmpty && deck.currentCard == nil {
            await loadDeck(kind, store: store)
        }
        store.drawModeCard(kind)
    }

    private func loadDeck(_ kind: ModeKind, store: GameStore) async {
        guard !loadingKinds.contains(kind) else { return }
        loadingKinds.insert(kind)
        defer { loadingKinds.remove(kind) }

        do {
            switch kind {
            case .planechase:
                let cards = try await ScryfallService.shared.searchCards(query: "(type:plane OR type:phenomenon) game:paper")
                store.updateModeDeck(kind, cards: cards.map { modeCard($0) })
            case .archenemy:
                let cards = try await ScryfallService.shared.searchCards(query: "type:scheme game:paper")
                store.updateModeDeck(kind, cards: cards.map { modeCard($0) })
            case .bounty:
                let cards = await loadBounties()
                store.replaceBountyDeck(with: cards)
            }
        } catch {
            if kind == .bounty {
                store.replaceBountyDeck(with: ModeCard.bountyNames.map {
                    ModeCard(title: $0, subtitle: "Bounty minigame", detail: "Reveal starting on turn three. Only the active player can claim a bounty reward, and rewards grow when bounties go unclaimed.")
                })
            } else {
                errorMessage = "Could not load the \(kind.title) deck from Scryfall. Check your connection and try again."
            }
        }
    }

    private func loadBounties() async -> [ModeCard] {
        var cards: [ModeCard] = []
        for name in ModeCard.bountyNames {
            if let card = try? await ScryfallService.shared.namedCard(exact: name) {
                cards.append(modeCard(card, fallbackDetail: "Reveal this bounty and claim it when its condition is met on your turn."))
            } else {
                cards.append(
                    ModeCard(
                        title: name,
                        subtitle: "Bounty minigame",
                        detail: "Reveal this bounty and claim it when its condition is met on your turn."
                    )
                )
            }
        }
        return cards
    }

    private func currentDeck(for kind: ModeKind, store: GameStore) -> ModeDeck {
        switch kind {
        case .planechase:
            return store.state.modes.planechase
        case .archenemy:
            return store.state.modes.archenemy
        case .bounty:
            return store.state.modes.bounty
        }
    }

    private func modeCard(_ card: ScryfallCard, fallbackDetail: String = "") -> ModeCard {
        ModeCard(
            title: card.name,
            subtitle: card.typeLine,
            detail: card.oracleText ?? fallbackDetail,
            imageURL: card.displayImageURL
        )
    }
}
