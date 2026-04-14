import XCTest

@testable import SpeedCommander

@MainActor
private final class PersistenceSilentSoundPlayer: SoundPlaying {
    var isEnabled = false

    func play(_ name: String) {}
}

@MainActor
private final class PersistenceNoopHapticsProvider: HapticsProviding {
    func light() {}
    func medium() {}
    func heavy() {}
    func tick() {}
    func success() {}
    func warning() {}
    func error() {}
}

private struct PersistenceFixedDateProvider: DateProviding {
    let value: Date

    func now() -> Date {
        value
    }
}

private struct PersistenceRandomizer: Randomizing {
    func int(in range: ClosedRange<Int>) -> Int {
        range.lowerBound
    }

    func bool() -> Bool {
        true
    }

    func element<T>(from values: [T]) -> T? {
        values.first
    }
}

private struct TestPersistedEnvelope<T: Codable>: Codable {
    let version: Int
    let payload: T
}

private struct TestDiagnosticsEnvelope: Decodable {
    let version: Int
    let events: [DiagnosticEvent]
}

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
    func testSavedStateUsesVersionedEnvelope() throws {
        let persistence = try makePersistence()
        let state = AppState.fresh()

        persistence.saveState(state)

        let url = try persistence.ensureBaseDirectory().appendingPathComponent("app-state.json")
        let data = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestPersistedEnvelope<AppState>.self, from: data)

        XCTAssertEqual(envelope.version, 1)
        XCTAssertEqual(envelope.payload.players.count, state.players.count)
    }

    @MainActor
    func testUnversionedFileStorageIsMigratedOnLoad() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh()
        state.players[0].name = "Migrated Player"
        let url = try persistence.ensureBaseDirectory().appendingPathComponent("app-state.json")

        try JSONEncoder().encode(state).write(to: url, options: .atomic)
        let loaded = persistence.loadAppData()
        let migratedData = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestPersistedEnvelope<AppState>.self, from: migratedData)

        XCTAssertEqual(loaded.state.players[0].name, "Migrated Player")
        XCTAssertTrue(loaded.recoveryMessages.contains("Migrated saved game state from unversioned file storage."))
        XCTAssertEqual(envelope.version, 1)
        XCTAssertEqual(envelope.payload.players[0].name, "Migrated Player")
    }

    @MainActor
    func testOlderVersionedStateFileIsMigratedOnLoad() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh()
        state.players[0].name = "Schema Migrated"
        let url = try persistence.ensureBaseDirectory().appendingPathComponent("app-state.json")
        let oldEnvelope = TestPersistedEnvelope(version: 0, payload: state)

        try JSONEncoder().encode(oldEnvelope).write(to: url, options: .atomic)
        let loaded = persistence.loadAppData()
        let migratedData = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestPersistedEnvelope<AppState>.self, from: migratedData)

        XCTAssertEqual(loaded.state.players[0].name, "Schema Migrated")
        XCTAssertTrue(loaded.recoveryMessages.contains("Migrated saved game state from file schema v0."))
        XCTAssertEqual(envelope.version, 1)
    }

    @MainActor
    func testWriteFailureIsExposedForDevelopers() throws {
        let fileManager = FileManager.default
        let tempDirectory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let blockingFile = tempDirectory.appendingPathComponent("blocked")
        try fileManager.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try Data("blocked".utf8).write(to: blockingFile)
        temporaryDirectories.append(tempDirectory)

        let persistence = AppPersistence(baseDirectoryURL: blockingFile)
        persistence.saveState(AppState.fresh())

        XCTAssertNotNil(persistence.lastSaveErrorMessage)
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
    func testCorruptedHistoryIsRecoveredAndQuarantined() throws {
        let persistence = try makePersistence()
        let historyURL = try persistence.ensureBaseDirectory().appendingPathComponent("game-history.json")

        try Data("not json".utf8).write(to: historyURL)
        let loaded = persistence.loadAppData()
        let contents = try FileManager.default.contentsOfDirectory(
            at: try persistence.ensureBaseDirectory(),
            includingPropertiesForKeys: nil
        )

        XCTAssertTrue(loaded.history.isEmpty)
        XCTAssertTrue(loaded.recoveryMessages.contains("Recovered from corrupted game history."))
        XCTAssertTrue(contents.contains { $0.lastPathComponent.contains("game-history.corrupted-") })
    }

    @MainActor
    func testLoadAppDataPreservesHealthyStateWhenHistoryFileIsCorrupted() throws {
        let persistence = try makePersistence()
        let baseDirectory = try persistence.ensureBaseDirectory()
        var state = AppState.fresh()
        state.players[0].name = "Healthy State"

        persistence.saveState(state)
        try Data("broken history".utf8).write(to: baseDirectory.appendingPathComponent("game-history.json"))

        let loaded = persistence.loadAppData()

        XCTAssertEqual(loaded.state.players[0].name, "Healthy State")
        XCTAssertTrue(loaded.history.isEmpty)
        XCTAssertTrue(loaded.recoveryMessages.contains("Recovered from corrupted game history."))
    }

    @MainActor
    func testGameStoreLaunchLoadsPersistedStateAndHistory() throws {
        let persistence = try makePersistence()
        var state = AppState.fresh { $0.last?.id }
        state.players[0].name = "Atraxa"
        state.turnNumber = 4
        let history = [
            CompletedGame(
                duration: 420,
                turnCount: 9,
                players: [
                    CompletedPlayer(
                        name: "Atraxa",
                        finalLife: 18,
                        wasEliminated: false,
                        commanderName: "Atraxa, Praetors' Voice",
                        turnsTaken: 4,
                        poisonCounters: 3
                    )
                ],
                winnerName: "Atraxa"
            )
        ]
        persistence.saveState(state)
        persistence.saveHistory(history)

        let store = makeStore(persistence: persistence)

        XCTAssertEqual(store.state.players[0].name, "Atraxa")
        XCTAssertEqual(store.state.turnNumber, 4)
        XCTAssertEqual(store.state.activePlayerID, state.activePlayerID)
        XCTAssertEqual(store.gameHistory.count, 1)
        XCTAssertEqual(store.gameHistory.first?.winnerName, "Atraxa")
        XCTAssertTrue(store.persistenceRecoveryMessages.isEmpty)
    }

    @MainActor
    func testGameStorePersistsStateAcrossRelaunch() async throws {
        let persistence = try makePersistence()
        let store = makeStore(persistence: persistence)
        let playerID = store.state.players[0].id

        store.renamePlayer(playerID, to: "Persisted Player")
        store.setSoundEnabled(false)
        await waitForPersistenceDebounce()

        let relaunched = makeStore(persistence: persistence)

        XCTAssertEqual(relaunched.state.players[0].name, "Persisted Player")
        XCTAssertFalse(relaunched.state.settings.soundEnabled)
    }

    @MainActor
    func testGameStoreBackgroundPersistImmediatelySurvivesRelaunch() throws {
        let persistence = try makePersistence()
        let store = makeStore(persistence: persistence)
        let playerID = store.state.players[0].id

        store.renamePlayer(playerID, to: "Background Save")
        store.setSoundEnabled(false)
        store.handleAppDidEnterBackground()

        let relaunched = makeStore(persistence: persistence)

        XCTAssertEqual(relaunched.state.players[0].name, "Background Save")
        XCTAssertFalse(relaunched.state.settings.soundEnabled)
    }

    @MainActor
    func testGameStoreLaunchMigratesLegacyUserDefaultsStateAndHistory() throws {
        let context = try makePersistenceContext()
        var state = AppState.fresh { $0.first?.id }
        state.players[0].name = "Legacy Player"
        let history = [
            CompletedGame(
                duration: 90,
                turnCount: 3,
                players: [
                    CompletedPlayer(
                        name: "Legacy Player",
                        finalLife: 25,
                        wasEliminated: false,
                        commanderName: "Krenko",
                        turnsTaken: 3,
                        poisonCounters: 0
                    )
                ],
                winnerName: "Legacy Player"
            )
        ]
        context.userDefaults.set(try JSONEncoder().encode(state), forKey: "SpeedCommander.appState")
        context.userDefaults.set(try JSONEncoder().encode(history), forKey: "SpeedCommander.gameHistory")

        let store = makeStore(persistence: context.persistence)
        let migrated = context.persistence.loadAppData()

        XCTAssertEqual(store.state.players[0].name, "Legacy Player")
        XCTAssertEqual(store.gameHistory.first?.winnerName, "Legacy Player")
        XCTAssertTrue(store.persistenceRecoveryMessages.contains("Migrated saved game state from legacy storage."))
        XCTAssertTrue(store.persistenceRecoveryMessages.contains("Migrated game history from legacy storage."))
        XCTAssertNil(context.userDefaults.data(forKey: "SpeedCommander.appState"))
        XCTAssertNil(context.userDefaults.data(forKey: "SpeedCommander.gameHistory"))
        XCTAssertEqual(migrated.state.players[0].name, "Legacy Player")
        XCTAssertEqual(migrated.history.first?.winnerName, "Legacy Player")
    }

    @MainActor
    func testGameStoreLaunchRecoversFromCorruptedPersistedFiles() throws {
        let persistence = try makePersistence()
        let baseDirectory = try persistence.ensureBaseDirectory()
        try Data("broken state".utf8).write(to: baseDirectory.appendingPathComponent("app-state.json"))
        try Data("broken history".utf8).write(to: baseDirectory.appendingPathComponent("game-history.json"))

        let store = makeStore(persistence: persistence)
        let contents = try FileManager.default.contentsOfDirectory(at: baseDirectory, includingPropertiesForKeys: nil)

        XCTAssertEqual(store.state.players.count, AppState.fresh().players.count)
        XCTAssertTrue(store.gameHistory.isEmpty)
        XCTAssertTrue(store.persistenceRecoveryMessages.contains("Recovered from corrupted saved game state."))
        XCTAssertTrue(store.persistenceRecoveryMessages.contains("Recovered from corrupted game history."))
        XCTAssertTrue(contents.contains { $0.lastPathComponent.contains("app-state.corrupted-") })
        XCTAssertTrue(contents.contains { $0.lastPathComponent.contains("game-history.corrupted-") })
    }

    @MainActor
    func testDiagnosticsRelaunchAfterUncleanExitRecordsCrashBreadcrumb() throws {
        let context = try makeDiagnosticsContext()
        let firstLaunch = DiagnosticsCenter(
            userDefaults: context.userDefaults,
            fileManager: .default,
            baseDirectoryURL: context.directory
        )
        firstLaunch.appDidLaunch()

        let relaunched = DiagnosticsCenter(
            userDefaults: context.userDefaults,
            fileManager: .default,
            baseDirectoryURL: context.directory
        )
        relaunched.appDidLaunch()

        let envelope = try loadDiagnosticsEnvelope(from: context.directory)

        XCTAssertEqual(envelope.events.prefix(3).map(\.name), ["app_launch", "unclean_termination", "app_launch"])
    }

    @MainActor
    func testDiagnosticsEventsUseVersionedEnvelopeStorage() throws {
        let context = try makeDiagnosticsContext()
        let diagnostics = DiagnosticsCenter(
            userDefaults: context.userDefaults,
            fileManager: .default,
            baseDirectoryURL: context.directory
        )

        diagnostics.recordAnalytics("custom_event")

        let url = context.directory.appendingPathComponent("diagnostics-events.json")
        let data = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestDiagnosticsEnvelope.self, from: data)

        XCTAssertEqual(envelope.version, 1)
        XCTAssertEqual(envelope.events.first?.name, "custom_event")
    }

    @MainActor
    func testDiagnosticsUnversionedFileIsMigratedOnLoad() throws {
        let context = try makeDiagnosticsContext()
        let url = context.directory.appendingPathComponent("diagnostics-events.json")
        let legacyEvents = [
            DiagnosticEvent(kind: "analytics", name: "legacy_event")
        ]

        try JSONEncoder().encode(legacyEvents).write(to: url, options: .atomic)
        _ = DiagnosticsCenter(
            userDefaults: context.userDefaults,
            fileManager: .default,
            baseDirectoryURL: context.directory
        )

        let migratedData = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestDiagnosticsEnvelope.self, from: migratedData)

        XCTAssertEqual(envelope.version, 1)
        XCTAssertEqual(envelope.events.map(\.name), ["legacy_event"])
    }

    @MainActor
    func testDiagnosticsCorruptedFileIsQuarantinedAndRecovered() throws {
        let context = try makeDiagnosticsContext()
        let url = context.directory.appendingPathComponent("diagnostics-events.json")

        try Data("broken diagnostics".utf8).write(to: url, options: .atomic)
        let diagnostics = DiagnosticsCenter(
            userDefaults: context.userDefaults,
            fileManager: .default,
            baseDirectoryURL: context.directory
        )
        diagnostics.recordAnalytics("post_recovery_event")

        let contents = try FileManager.default.contentsOfDirectory(
            at: context.directory,
            includingPropertiesForKeys: nil
        )
        let savedData = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestDiagnosticsEnvelope.self, from: savedData)

        XCTAssertTrue(contents.contains { $0.lastPathComponent.contains("diagnostics-events.corrupted-") })
        XCTAssertEqual(envelope.events.first?.name, "post_recovery_event")
    }

    @MainActor
    func testDiagnosticsRetentionKeepsMostRecentEventsOnly() throws {
        let context = try makeDiagnosticsContext()
        let diagnostics = DiagnosticsCenter(
            userDefaults: context.userDefaults,
            fileManager: .default,
            baseDirectoryURL: context.directory,
            maxEventCount: 3
        )

        diagnostics.recordAnalytics("one")
        diagnostics.recordAnalytics("two")
        diagnostics.recordAnalytics("three")
        diagnostics.recordAnalytics("four")

        let url = context.directory.appendingPathComponent("diagnostics-events.json")
        let data = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(TestDiagnosticsEnvelope.self, from: data)

        XCTAssertEqual(envelope.events.map(\.name), ["four", "three", "two"])
    }

    @MainActor
    private func makePersistence() throws -> AppPersistence {
        try makePersistenceContext().persistence
    }

    @MainActor
    private func makeStore(persistence: AppPersistence) -> GameStore {
        GameStore(
            persistence: persistence,
            startTicker: false,
            soundPlayer: PersistenceSilentSoundPlayer(),
            haptics: PersistenceNoopHapticsProvider(),
            dateProvider: PersistenceFixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
            randomizer: PersistenceRandomizer()
        )
    }

    @MainActor
    private func waitForPersistenceDebounce() async {
        try? await Task.sleep(nanoseconds: 500_000_000)
    }

    @MainActor
    private func makeDiagnosticsContext() throws -> (directory: URL, userDefaults: UserDefaults) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpeedCommanderDiagnosticsTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "SpeedCommanderDiagnosticsTests.\(UUID().uuidString)"
        suiteNames.append(suiteName)
        let userDefaults = UserDefaults(suiteName: suiteName) ?? .standard
        userDefaults.removePersistentDomain(forName: suiteName)

        return (directory: directory, userDefaults: userDefaults)
    }

    @MainActor
    private func loadDiagnosticsEnvelope(from directory: URL) throws -> TestDiagnosticsEnvelope {
        let url = directory.appendingPathComponent("diagnostics-events.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(TestDiagnosticsEnvelope.self, from: data)
    }

    @MainActor
    private func makePersistenceContext() throws -> (persistence: AppPersistence, userDefaults: UserDefaults) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpeedCommanderPersistenceTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "SpeedCommanderPersistenceTests.\(UUID().uuidString)"
        suiteNames.append(suiteName)
        let userDefaults = UserDefaults(suiteName: suiteName) ?? .standard
        userDefaults.removePersistentDomain(forName: suiteName)

        return (
            persistence: AppPersistence(
                fileManager: .default,
                baseDirectoryURL: directory,
                userDefaults: userDefaults
            ),
            userDefaults: userDefaults
        )
    }
}
