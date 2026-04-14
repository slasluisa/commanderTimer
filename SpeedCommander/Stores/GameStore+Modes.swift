import Foundation

// MARK: - GameStore Modes

@MainActor
extension GameStore {
    func highRoll() {
        modeStore.highRoll()
    }

    func rollDice(sides: Int, quantity: Int) {
        modeStore.rollDice(sides: sides, quantity: quantity)
    }

    func flipCoin() {
        modeStore.flipCoin()
    }

    func updateModeDeck(_ kind: ModeKind, cards: [ModeCard]) {
        modeStore.updateModeDeck(kind, cards: cards)
    }

    func toggleMode(_ kind: ModeKind) {
        modeStore.toggleMode(kind)
    }

    func drawModeCard(_ kind: ModeKind) {
        modeStore.drawModeCard(kind)
    }

    func reshuffleMode(_ kind: ModeKind) {
        modeStore.reshuffleMode(kind)
    }

    func replaceBountyDeck(with cards: [ModeCard]) {
        modeStore.replaceBountyDeck(with: cards)
    }
}

// MARK: - Mode Internals

@MainActor
private extension GameStore {
    func deck(for kind: ModeKind) -> ModeDeck {
        switch kind {
        case .planechase:
            return state.modes.planechase
        case .archenemy:
            return state.modes.archenemy
        case .bounty:
            return state.modes.bounty
        }
    }

    func setDeck(_ deck: ModeDeck, for kind: ModeKind) {
        switch kind {
        case .planechase:
            state.modes.planechase = deck
        case .archenemy:
            state.modes.archenemy = deck
        case .bounty:
            state.modes.bounty = deck
        }
    }
}

// MARK: - ModeStore

@MainActor
final class ModeStore {
    unowned let store: GameStore

    init(store: GameStore) {
        self.store = store
    }

    func highRoll() {
        var rolls: [(String, Int)] = []
        for player in store.state.players where !player.isEliminated {
            rolls.append((player.name, store.randomizer.int(in: 1...20)))
        }
        guard let winner = rolls.max(by: { $0.1 < $1.1 }) else { return }
        let description = rolls.map { "\($0.0) \($0.1)" }.joined(separator: " • ")
        store.addToolHistory("High roll: \(description). Winner: \(winner.0)")
        store.playFeedback(.roll)
    }

    func rollDice(sides: Int, quantity: Int) {
        let values = (0..<quantity).map { _ in store.randomizer.int(in: 1...sides) }
        store.addToolHistory("Rolled \(quantity)d\(sides): \(values.map(String.init).joined(separator: ", "))")
        store.playFeedback(.roll)
    }

    func flipCoin() {
        store.addToolHistory("Coin flip: \(store.randomizer.bool() ? "Heads" : "Tails")")
        store.playFeedback(.tap)
    }

    func updateModeDeck(_ kind: ModeKind, cards: [ModeCard]) {
        var deck = store.deck(for: kind)
        deck.cards = cards.shuffled()
        deck.discard = []
        deck.currentCard = nil
        deck.isEnabled = true
        store.setDeck(deck, for: kind)
    }

    func toggleMode(_ kind: ModeKind) {
        var deck = store.deck(for: kind)
        deck.isEnabled.toggle()
        store.setDeck(deck, for: kind)
    }

    func drawModeCard(_ kind: ModeKind) {
        var deck = store.deck(for: kind)
        if deck.cards.isEmpty {
            deck.cards = deck.discard.shuffled()
            deck.discard = []
        }
        if let currentCard = deck.currentCard {
            deck.discard.append(currentCard)
        }
        deck.currentCard = deck.cards.isEmpty ? nil : deck.cards.removeFirst()
        store.setDeck(deck, for: kind)
    }

    func reshuffleMode(_ kind: ModeKind) {
        var deck = store.deck(for: kind)
        if let currentCard = deck.currentCard {
            deck.discard.append(currentCard)
            deck.currentCard = nil
        }
        deck.cards.append(contentsOf: deck.discard)
        deck.cards.shuffle()
        deck.discard = []
        store.setDeck(deck, for: kind)
    }

    func replaceBountyDeck(with cards: [ModeCard]) {
        updateModeDeck(.bounty, cards: cards)
    }
}
