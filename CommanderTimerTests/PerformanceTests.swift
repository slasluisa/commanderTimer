import XCTest

@testable import CommanderTimer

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
}
