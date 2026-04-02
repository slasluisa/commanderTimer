import XCTest

@testable import CommanderTimer

final class GameStoreGameplayTests: GameStoreTestBase {

    func testEliminationRulesPreferLifeThreshold() {
        var player = PlayerState.fresh(index: 0, startingLife: 40)
        player.life = 0
        player.counters[0].value = 12

        let reason = EliminationRules.eliminationReason(for: player, settings: .defaultSettings)

        XCTAssertEqual(reason, "\(player.name) eliminated (life <= 0)")
    }

    func testEliminationRulesDetectCommanderDamage() {
        var player = PlayerState.fresh(index: 0, startingLife: 40)
        player.incomingCommanderDamage = [
            CommanderDamageEntry(
                sourcePlayerID: PlayerID(),
                sourcePlayerName: "Atraxa",
                slot: .primary,
                amount: 21
            )
        ]

        let reason = EliminationRules.eliminationReason(for: player, settings: .defaultSettings)

        XCTAssertEqual(reason, "\(player.name) eliminated (21 commander damage from Atraxa)")
    }

    func testEliminationRulesDetectPoisonThreshold() {
        var player = PlayerState.fresh(index: 0, startingLife: 40)
        if let poisonIndex = player.counters.firstIndex(where: { $0.name == "Poison" }) {
            player.counters[poisonIndex].value = 10
        }

        let reason = EliminationRules.eliminationReason(for: player, settings: .defaultSettings)

        XCTAssertEqual(reason, "\(player.name) eliminated (10 poison)")
    }

    func testEliminationRulesSkipZeroLifeWhenDisabled() {
        var player = PlayerState.fresh(index: 0, startingLife: 40)
        player.life = 0
        let settings = AppSettings(
            startingLife: 40,
            defaultPlayerCount: 4,
            defaultChessMinutes: 20,
            prefersReducedAnimations: false,
            soundEnabled: true,
            orientationLock: .off,
            poisonThreshold: 10,
            commanderDamageThreshold: 21,
            autoEliminateOnZeroLife: false
        )

        let reason = EliminationRules.eliminationReason(for: player, settings: settings)

        XCTAssertNil(reason)
    }

    func testTurnRulesChooseNextAlivePlayer() {
        var players = (0..<4).map { PlayerState.fresh(index: $0, startingLife: 40) }
        players[1].isEliminated = true
        players[2].isEliminated = true

        let nextID = TurnRules.nextAlivePlayerID(players: players, after: players[0].id)

        XCTAssertEqual(nextID, players[3].id)
    }

    func testTurnRulesWrapAroundToFirstAlivePlayer() {
        var players = (0..<4).map { PlayerState.fresh(index: $0, startingLife: 40) }
        players[1].isEliminated = true
        players[2].isEliminated = true

        let nextID = TurnRules.nextAlivePlayerID(players: players, after: players[3].id)

        XCTAssertEqual(nextID, players[0].id)
    }

    func testTurnRulesReturnFirstAlivePlayerWhenCurrentPlayerMissing() {
        var players = (0..<3).map { PlayerState.fresh(index: $0, startingLife: 40) }
        players[0].isEliminated = true

        let nextID = TurnRules.nextAlivePlayerID(players: players, after: PlayerID())

        XCTAssertEqual(nextID, players[1].id)
    }

    func testTurnRulesReturnNilWhenEveryoneIsEliminated() {
        var players = (0..<3).map { PlayerState.fresh(index: $0, startingLife: 40) }
        for index in players.indices {
            players[index].isEliminated = true
        }

        let nextID = TurnRules.nextAlivePlayerID(players: players, after: players[0].id)

        XCTAssertNil(nextID)
    }

    func testGameOutcomeRulesReturnSoleRemainingPlayer() {
        var players = (0..<4).map { PlayerState.fresh(index: $0, startingLife: 40) }
        players[1].isEliminated = true
        players[2].isEliminated = true
        players[3].isEliminated = true

        let winnerName = GameOutcomeRules.winnerName(players: players)

        XCTAssertEqual(winnerName, players[0].name)
    }

