import XCTest
@testable import CommanderTimer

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
        let endingBank = store.state.chessClock.banks.first(where: { $0.playerID == firstPlayerID })?.secondsRemaining ?? 0
        XCTAssertEqual(endingBank, (startingBank ?? 0) - turnLength, accuracy: 0.1)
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
    private func makeStore() throws -> GameStore {
        SoundManager.shared.isEnabled = false
        let persistence = try makePersistence()
        let loadResult = PersistenceLoadResult(
            state: AppState.fresh(),
            history: [],
            recoveryMessages: []
        )
        return GameStore(persistence: persistence, loadResult: loadResult, startTicker: false)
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
}
