import Foundation

// MARK: - ModesViewModel

@MainActor
final class ModesViewModel: ObservableObject {
    @Published private(set) var loadingKinds = Set<ModeKind>()
    @Published private(set) var errorMessages: [ModeKind: String] = [:]
    @Published private(set) var loadedKinds = Set<ModeKind>()
    private let cardService: any CardSearching
    private var tasksByKind: [ModeKind: Task<Void, Never>] = [:]

    init(cardService: any CardSearching = ScryfallService.shared) {
        self.cardService = cardService
    }

    deinit {
        tasksByKind.values.forEach { $0.cancel() }
    }

    func isLoading(_ kind: ModeKind) -> Bool {
        loadingKinds.contains(kind)
    }

    func errorMessage(for kind: ModeKind) -> String? {
        errorMessages[kind]
    }

    func hasLoaded(_ kind: ModeKind) -> Bool {
        loadedKinds.contains(kind)
    }

    func loadOrDraw(_ kind: ModeKind, store: GameStore) {
        tasksByKind[kind]?.cancel()
        tasksByKind[kind] = Task { [weak self] in
            guard let self else { return }
            await self.loadOrDrawAsync(kind, store: store)
        }
    }

    func retryLoad(_ kind: ModeKind, store: GameStore) {
        tasksByKind[kind]?.cancel()
        tasksByKind[kind] = Task { [weak self] in
            guard let self else { return }
            await self.loadDeck(kind, store: store)
        }
    }

    func cancelOutstandingWork() {
        tasksByKind.values.forEach { $0.cancel() }
        tasksByKind.removeAll()
        loadingKinds.removeAll()
    }

    private func loadOrDrawAsync(_ kind: ModeKind, store: GameStore) async {
        defer { tasksByKind[kind] = nil }
        let deck = currentDeck(for: kind, store: store)
        if deck.cards.isEmpty && deck.currentCard == nil {
            await loadDeck(kind, store: store)
        }
        guard !Task.isCancelled else { return }
        store.drawModeCard(kind)
    }

    private func loadDeck(_ kind: ModeKind, store: GameStore) async {
        guard !loadingKinds.contains(kind) else { return }
        loadingKinds.insert(kind)
        errorMessages[kind] = nil
        defer {
            loadingKinds.remove(kind)
            tasksByKind[kind] = nil
        }

        do {
            try Task.checkCancellation()
            switch kind {
            case .planechase:
                let cards = try await cardService.searchCards(query: "(type:plane OR type:phenomenon) game:paper")
                try Task.checkCancellation()
                store.updateModeDeck(kind, cards: cards.map { modeCard($0) })
            case .archenemy:
                let cards = try await cardService.searchCards(query: "type:scheme game:paper")
                try Task.checkCancellation()
                store.updateModeDeck(kind, cards: cards.map { modeCard($0) })
            case .bounty:
                let cards = await loadBounties()
                try Task.checkCancellation()
                store.replaceBountyDeck(with: cards)
            }
            loadedKinds.insert(kind)
        } catch is CancellationError {
            return
        } catch {
            AppLogger.networking.error(
                "Failed to load \(kind.title, privacy: .public) deck: \(String(describing: error), privacy: .public)")
            DiagnosticsCenter.shared.recordFailure(
                category: "mode_deck_load", message: String(describing: error), metadata: ["mode": kind.title])
            if kind == .bounty {
                store.replaceBountyDeck(
                    with: ModeCard.bountyNames.map {
                        ModeCard(
                            title: $0, subtitle: "Bounty minigame",
                            detail:
                                "Reveal starting on turn three. Only the active player can claim a bounty reward, and rewards grow when bounties go unclaimed."
                        )
                    })
                loadedKinds.insert(kind)
            } else {
                errorMessages[kind] = userFacingMessage(for: error, kind: kind)
            }
        }
    }

    private func loadBounties() async -> [ModeCard] {
        var cards: [ModeCard] = []
        for name in ModeCard.bountyNames {
            if Task.isCancelled {
                return cards
            }
            do {
                let card = try await cardService.namedCard(exact: name)
                cards.append(
                    modeCard(
                        card, fallbackDetail: "Reveal this bounty and claim it when its condition is met on your turn.")
                )
            } catch {
                AppLogger.networking.warning(
                    "Falling back to local bounty definition for \(name, privacy: .public): \(String(describing: error), privacy: .public)"
                )
                DiagnosticsCenter.shared.recordFailure(
                    category: "bounty_card_fallback", message: String(describing: error), metadata: ["card": name])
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

    private func userFacingMessage(for error: Error, kind: ModeKind) -> String {
        if let serviceError = error as? ScryfallServiceError {
            return "Could not load the \(kind.title) deck. \(serviceError.userFacingMessage)"
        }
        return "Could not load the \(kind.title) deck from Scryfall. Check your connection and try again."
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
