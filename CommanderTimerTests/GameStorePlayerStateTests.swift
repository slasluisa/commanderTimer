import XCTest

@testable import CommanderTimer

final class GameStorePlayerStateTests: GameStoreTestBase {

    @MainActor
    func testPlayerStoreSetPlayerCountReseatsPlayersAndReassignsRemovedActivePlayer() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 2_222)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let removedActivePlayerID = store.state.players[3].id
        store.state.activePlayerID = removedActivePlayerID
        store.state.turnStartedAt = seededDate.addingTimeInterval(-40)
        store.state.chessClock.activePlayerID = removedActivePlayerID
        store.state.chessClock.runningSince = seededDate.addingTimeInterval(-10)

        store.playerStore.setPlayerCount(3)

        XCTAssertEqual(store.state.players.count, 3)
        XCTAssertEqual(store.state.players.map(\.seat), [1, 2, 3])
        XCTAssertEqual(store.state.players.map(\.name), ["Player 1", "Player 2", "Player 3"])
        XCTAssertEqual(store.state.activePlayerID, store.state.players.first?.id)
        XCTAssertEqual(store.state.turnStartedAt, seededDate)
        XCTAssertEqual(store.state.chessClock.activePlayerID, store.state.players.first?.id)
        XCTAssertEqual(store.state.chessClock.runningSince, seededDate)
        XCTAssertEqual(Set(store.state.turnMetrics.map(\.playerID)), Set(store.state.players.map(\.id)))
        XCTAssertEqual(Set(store.state.chessClock.banks.map(\.playerID)), Set(store.state.players.map(\.id)))
    }

    @MainActor
    func testPlayerStoreSetPlayerCountClearsRemovedPriorityPlayerAndReturnsClockToActivePlayer() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 2_244)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let activePlayerID = store.state.players[0].id
        let removedPriorityPlayerID = store.state.players[3].id
        store.state.isGameStarted = true
        store.state.activePlayerID = activePlayerID
        store.state.priorityPlayerID = removedPriorityPlayerID
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = removedPriorityPlayerID
        store.state.chessClock.runningSince = seededDate.addingTimeInterval(-10)

        store.playerStore.setPlayerCount(3)

        XCTAssertNil(store.state.priorityPlayerID)
        XCTAssertEqual(store.state.activePlayerID, activePlayerID)
        XCTAssertEqual(store.state.chessClock.activePlayerID, activePlayerID)
        XCTAssertEqual(store.state.chessClock.runningSince, seededDate)
    }

    @MainActor
    func testInitialLoadNormalizesUnsupportedPlayerCounts() throws {
        var invalidState = AppState.fresh()
        invalidState.settings.defaultPlayerCount = 2
        invalidState.players = Array(invalidState.players.prefix(2))
        invalidState.activePlayerID = invalidState.players.first?.id
        invalidState.turnMetrics = Array(invalidState.turnMetrics.prefix(2))
        invalidState.chessClock.banks = Array(invalidState.chessClock.banks.prefix(2))
        invalidState.chessClock.activePlayerID = invalidState.players.first?.id
        let loadResult = PersistenceLoadResult(state: invalidState, history: [], recoveryMessages: [])

        let store = try makeStore(loadResult: loadResult)

        XCTAssertEqual(store.state.players.count, 3)
        XCTAssertEqual(store.state.settings.defaultPlayerCount, 3)
        XCTAssertEqual(store.state.players.map(\.seat), [1, 2, 3])
        XCTAssertEqual(Set(store.state.turnMetrics.map(\.playerID)), Set(store.state.players.map(\.id)))
        XCTAssertEqual(Set(store.state.chessClock.banks.map(\.playerID)), Set(store.state.players.map(\.id)))
    }

    @MainActor
    func testPlayerStoreToggleEliminationReassignsActivePlayer() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 2_333)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let activePlayerID = store.state.players[0].id
        let expectedNextPlayerID = store.state.players[1].id
        store.state.activePlayerID = activePlayerID
        store.state.chessClock.activePlayerID = activePlayerID
        store.state.chessClock.runningSince = seededDate.addingTimeInterval(-12)

        store.playerStore.toggleElimination(for: activePlayerID)

        XCTAssertEqual(store.state.activePlayerID, expectedNextPlayerID)
        XCTAssertEqual(store.state.turnStartedAt, seededDate)
        XCTAssertEqual(store.state.chessClock.activePlayerID, expectedNextPlayerID)
        XCTAssertEqual(store.state.chessClock.runningSince, seededDate)
    }

    @MainActor
    func testPlayerStoreToggleEliminationClearsPriorityForEliminatedPlayer() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 2_355)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let activePlayerID = store.state.players[0].id
        let priorityPlayerID = store.state.players[1].id
        store.state.isGameStarted = true
        store.state.activePlayerID = activePlayerID
        store.state.priorityPlayerID = priorityPlayerID
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = priorityPlayerID
        store.state.chessClock.runningSince = seededDate.addingTimeInterval(-12)

        store.playerStore.toggleElimination(for: priorityPlayerID)

        XCTAssertTrue(store.state.players[1].isEliminated)
        XCTAssertNil(store.state.priorityPlayerID)
        XCTAssertEqual(store.state.chessClock.activePlayerID, activePlayerID)
        XCTAssertEqual(store.state.chessClock.runningSince, seededDate)
    }

    @MainActor
    func testClockControllerHandleTickTimesOutActivePlayer() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 3_000)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let activePlayerID = store.state.players[0].id
        store.state.activePlayerID = activePlayerID
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = activePlayerID
        store.clockController.setBank(for: activePlayerID, seconds: 3)
        store.state.chessClock.runningSince = seededDate.addingTimeInterval(-5)

        store.clockController.handleTick(seededDate)

        XCTAssertEqual(store.remainingClock(for: activePlayerID), 0)
        XCTAssertTrue(store.state.players[0].isEliminated)
        XCTAssertEqual(store.state.toolHistory.first?.message, "\(store.state.players[0].name) timed out.")
    }

    @MainActor
    func testPublicPlayerConfigurationMutatorsUpdateStateAndCounters() throws {
        var settings = AppSettings.defaultSettings
        settings.defaultPlayerCount = 3
        let loadResult = PersistenceLoadResult(
            state: AppState.fresh(settings: settings) { $0.first?.id },
            history: [],
            recoveryMessages: []
        )
        let store = try makeStore(loadResult: loadResult)
        let playerID = store.state.players[0].id
        let originalCount = store.state.players.count
        let commanderTaxID = try XCTUnwrap(
            store.state.players[0].counters.first(where: { $0.name == "Commander Tax" })?.id
        )

        store.setStartingLife(35)
        store.setPlayerCount(originalCount + 1)
        store.setCommanderNames(for: playerID, primary: "Alela", partner: "Ishai")
        store.setMessages(for: playerID, victory: "Victory", defeat: "Defeat")
        store.setTheme(for: playerID, theme: PlayerTheme.presets[1])
        store.castCommander(for: playerID)
        store.addCustomCounter(for: playerID, name: "  ")
        store.addCustomCounter(for: playerID, name: "Energy Reserve")
        let customCounterID = try XCTUnwrap(
            store.state.players[0].counters.first(where: { $0.name == "Energy Reserve" })?.id
        )
        store.removeCounter(for: playerID, counterID: customCounterID)
        store.setCounter(for: playerID, counterID: commanderTaxID, value: 7)
        store.removeCounter(for: playerID, counterID: commanderTaxID)
        store.setOrientationLock(.landscape)

        let updatedPlayer = try XCTUnwrap(store.state.players.first(where: { $0.id == playerID }))
        let addedPlayer = try XCTUnwrap(store.state.players.last)

        XCTAssertEqual(store.state.settings.startingLife, 35)
        XCTAssertEqual(store.state.players.count, originalCount + 1)
        XCTAssertEqual(addedPlayer.life, 35)
        XCTAssertEqual(updatedPlayer.primaryCommanderName, "Alela")
        XCTAssertEqual(updatedPlayer.partnerCommanderName, "Ishai")
        XCTAssertEqual(updatedPlayer.victoryMessage, "Victory")
        XCTAssertEqual(updatedPlayer.defeatMessage, "Defeat")
        XCTAssertEqual(updatedPlayer.theme, PlayerTheme.presets[1])
        XCTAssertEqual(
            updatedPlayer.counters.first(where: { $0.name == "Commander Tax" })?.value,
            0
        )
        XCTAssertNil(updatedPlayer.counters.first(where: { $0.name == "Energy Reserve" }))
        XCTAssertEqual(store.state.settings.orientationLock, .landscape)
    }

    @MainActor
    func testRunRouletteThroughPublicStoreAPIEventuallyRestoresChosenPlayer() async throws {
        let store = try makeStore()
        let chosenPlayerID = store.state.players[0].id
        store.state.activePlayerID = chosenPlayerID

        store.runRoulette()

        XCTAssertNil(store.state.activePlayerID)

        await gameStoreWaitUntil("Expected roulette to finish and restore the chosen player.") {
            store.rouletteFinished && store.state.activePlayerID == chosenPlayerID
        }
    }

    @MainActor
    func testSetLifeUpdatesPlayerLifeTotal() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.setLife(for: playerID, to: 42)

        XCTAssertEqual(store.state.players[0].life, 42)
    }

    @MainActor
    func testSetLifeToZeroTriggersElimination() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.setLife(for: playerID, to: 0)

        XCTAssertTrue(store.state.players[0].isEliminated)
    }

    @MainActor
    func testSetLifeLogsTransition() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.setLife(for: playerID, to: 42)

        let logEntry = store.state.gameLog.first
        XCTAssertNotNil(logEntry)
        XCTAssertTrue(logEntry?.message.contains("40") == true)
        XCTAssertTrue(logEntry?.message.contains("42") == true)
    }

    @MainActor
    func testRenamePlayerUpdatesName() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.renamePlayer(playerID, to: "Alela")

        XCTAssertEqual(store.state.players[0].name, "Alela")
    }

    @MainActor
    func testRenamePlayerWithEmptyStringFallsBackToDefault() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        let seat = store.state.players[0].seat

        store.renamePlayer(playerID, to: "")

        XCTAssertEqual(store.state.players[0].name, "Player \(seat)")
    }

    @MainActor
    func testArchiveCurrentGameCapturesWinnerAndHistory() throws {
        let store = try makeStore()
        let winnerName = store.state.players[0].name

        store.state.gameClock = StopwatchState(accumulated: 120, runningSince: nil)
        store.state.turnNumber = 8
        store.state.players[1].isEliminated = true
        store.state.players[2].isEliminated = true
        store.state.players[3].isEliminated = true

        store.archiveCurrentGame()

        XCTAssertEqual(store.gameHistory.count, 1)
        XCTAssertEqual(store.gameHistory.first?.winnerName, winnerName)
        XCTAssertEqual(store.gameHistory.first?.turnCount, 8)
    }
}
