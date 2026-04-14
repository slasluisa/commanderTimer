import XCTest

@testable import SpeedCommander

final class PerformanceTests: GameStoreTestBase {

    @MainActor
    func testPersistenceSaveRoundTripPerformance() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh { $0.first?.id }
        state.players[0].name = "Performance Test Player"
        state.turnNumber = 12

        measure {
            persistence.saveState(state)
            _ = persistence.loadAppData()
        }
    }

    @MainActor
    func testStateRestorationFromDiskPerformance() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh { $0.first?.id }
        state.players[0].name = "Restoration Test"
        state.turnNumber = 20
        let history = (0..<10).map { index in
            CompletedGame(
                duration: Double(index * 60),
                turnCount: index + 3,
                players: [
                    CompletedPlayer(
                        name: "Player 1",
                        finalLife: 40 - index,
                        wasEliminated: false,
                        commanderName: "Test Commander",
                        turnsTaken: index + 1,
                        poisonCounters: 0
                    )
                ],
                winnerName: "Player 1"
            )
        }
        persistence.saveState(state)
        persistence.saveHistory(history)

        measure {
            _ = persistence.loadAppData()
        }
    }

    @MainActor
    func testGameStoreCreationPerformance() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh { $0.first?.id }
        state.players[0].name = "Store Creation Test"
        persistence.saveState(state)

        measure {
            _ = GameStore(
                persistence: persistence,
                startTicker: false,
                soundPlayer: SilentSoundPlayer(),
                haptics: NoopHapticsProvider(),
                dateProvider: FixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
                randomizer: PredictableRandomizer(value: 1)
            )
        }
    }

    @MainActor
    func testTurnAdvancementPerformance() throws {
        let store = try makeStore()
        store.state.isGameStarted = true
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true

        measure {
            for _ in 0..<100 {
                let activeID = store.state.activePlayerID ?? store.state.players[0].id
                store.state.activePlayerID = activeID
                store.state.chessClock.activePlayerID = activeID
                store.state.chessClock.runningSince = Date(timeIntervalSinceReferenceDate: 0)
                store.state.turnStartedAt = Date(timeIntervalSinceReferenceDate: 0)
                store.now = Date(timeIntervalSinceReferenceDate: 10)
                store.advanceTurn()
            }
        }
    }

    @MainActor
    func testBackgroundPersistenceFlushStaysWithinBudget() throws {
        let store = try makeStore()
        store.state.players[0].name = "Atraxa"
        store.state.players[1].name = "Giada"
        store.state.players[2].name = "Muldrotha"
        store.state.players[3].name = "Isshin"
        store.state.turnNumber = 18
        store.state.isGameStarted = true
        store.state.toolHistory = (0..<12).map { ToolHistoryEntry(message: "Budget action \($0)") }
        store.gameHistory = (0..<10).map { index in
            CompletedGame(
                duration: Double((index + 1) * 420),
                turnCount: index + 5,
                players: [
                    CompletedPlayer(
                        name: "Player 1",
                        finalLife: 40 - index,
                        wasEliminated: false,
                        commanderName: "Atraxa, Praetors' Voice",
                        turnsTaken: index + 2,
                        poisonCounters: index
                    )
                ],
                winnerName: "Player 1"
            )
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        store.handleAppDidEnterBackground()
        let elapsed = CFAbsoluteTimeGetCurrent() - startTime

        XCTAssertLessThan(
            elapsed,
            0.25,
            "Expected immediate background persistence to stay within the 0.25 second budget for a normal payload."
        )
        XCTAssertNil(store.persistence.lastSaveErrorMessage)
    }
}