    @MainActor
    func testCommanderDamageResetRestoresLife() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id
        let startingLife = store.state.players[0].life

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 7)

        XCTAssertEqual(store.state.players[0].life, startingLife - 7)
        XCTAssertEqual(store.state.players[0].incomingCommanderDamage.count, 1)

        store.resetCommanderDamage(for: targetID)

        XCTAssertEqual(store.state.players[0].life, startingLife)
        XCTAssertTrue(store.state.players[0].incomingCommanderDamage.isEmpty)
    }

    @MainActor
    func testZeroLifeEliminationMarksPlayerOut() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.setLife(for: playerID, to: 1)
        store.adjustLife(for: playerID, by: -1)

        XCTAssertTrue(store.state.players[0].isEliminated)
    }

    @MainActor
    func testUndoRestoresPreviousPlayerState() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        let startingLife = store.state.players[0].life

        store.adjustLife(for: playerID, by: -4)
        XCTAssertTrue(store.canUndo)

        store.undo()

        XCTAssertEqual(store.state.players[0].life, startingLife)
        XCTAssertFalse(store.canUndo)
    }

    @MainActor
    func testUndoWithoutSnapshotDoesNothing() throws {
        let store = try makeStore()
        let startingLife = store.state.players[0].life

        store.undo()

        XCTAssertEqual(store.state.players[0].life, startingLife)
        XCTAssertFalse(store.canUndo)
    }

    @MainActor
    func testAdvanceTurnTracksMetricsAndMovesToNextPlayer() throws {
        let store = try makeStore()
        let firstPlayerID = store.state.players[0].id
        let secondPlayerID = store.state.players[1].id
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let turnLength: TimeInterval = 25
        let startingBank = store.state.chessClock.banks.first(where: { $0.playerID == firstPlayerID })?.secondsRemaining

        store.now = now
        store.state.activePlayerID = firstPlayerID
        store.state.isGameStarted = true
        store.state.turnStartedAt = now.addingTimeInterval(-turnLength)
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = firstPlayerID
        store.state.chessClock.runningSince = now.addingTimeInterval(-turnLength)

        store.advanceTurn()

        XCTAssertEqual(store.state.activePlayerID, secondPlayerID)
        XCTAssertEqual(store.state.turnNumber, 2)
        XCTAssertEqual(store.turnsTaken(for: firstPlayerID), 1)
        XCTAssertEqual(store.totalTurnTime(for: firstPlayerID), turnLength, accuracy: 0.1)
        let endingBank =
            store.state.chessClock.banks.first(where: { $0.playerID == firstPlayerID })?.secondsRemaining ?? 0
        XCTAssertEqual(endingBank, (startingBank ?? 0) - turnLength, accuracy: 0.1)
    }

    @MainActor
    func testPoisonCounterEliminationMarksPlayerOut() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        let poisonCounterID = try XCTUnwrap(store.state.players[0].counters.first(where: { $0.name == "Poison" })?.id)

        store.setCounter(for: playerID, counterID: poisonCounterID, value: store.state.settings.poisonThreshold)

        XCTAssertTrue(store.state.players[0].isEliminated)
        XCTAssertTrue(store.state.gameLog.first?.message.contains("poison") == true)
    }

    @MainActor
    func testCommanderDamageUpdateReplacesExistingEntryAndAdjustsLifeByDelta() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id
        let startingLife = store.state.players[0].life

        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 5)
        store.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: .primary, amount: 9)

        let target = try XCTUnwrap(store.state.players.first(where: { $0.id == targetID }))
        XCTAssertEqual(target.life, startingLife - 9)
        XCTAssertEqual(target.incomingCommanderDamage.count, 1)
        XCTAssertEqual(target.incomingCommanderDamage.first?.amount, 9)
    }

    @MainActor
    func testCommanderDamageThresholdEliminatesPlayer() throws {
        let store = try makeStore()
        let targetID = store.state.players[0].id
        let sourceID = store.state.players[1].id

        store.setCommanderDamage(
            targetID: targetID,
            sourceID: sourceID,
            slot: .primary,
            amount: store.state.settings.commanderDamageThreshold
        )

        XCTAssertTrue(store.state.players[0].isEliminated)
        XCTAssertTrue(store.state.gameLog.first?.message.contains("commander damage") == true)
    }

    @MainActor
    func testToggleChessClockBanksElapsedTimeWhenPausing() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        let now = Date(timeIntervalSinceReferenceDate: 2_000)

        store.now = now
        store.state.activePlayerID = playerID
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = playerID
        store.state.chessClock.runningSince = now.addingTimeInterval(-12)

        let before = store.state.chessClock.banks.first(where: { $0.playerID == playerID })?.secondsRemaining ?? 0
        store.toggleChessClock()
        let paused = store.state.chessClock.banks.first(where: { $0.playerID == playerID })?.secondsRemaining ?? 0

        XCTAssertFalse(store.state.chessClock.isRunning)
        XCTAssertEqual(paused, before - 12, accuracy: 0.1)

        store.toggleChessClock()

        XCTAssertTrue(store.state.chessClock.isRunning)
        XCTAssertEqual(store.state.chessClock.activePlayerID, playerID)
    }

    @MainActor
    func testStoreInitialNowUsesInjectedDateProvider() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 12_345)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))

        XCTAssertEqual(store.now, seededDate)
    }

    @MainActor
    func testTurnEngineStartGameStartsTurnAndClocks() throws {
        let seededDate = Date(timeIntervalSinceReferenceDate: 4_321)
        let store = try makeStore(dateProvider: FixedDateProvider(value: seededDate))
        let activePlayerID = store.state.players[1].id
        store.state.activePlayerID = activePlayerID

        store.turnEngine.startGame()

        XCTAssertTrue(store.state.isGameStarted)
        XCTAssertEqual(store.state.turnStartedAt, seededDate)
        XCTAssertEqual(store.state.gameClock.runningSince, seededDate)
        XCTAssertTrue(store.state.chessClock.isRunning)
        XCTAssertEqual(store.state.chessClock.activePlayerID, activePlayerID)
        XCTAssertEqual(store.state.chessClock.runningSince, seededDate)
    }

    @MainActor
    func testResetGameAppliesRequestedPlayerCountAndGhostSeat() throws {
        let store = try makeStore()

        store.resetGame(playerCount: 3, ghostSeatIndex: 9)

        XCTAssertEqual(store.state.players.count, 3)
        XCTAssertEqual(store.state.settings.defaultPlayerCount, 3)
        XCTAssertEqual(store.state.ghostSeatIndex, 3)
    }

    @MainActor
    func testResetGameClampsUnsupportedPlayerCountIntoSupportedRange() throws {
        let store = try makeStore()

        store.resetGame(playerCount: 2)

        XCTAssertEqual(store.state.players.count, 3)
        XCTAssertEqual(store.state.settings.defaultPlayerCount, 3)
    }

    @MainActor
    func testValidateStateSnapshotReportsMissingActivePlayer() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.activePlayerID = PlayerID()

        store.validateStateSnapshot(context: "test validation")

        XCTAssertEqual(reportedIssues, ["Active player is missing from player list after test validation."])
    }

    @MainActor
    func testValidateStateSnapshotReportsMissingPriorityPlayer() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.priorityPlayerID = PlayerID()

        store.validateStateSnapshot(context: "priority validation")

        XCTAssertEqual(reportedIssues, ["Priority player is missing from player list after priority validation."])
    }

    @MainActor
    func testValidateStateSnapshotReportsMissingChessClockActivePlayer() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.chessClock.activePlayerID = PlayerID()

        store.validateStateSnapshot(context: "clock validation")

        XCTAssertEqual(
            reportedIssues,
            ["Chess clock active player is missing from player list after clock validation."]
        )
    }

    @MainActor
    func testValidateStateSnapshotReportsGhostSeatForNonThreePlayerGame() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.ghostSeatIndex = 0

        store.validateStateSnapshot(context: "ghost validation")

        XCTAssertEqual(reportedIssues, ["Ghost seat index is set for non-3-player game after ghost validation."])
    }

    @MainActor
    func testInitialLoadRecoversFromMissingPlayersIntoSupportedRange() throws {
        var reportedIssues: [String] = []
        var invalidState = AppState.fresh { $0.first?.id }
        invalidState.players = []
        invalidState.activePlayerID = nil
        invalidState.turnMetrics = []
        invalidState.chessClock.banks = []
        let loadResult = PersistenceLoadResult(
            state: invalidState,
            history: [],
            recoveryMessages: []
        )

        let store = try makeStore(
            loadResult: loadResult,
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        XCTAssertTrue(reportedIssues.isEmpty)
        XCTAssertEqual(store.state.players.count, 3)
        XCTAssertEqual(Set(store.state.turnMetrics.map(\.playerID)), Set(store.state.players.map(\.id)))
        XCTAssertEqual(Set(store.state.chessClock.banks.map(\.playerID)), Set(store.state.players.map(\.id)))
    }

    @MainActor
    func testValidateStateSnapshotDoesNotEscalateMissingMetricsOrBanks() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.turnMetrics.removeAll()
        store.state.chessClock.banks.removeAll()

        store.validateStateSnapshot(context: "missing ancillary state")

        XCTAssertTrue(reportedIssues.isEmpty)
    }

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
