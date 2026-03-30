import XCTest
@testable import CommanderTimer

final class AppPersistenceTests: XCTestCase {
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
    func testSaveAndLoadRoundTripsSettingsAndHistory() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh()
        state.settings.startingLife = 30
        state.settings.defaultPlayerCount = 3
        let history = [
            CompletedGame(
                duration: 180,
                turnCount: 6,
                players: [
                    CompletedPlayer(
                        name: "Player 1",
                        finalLife: 12,
                        wasEliminated: false,
                        commanderName: "Atraxa",
                        turnsTaken: 3,
                        poisonCounters: 2
                    )
                ],
                winnerName: "Player 1"
            )
        ]

        persistence.saveState(state)
        persistence.saveHistory(history)
        let loaded = persistence.loadAppData()

        XCTAssertEqual(loaded.state.settings.startingLife, 30)
        XCTAssertEqual(loaded.state.settings.defaultPlayerCount, 3)
        XCTAssertEqual(loaded.history.count, 1)
        XCTAssertEqual(loaded.history.first?.winnerName, "Player 1")
    }

    @MainActor
    func testCorruptedStateIsRecoveredAndQuarantined() throws {
        let persistence = try makePersistence()
        let stateURL = try persistence.ensureBaseDirectory().appendingPathComponent("app-state.json")

        try Data("not json".utf8).write(to: stateURL)
        let loaded = persistence.loadAppData()
        let contents = try FileManager.default.contentsOfDirectory(
            at: try persistence.ensureBaseDirectory(),
            includingPropertiesForKeys: nil
        )

        XCTAssertEqual(loaded.state.players.count, AppState.fresh().players.count)
        XCTAssertTrue(loaded.recoveryMessages.contains("Recovered from corrupted saved game state."))
        XCTAssertTrue(contents.contains { $0.lastPathComponent.contains("app-state.corrupted-") })
    }

    @MainActor
    private func makePersistence() throws -> AppPersistence {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CommanderTimerPersistenceTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "CommanderTimerPersistenceTests.\(UUID().uuidString)"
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
