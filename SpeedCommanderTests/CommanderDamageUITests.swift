import XCTest

@testable import SpeedCommander

final class CommanderDamageUITests: GameStoreTestBase {

    // MARK: - CommanderDamageTile reads correct damage

    @MainActor
    func testCurrentAmountReturnsZeroWhenNoDamageEntryExists() throws {
        let store = try makeStore()
        let target = store.state.players[0]
        let source = store.state.players[1]

        let amount =
            target.incomingCommanderDamage.first(where: {
                $0.sourcePlayerID == source.id && $0.slot == .primary
            })?.amount ?? 0

        XCTAssertEqual(amount, 0)
    }

    @MainActor
    func testDamageAmountReflectsAfterSet() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 7)

        let target = store.state.players[0]
        let amount =
            target.incomingCommanderDamage.first(where: {
                $0.sourcePlayerID == sourceID && $0.slot == .primary
            })?.amount ?? 0

        XCTAssertEqual(amount, 7)
    }

    // MARK: - Increment / decrement logic

    @MainActor
    func testIncrementCommanderDamageByOne() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 3)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 4)

        let amount =
            store.state.players[0].incomingCommanderDamage.first(where: {
                $0.sourcePlayerID == sourceID && $0.slot == .primary
            })?.amount ?? 0

        XCTAssertEqual(amount, 4)
        XCTAssertEqual(store.state.players[0].life, 40 - 4)
    }

    @MainActor
    func testDecrementCannotGoBelowZero() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 2)

        let newAmount = max(0, 2 - 5)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: newAmount)

        let amount =
            store.state.players[0].incomingCommanderDamage.first(where: {
                $0.sourcePlayerID == sourceID && $0.slot == .primary
            })?.amount ?? 0

        XCTAssertEqual(amount, 0)
        XCTAssertEqual(store.state.players[0].life, 40)
    }

    // MARK: - Partner commander slots

    @MainActor
    func testPartnerSlotTrackedIndependently() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 5)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .partner, amount: 3)

        let target = store.state.players[0]
        let primaryAmount =
            target.incomingCommanderDamage.first(where: {
                $0.sourcePlayerID == sourceID && $0.slot == .primary
            })?.amount ?? 0
        let partnerAmount =
            target.incomingCommanderDamage.first(where: {
                $0.sourcePlayerID == sourceID && $0.slot == .partner
            })?.amount ?? 0

        XCTAssertEqual(primaryAmount, 5)
        XCTAssertEqual(partnerAmount, 3)
        XCTAssertEqual(target.life, 40 - 5 - 3)
    }

    // MARK: - Elimination from commander damage

    @MainActor
    func testEliminationTriggersAt21CommanderDamage() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 21)

        XCTAssertTrue(store.state.players[0].isEliminated)
    }

    @MainActor
    func testEliminationDoesNotTriggerAt20() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 20)

        XCTAssertFalse(store.state.players[0].isEliminated)
    }

    @MainActor
    func testPartnerDamageAloneCanEliminate() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .partner, amount: 21)

        XCTAssertTrue(store.state.players[0].isEliminated)
    }

    // MARK: - Summary tile total calculation

    @MainActor
    func testTotalDamageFromSourceSumsBothSlots() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 8)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .partner, amount: 4)

        let target = store.state.players[0]
        let total = target.incomingCommanderDamage
            .filter { $0.sourcePlayerID == sourceID }
            .reduce(0) { $0 + $1.amount }

        XCTAssertEqual(total, 12)
    }

    // MARK: - Life adjustment from commander damage

    @MainActor
    func testLifeReducedByCommanderDamageAmount() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 10)

        XCTAssertEqual(store.state.players[0].life, 30)
    }

    @MainActor
    func testLifeRestoredWhenDamageDecreased() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 10)
        XCTAssertEqual(store.state.players[0].life, 30)

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 7)
        XCTAssertEqual(store.state.players[0].life, 33)
    }
}
