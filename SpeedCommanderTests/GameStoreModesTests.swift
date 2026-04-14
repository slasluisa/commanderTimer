import XCTest

@testable import SpeedCommander

final class GameStoreModesTests: GameStoreTestBase {

    @MainActor
    func testModeStoreHighRollSkipsEliminatedPlayers() throws {
        let store = try makeStore(randomizer: PredictableRandomizer(value: 17))
        store.state.players[0].isEliminated = true

        store.modeStore.highRoll()

        let message = try XCTUnwrap(store.state.toolHistory.first?.message)
        XCTAssertFalse(message.contains(store.state.players[0].name))
        XCTAssertTrue(message.contains("Winner: \(store.state.players[1].name)"))
    }

    @MainActor
    func testRollDiceUsesInjectedRandomizerValues() throws {
        let store = try makeStore(randomizer: PredictableRandomizer(value: 7))

        store.rollDice(sides: 20, quantity: 3)

        XCTAssertEqual(store.state.toolHistory.first?.message, "Rolled 3d20: 7, 7, 7")
    }

    @MainActor
    func testFlipCoinUsesInjectedRandomizerBool() throws {
        let store = try makeStore(randomizer: PredictableRandomizer(value: 2))

        store.flipCoin()

        XCTAssertEqual(store.state.toolHistory.first?.message, "Coin flip: Heads")
    }

    @MainActor
    func testDrawModeCardMovesCurrentCardIntoDiscardBeforeDrawingNext() throws {
        let store = try makeStore()
        let first = ModeCard(title: "First", subtitle: "", detail: "")
        let second = ModeCard(title: "Second", subtitle: "", detail: "")
        let current = ModeCard(title: "Current", subtitle: "", detail: "")

        store.state.modes.planechase = ModeDeck(
            kind: .planechase, isEnabled: true, cards: [first, second], discard: [], currentCard: current)

        store.drawModeCard(.planechase)

        XCTAssertEqual(store.state.modes.planechase.currentCard?.title, "First")
        XCTAssertEqual(store.state.modes.planechase.discard.map(\.title), ["Current"])
        XCTAssertEqual(store.state.modes.planechase.cards.map(\.title), ["Second"])
    }

    @MainActor
    func testDrawModeCardRecyclesDiscardWhenDeckIsEmpty() throws {
        let store = try makeStore()
        let recycled = ModeCard(title: "Recycled", subtitle: "", detail: "")

        store.state.modes.archenemy = ModeDeck(
            kind: .archenemy, isEnabled: true, cards: [], discard: [recycled], currentCard: nil)

        store.drawModeCard(.archenemy)

        XCTAssertEqual(store.state.modes.archenemy.currentCard?.title, "Recycled")
        XCTAssertTrue(store.state.modes.archenemy.discard.isEmpty)
        XCTAssertTrue(store.state.modes.archenemy.cards.isEmpty)
    }

    @MainActor
    func testReshuffleModeMovesCurrentAndDiscardBackIntoDeck() throws {
        let store = try makeStore()
        let current = ModeCard(title: "Current", subtitle: "", detail: "")
        let discard = ModeCard(title: "Discard", subtitle: "", detail: "")

        store.state.modes.bounty = ModeDeck(
            kind: .bounty, isEnabled: true, cards: [], discard: [discard], currentCard: current)

        store.reshuffleMode(.bounty)

        XCTAssertNil(store.state.modes.bounty.currentCard)
        XCTAssertTrue(store.state.modes.bounty.discard.isEmpty)
        XCTAssertEqual(Set(store.state.modes.bounty.cards.map(\.title)), Set(["Current", "Discard"]))
    }
}
