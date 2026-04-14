import XCTest

@testable import SpeedCommander

final class GameStoreFormattingTests: GameStoreTestBase {

    @MainActor
    func testClockAndBankMutatorsUpdateStateThroughPublicStoreAPI() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 6_000)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let activePlayerID = store.state.players[0].id
        store.state.activePlayerID = activePlayerID
        store.state.gameClock.accumulated = 10

        store.toggleGameClock()

        XCTAssertEqual(store.state.gameClock.runningSince, seededDate)

        store.now = seededDate.addingTimeInterval(15)
        store.toggleGameClock()

        XCTAssertNil(store.state.gameClock.runningSince)
        XCTAssertEqual(store.state.gameClock.accumulated, 25, accuracy: 0.1)
        XCTAssertEqual(store.elapsed(for: store.state.gameClock), 25, accuracy: 0.1)

        store.setBank(for: activePlayerID, seconds: 480)
        XCTAssertEqual(store.remainingClock(for: activePlayerID), 480, accuracy: 0.1)

        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = activePlayerID
        store.state.chessClock.runningSince = seededDate
        store.now = seededDate.addingTimeInterval(30)

        store.setChessMinutes(5)

        XCTAssertEqual(store.state.settings.defaultChessMinutes, 5)
        XCTAssertEqual(store.state.chessClock.minutesPerPlayer, 5)
        XCTAssertEqual(store.remainingClock(for: activePlayerID), 270, accuracy: 0.1)
    }
}
