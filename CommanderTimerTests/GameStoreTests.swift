import XCTest

@testable import CommanderTimer

private struct FixedDateProvider: DateProviding {
    let value: Date

    func now() -> Date {
        value
    }
}

private struct PredictableRandomizer: Randomizing {
    let value: Int

    func int(in range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    func bool() -> Bool {
        value % 2 == 0
    }

    func element<T>(from values: [T]) -> T? {
        values.first
    }
}

@MainActor
private final class SilentSoundPlayer: SoundPlaying {
    var isEnabled = false

    func play(_ name: String) {}
}

@MainActor
private final class NoopHapticsProvider: HapticsProviding {
    func light() {}
    func medium() {}
    func heavy() {}
    func tick() {}
    func success() {}
    func warning() {}
    func error() {}
}

final class GameStoreTests: XCTestCase {
    private var temporaryDirectories: [URL] = []
    private var suiteNames: [String] = []

    override func tearDownWithError() throws {
        let fileManager = FileManager.default
        for directory in temporaryDirectories {
            try? fileManager.removeItem(at: directory)
        }
        for suiteName in suiteNames {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
        }
        temporaryDirectories.removeAll()
        suiteNames.removeAll()
        try super.tearDownWithError()
    }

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
                sourcePlayerID: UUID(),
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

        let nextID = TurnRules.nextAlivePlayerID(players: players, after: UUID())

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
    func testValidateStateSnapshotReportsMissingActivePlayer() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.activePlayerID = UUID()

        store.validateStateSnapshot(context: "test validation")

        XCTAssertEqual(reportedIssues, ["Active player is missing from player list after test validation."])
    }

    @MainActor
    func testValidateStateSnapshotReportsMissingChessClockActivePlayer() throws {
        var reportedIssues: [String] = []
        let store = try makeStore(
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        store.state.chessClock.activePlayerID = UUID()

        store.validateStateSnapshot(context: "clock validation")

        XCTAssertEqual(reportedIssues, ["Chess clock active player is missing from player list after clock validation."])
    }

    @MainActor
    func testValidateStateSnapshotReportsNoPlayersOnInitialLoad() throws {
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

        _ = try makeStore(
            loadResult: loadResult,
            invariantFailureHandler: { reportedIssues.append($0) }
        )

        XCTAssertEqual(
            reportedIssues,
            [
                "State has no players after initial load.",
                "Chess clock active player is missing from player list after initial load.",
            ]
        )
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

        store.playerStore.setPlayerCount(2)

        XCTAssertEqual(store.state.players.count, 2)
        XCTAssertEqual(store.state.players.map(\.seat), [1, 2])
        XCTAssertEqual(store.state.players.map(\.name), ["Player 1", "Player 2"])
        XCTAssertEqual(store.state.activePlayerID, store.state.players.first?.id)
        XCTAssertEqual(store.state.turnStartedAt, seededDate)
        XCTAssertEqual(store.state.chessClock.activePlayerID, store.state.players.first?.id)
        XCTAssertEqual(store.state.chessClock.runningSince, seededDate)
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
        let store = try makeStore()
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

    @MainActor
    func testRunRouletteThroughPublicStoreAPIEventuallyRestoresChosenPlayer() async throws {
        let store = try makeStore()
        let chosenPlayerID = store.state.players[0].id
        store.state.activePlayerID = chosenPlayerID

        store.runRoulette()

        XCTAssertNil(store.state.activePlayerID)

        await waitUntil("Expected roulette to finish and restore the chosen player.") {
            store.rouletteFinished && store.state.activePlayerID == chosenPlayerID
        }
    }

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
    func testPersistenceCoordinatorPersistImmediatelyAppendsRecoveryMessageOnSaveFailure() throws {
        let persistence = try makeBlockingPersistence()
        let store = GameStore(
            persistence: persistence,
            loadResult: PersistenceLoadResult(
                state: AppState.fresh { $0.first?.id },
                history: [],
                recoveryMessages: []
            ),
            startTicker: false,
            soundPlayer: SilentSoundPlayer(),
            haptics: NoopHapticsProvider(),
            dateProvider: FixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
            randomizer: PredictableRandomizer(value: 1),
            invariantFailureHandler: { _ in }
        )

        store.persistenceCoordinator.persistImmediately(reason: "test_failure")

        XCTAssertNotNil(persistence.lastSaveErrorMessage)
        XCTAssertEqual(
            store.persistenceRecoveryMessages,
            ["Could not save the latest game changes. Recent progress may be lost if the app closes."]
        )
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

    @MainActor
    private func makeStore(
        loadResult: PersistenceLoadResult = PersistenceLoadResult(
            state: AppState.fresh { $0.first?.id },
            history: [],
            recoveryMessages: []
        ),
        dateProvider: any DateProviding = FixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
        randomizer: any Randomizing = PredictableRandomizer(value: 1),
        invariantFailureHandler: @escaping (String) -> Void = { _ in }
    ) throws -> GameStore {
        let persistence = try makePersistence()
        return GameStore(
            persistence: persistence,
            loadResult: loadResult,
            startTicker: false,
            soundPlayer: SilentSoundPlayer(),
            haptics: NoopHapticsProvider(),
            dateProvider: dateProvider,
            randomizer: randomizer,
            invariantFailureHandler: invariantFailureHandler
        )
    }

    @MainActor
    private func makeBlockingPersistence() throws -> AppPersistence {
        let fileManager = FileManager.default
        let tempDirectory = fileManager.temporaryDirectory
            .appendingPathComponent("CommanderTimerBlockingPersistence-\(UUID().uuidString)", isDirectory: true)
        let blockingFile = tempDirectory.appendingPathComponent("blocked")
        try fileManager.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try Data("blocked".utf8).write(to: blockingFile)
        temporaryDirectories.append(tempDirectory)

        return AppPersistence(baseDirectoryURL: blockingFile)
    }

    @MainActor
    private func makePersistence() throws -> AppPersistence {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CommanderTimerTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "CommanderTimerTests.\(UUID().uuidString)"
        suiteNames.append(suiteName)
        let userDefaults = UserDefaults(suiteName: suiteName) ?? .standard
        userDefaults.removePersistentDomain(forName: suiteName)

        return AppPersistence(
            fileManager: .default,
            baseDirectoryURL: directory,
            userDefaults: userDefaults
        )
    }

    @MainActor
    private func waitUntil(
        _ message: @autoclosure () -> String,
        timeoutNanoseconds: UInt64 = 6_000_000_000,
        condition: @escaping @MainActor () -> Bool
    ) async {
        let deadline = DispatchTime.now().uptimeNanoseconds + timeoutNanoseconds
        while DispatchTime.now().uptimeNanoseconds < deadline {
            if condition() {
                return
            }
            await Task.yield()
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTFail(message())
    }
}
