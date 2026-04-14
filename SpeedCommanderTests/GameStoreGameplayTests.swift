import XCTest

@testable import SpeedCommander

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
    func testMultiStepUndoRestoresAllChanges() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        let startingLife = store.state.players[0].life

        store.adjustLife(for: playerID, by: -5)
        store.adjustLife(for: playerID, by: -3)
        store.adjustLife(for: playerID, by: -2)

        XCTAssertEqual(store.state.players[0].life, startingLife - 10)
        XCTAssertEqual(store.undoStack.count, 3)

        store.undo()
        XCTAssertEqual(store.state.players[0].life, startingLife - 8)
        XCTAssertTrue(store.canUndo)

        store.undo()
        XCTAssertEqual(store.state.players[0].life, startingLife - 5)
        XCTAssertTrue(store.canUndo)

        store.undo()
        XCTAssertEqual(store.state.players[0].life, startingLife)
        XCTAssertFalse(store.canUndo)
    }

    @MainActor
    func testUndoReversesTurnAdvance() throws {
        let store = try makeStore()
        let firstPlayerID = store.state.players[0].id
        store.state.activePlayerID = firstPlayerID
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        store.advanceTurn()

        XCTAssertEqual(store.state.turnNumber, 2)
        XCTAssertNotEqual(store.state.activePlayerID, firstPlayerID)

        store.undo()

        XCTAssertEqual(store.state.turnNumber, 1)
        XCTAssertEqual(store.state.activePlayerID, firstPlayerID)
    }

    @MainActor
    func testUndoReversesElimination() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.toggleElimination(for: playerID)
        XCTAssertTrue(store.state.players[0].isEliminated)

        store.undo()
        XCTAssertFalse(store.state.players[0].isEliminated)
    }

    @MainActor
    func testUndoStackClearedOnReset() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id

        store.adjustLife(for: playerID, by: -5)
        store.adjustLife(for: playerID, by: -3)
        XCTAssertEqual(store.undoStack.count, 2)

        store.resetGame()

        XCTAssertTrue(store.undoStack.isEmpty)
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
    func testToggleChessClockEnablesWhenDisabled() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        store.state.activePlayerID = playerID
        store.state.chessClock.isEnabled = false

        store.toggleChessClock()

        XCTAssertTrue(store.state.chessClock.isEnabled)
        XCTAssertTrue(store.state.chessClock.isRunning)
        XCTAssertEqual(store.state.chessClock.activePlayerID, playerID)
    }

    @MainActor
    func testToggleChessClockPausesSetsIsRunningFalse() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.activePlayerID = playerID
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = playerID
        store.state.chessClock.runningSince = store.now

        store.toggleChessClock()

        XCTAssertFalse(store.state.chessClock.isRunning)
    }

    @MainActor
    func testToggleChessClockResumeFromPauseSetsIsRunningTrue() throws {
        let store = try makeStore()
        let playerID = store.state.players[0].id
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.activePlayerID = playerID
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = playerID
        store.state.chessClock.runningSince = store.now

        store.toggleChessClock()
        XCTAssertFalse(store.state.chessClock.isRunning)

        store.toggleChessClock()
        XCTAssertTrue(store.state.chessClock.isRunning)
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

    // MARK: - Turn Counter

    @MainActor
    func testTurnCounterStartsAtOne() throws {
        let store = try makeStore()

        XCTAssertEqual(store.state.turnNumber, 1)
    }

    @MainActor
    func testTurnCounterIncrementsOnAdvance() throws {
        let store = try makeStore()
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        store.advanceTurn()
        XCTAssertEqual(store.state.turnNumber, 2)

        store.advanceTurn()
        XCTAssertEqual(store.state.turnNumber, 3)
    }

    @MainActor
    func testTurnCounterResetsOnNewGame() throws {
        let store = try makeStore()
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        store.advanceTurn()
        store.advanceTurn()
        XCTAssertEqual(store.state.turnNumber, 3)

        store.resetGame()

        XCTAssertEqual(store.state.turnNumber, 1)
    }

    @MainActor
    func testTurnCounterDoesNotAdvanceBeforeGameStarts() throws {
        let store = try makeStore()
        XCTAssertFalse(store.state.isGameStarted)

        store.advanceTurn()

        XCTAssertEqual(store.state.turnNumber, 1)
    }

    @MainActor
    func testTurnCounterSkipsEliminatedPlayers() throws {
        let store = try makeStore()
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        // Eliminate player 1 (index 1), so advancing from player 0 should go to player 2
        store.state.players[1].isEliminated = true

        store.advanceTurn()

        XCTAssertEqual(store.state.turnNumber, 2)
        XCTAssertEqual(store.state.activePlayerID, store.state.players[2].id)
    }

    @MainActor
    func testTurnCounterAdvancesWhenAllButOneEliminated() throws {
        let settings = AppSettings(
            startingLife: 40,
            defaultPlayerCount: 4,
            defaultChessMinutes: 20,
            prefersReducedAnimations: false,
            soundEnabled: false,
            orientationLock: .off,
            poisonThreshold: 10,
            commanderDamageThreshold: 21,
            autoEliminateOnZeroLife: true
        )
        let loadResult = PersistenceLoadResult(
            state: AppState.fresh(settings: settings) { $0.first?.id },
            history: [],
            recoveryMessages: []
        )
        let store = try makeStore(loadResult: loadResult)
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        // Eliminate all but player 0 and player 3
        store.state.players[1].isEliminated = true
        store.state.players[2].isEliminated = true

        store.advanceTurn()

        XCTAssertEqual(store.state.turnNumber, 2)
        XCTAssertEqual(store.state.activePlayerID, store.state.players[3].id)
    }

    @MainActor
    func testTurnCounterDoesNotAdvanceWithNoActivePlayer() throws {
        let store = try makeStore()
        store.state.activePlayerID = nil
        store.state.isGameStarted = true

        store.advanceTurn()

        XCTAssertEqual(store.state.turnNumber, 1)
    }

    @MainActor
    func testLastPlayerStandingIsDeclaredWinner() throws {
        let store = try makeStore()
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now
        store.state.gameClock.runningSince = store.now

        // Eliminate players 1 and 2, leaving only player 0 and player 3
        store.toggleElimination(for: store.state.players[1].id)
        store.toggleElimination(for: store.state.players[2].id)

        // No winner yet — two players remain
        XCTAssertNil(GameOutcomeRules.winnerID(players: store.state.players))

        // Eliminate player 3 — player 0 should be the winner
        store.toggleElimination(for: store.state.players[3].id)

        XCTAssertEqual(GameOutcomeRules.winnerID(players: store.state.players), store.state.players[0].id)
        XCTAssertTrue(store.state.gameLog.contains(where: { $0.message.contains("wins the game") }))
        XCTAssertNil(store.state.gameClock.runningSince, "Game clock should stop when winner is declared")
        XCTAssertFalse(store.state.chessClock.isRunning, "Chess clock should stop when winner is declared")
    }

    @MainActor
    func testAutoEliminationDeclaresWinnerWhenOneRemains() throws {
        let settings = AppSettings(
            startingLife: 40,
            defaultPlayerCount: 3,
            defaultChessMinutes: 20,
            prefersReducedAnimations: false,
            soundEnabled: false,
            orientationLock: .off,
            poisonThreshold: 10,
            commanderDamageThreshold: 21,
            autoEliminateOnZeroLife: true
        )
        let loadResult = PersistenceLoadResult(
            state: AppState.fresh(settings: settings) { $0.first?.id },
            history: [],
            recoveryMessages: []
        )
        let store = try makeStore(loadResult: loadResult)
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        // Eliminate player 1 manually
        store.toggleElimination(for: store.state.players[1].id)

        // Auto-eliminate player 2 via life reaching 0
        store.adjustLife(for: store.state.players[2].id, by: -40)

        XCTAssertTrue(store.state.players[2].isEliminated)
        XCTAssertEqual(GameOutcomeRules.winnerID(players: store.state.players), store.state.players[0].id)
        XCTAssertTrue(store.state.gameLog.contains(where: { $0.message.contains("wins the game") }))
    }

    @MainActor
    func testWinnerNotDeclaredBeforeGameStarts() throws {
        let store = try makeStore()
        XCTAssertFalse(store.state.isGameStarted)

        // Eliminate all but one player before the game starts
        store.toggleElimination(for: store.state.players[1].id)
        store.toggleElimination(for: store.state.players[2].id)
        store.toggleElimination(for: store.state.players[3].id)

        XCTAssertFalse(store.state.gameLog.contains(where: { $0.message.contains("wins the game") }))
    }

    @MainActor
    func testTurnCounterDoesNotAdvanceWhenAllPlayersEliminated() throws {
        let store = try makeStore()
        store.state.activePlayerID = store.state.players[0].id
        store.state.isGameStarted = true
        store.now = Date(timeIntervalSinceReferenceDate: 100)
        store.state.turnStartedAt = store.now

        for index in store.state.players.indices {
            store.state.players[index].isEliminated = true
        }

        store.advanceTurn()

        XCTAssertEqual(store.state.turnNumber, 1)
    }

}
