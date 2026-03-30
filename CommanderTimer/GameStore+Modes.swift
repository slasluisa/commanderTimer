import Foundation

@MainActor
extension GameStore {
    func highRoll() {
        var rolls: [(String, Int)] = []
        for player in state.players where !player.isEliminated {
            rolls.append((player.name, Int.random(in: 1...20)))
        }
        guard let winner = rolls.max(by: { $0.1 < $1.1 }) else { return }
        let description = rolls.map { "\($0.0) \($0.1)" }.joined(separator: " • ")
        addToolHistory("High roll: \(description). Winner: \(winner.0)")
        Haptics.medium()
        SoundManager.shared.play("roll")
    }

    func rollDice(sides: Int, quantity: Int) {
        let values = (0..<quantity).map { _ in Int.random(in: 1...sides) }
        addToolHistory("Rolled \(quantity)d\(sides): \(values.map(String.init).joined(separator: ", "))")
        Haptics.medium()
        SoundManager.shared.play("roll")
    }

    func flipCoin() {
        addToolHistory("Coin flip: \(Bool.random() ? "Heads" : "Tails")")
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func updateModeDeck(_ kind: ModeKind, cards: [ModeCard]) {
        var deck = deck(for: kind)
        deck.cards = cards.shuffled()
        deck.discard = []
        deck.currentCard = nil
        deck.isEnabled = true
        setDeck(deck, for: kind)
    }

    func toggleMode(_ kind: ModeKind) {
        var deck = deck(for: kind)
        deck.isEnabled.toggle()
        setDeck(deck, for: kind)
    }

    func drawModeCard(_ kind: ModeKind) {
        var deck = deck(for: kind)
        if deck.cards.isEmpty {
            deck.cards = deck.discard.shuffled()
            deck.discard = []
        }
        if let currentCard = deck.currentCard {
            deck.discard.append(currentCard)
        }
        deck.currentCard = deck.cards.isEmpty ? nil : deck.cards.removeFirst()
        setDeck(deck, for: kind)
    }

    func reshuffleMode(_ kind: ModeKind) {
        var deck = deck(for: kind)
        if let currentCard = deck.currentCard {
            deck.discard.append(currentCard)
            deck.currentCard = nil
        }
        deck.cards.append(contentsOf: deck.discard)
        deck.cards.shuffle()
        deck.discard = []
        setDeck(deck, for: kind)
    }

    func replaceBountyDeck(with cards: [ModeCard]) {
        updateModeDeck(.bounty, cards: cards)
    }
}
