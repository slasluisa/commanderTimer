import XCTest

@testable import SpeedCommander

final class GameStoreTokenTests: GameStoreTestBase {

    @MainActor
    func testTokensStartEmpty() throws {
        let store = try makeStore()

        XCTAssertNil(store.state.tokens.monarchID)
        XCTAssertNil(store.state.tokens.initiativeID)
        XCTAssertEqual(store.state.tokens.dayNight, .none)
    }

    @MainActor
    func testSetMonarchAssignsPlayerID() throws {
        let store = try makeStore()
        let playerID = store.state.players[1].id

        store.setMonarch(playerID)

        XCTAssertEqual(store.state.tokens.monarchID, playerID)
    }

    @MainActor
    func testSetMonarchToSamePlayerClearsMonarch() throws {
        let store = try makeStore()
        let playerID = store.state.players[1].id

        store.setMonarch(playerID)
        store.setMonarch(playerID)

        XCTAssertNil(store.state.tokens.monarchID)
    }

    @MainActor
    func testSetInitiativeAssignsPlayerID() throws {
        let store = try makeStore()
        let playerID = store.state.players[2].id

        store.setInitiative(playerID)

        XCTAssertEqual(store.state.tokens.initiativeID, playerID)
    }

    @MainActor
    func testSetInitiativeToSamePlayerClearsInitiative() throws {
        let store = try makeStore()
        let playerID = store.state.players[2].id

        store.setInitiative(playerID)
        store.setInitiative(playerID)

        XCTAssertNil(store.state.tokens.initiativeID)
    }

    @MainActor
    func testToggleDayNightCyclesFromNoneToDayToNight() throws {
        let store = try makeStore()

        XCTAssertEqual(store.state.tokens.dayNight, .none)

        store.toggleDayNight()
        XCTAssertEqual(store.state.tokens.dayNight, .day)

        store.toggleDayNight()
        XCTAssertEqual(store.state.tokens.dayNight, .night)

        store.toggleDayNight()
        XCTAssertEqual(store.state.tokens.dayNight, .day)
    }

    @MainActor
    func testClearDayNightResetsToNone() throws {
        let store = try makeStore()

        store.toggleDayNight()
        XCTAssertEqual(store.state.tokens.dayNight, .day)

        store.clearDayNight()
        XCTAssertEqual(store.state.tokens.dayNight, .none)
    }
}
