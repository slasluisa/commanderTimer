import Foundation

struct PersistenceLoadResult {
    var state: AppState
    var history: [CompletedGame]
    var recoveryMessages: [String]
}

enum AppPersistenceError: LocalizedError {
    case directoryUnavailable

    var errorDescription: String? {
        switch self {
        case .directoryUnavailable:
            return "The app's persistence directory is unavailable."
        }
    }
}

@MainActor
final class AppPersistence {
    static let shared: AppPersistence = {
        let environment = ProcessInfo.processInfo.environment
        let overrideDirectory = environment["COMMANDER_TIMER_PERSISTENCE_DIR"].map {
            URL(fileURLWithPath: $0, isDirectory: true)
        }
        let suiteName = environment["COMMANDER_TIMER_USERDEFAULTS_SUITE"]
        let userDefaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        let persistence = AppPersistence(
            fileManager: .default,
            baseDirectoryURL: overrideDirectory,
            userDefaults: userDefaults
        )
        if environment["COMMANDER_TIMER_RESET_STATE"] == "1" {
            persistence.resetAllStoredData()
        }
        return persistence
    }()

    private let fileManager: FileManager
    private let baseDirectoryURL: URL?
    private let userDefaults: UserDefaults
    private let storageKey = "CommanderTimer.appState"
    private let historyKey = "CommanderTimer.gameHistory"
    private let stateFileName = "app-state.json"
    private let historyFileName = "game-history.json"

    init(
        fileManager: FileManager = .default,
        baseDirectoryURL: URL? = nil,
        userDefaults: UserDefaults = .standard
    ) {
        self.fileManager = fileManager
        self.baseDirectoryURL = baseDirectoryURL
        self.userDefaults = userDefaults
    }

    func loadAppData() -> PersistenceLoadResult {
        var recoveryMessages: [String] = []
        var state = AppState.fresh()
        var history: [CompletedGame] = []

        if let loadedState: AppState = loadJSON(
            from: stateFileName,
            legacyKey: storageKey,
            defaultValue: AppState.fresh(),
            label: "saved game state",
            recoveryMessages: &recoveryMessages
        ) {
            state = loadedState
        }

        if let loadedHistory: [CompletedGame] = loadJSON(
            from: historyFileName,
            legacyKey: historyKey,
            defaultValue: [],
            label: "game history",
            recoveryMessages: &recoveryMessages
        ) {
            history = loadedHistory
        }

        return PersistenceLoadResult(state: state, history: history, recoveryMessages: recoveryMessages)
    }

    func saveState(_ state: AppState) {
        saveJSON(state, to: stateFileName)
    }

    func saveHistory(_ history: [CompletedGame]) {
        saveJSON(history, to: historyFileName)
    }

    func ensureBaseDirectory() throws -> URL {
        if let baseDirectoryURL {
            if !fileManager.fileExists(atPath: baseDirectoryURL.path) {
                try fileManager.createDirectory(at: baseDirectoryURL, withIntermediateDirectories: true)
            }
            return baseDirectoryURL
        }

        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw AppPersistenceError.directoryUnavailable
        }

        let directory = appSupport.appendingPathComponent("CommanderTimer", isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }

    private func saveJSON<T: Encodable>(_ value: T, to fileName: String) {
        do {
            let data = try JSONEncoder().encode(value)
            let url = try ensureBaseDirectory().appendingPathComponent(fileName)
            try data.write(to: url, options: .atomic)
        } catch {
            // Keep runtime resilient; callers surface recoveries on next launch.
        }
    }

    func resetAllStoredData() {
        if let stateURL = try? ensureBaseDirectory().appendingPathComponent(stateFileName) {
            try? fileManager.removeItem(at: stateURL)
        }
        if let historyURL = try? ensureBaseDirectory().appendingPathComponent(historyFileName) {
            try? fileManager.removeItem(at: historyURL)
        }
        userDefaults.removeObject(forKey: storageKey)
        userDefaults.removeObject(forKey: historyKey)
    }

    private func loadJSON<T: Codable>(
        from fileName: String,
        legacyKey: String,
        defaultValue: T,
        label: String,
        recoveryMessages: inout [String]
    ) -> T? {
        if let url = try? ensureBaseDirectory().appendingPathComponent(fileName),
           fileManager.fileExists(atPath: url.path) {
            do {
                let data = try Data(contentsOf: url)
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                quarantineCorruptedFile(at: url)
                recoveryMessages.append("Recovered from corrupted \(label).")
                return defaultValue
            }
        }

        if let data = userDefaults.data(forKey: legacyKey) {
            do {
                let decoded = try JSONDecoder().decode(T.self, from: data)
                saveJSON(decoded, to: fileName)
                userDefaults.removeObject(forKey: legacyKey)
                recoveryMessages.append("Migrated \(label) from legacy storage.")
                return decoded
            } catch {
                userDefaults.removeObject(forKey: legacyKey)
                recoveryMessages.append("Discarded unreadable legacy \(label).")
                return defaultValue
            }
        }

        return defaultValue
    }

    private func quarantineCorruptedFile(at url: URL) {
        let quarantineURL = url.deletingPathExtension()
            .appendingPathExtension("corrupted-\(Int(Date().timeIntervalSince1970))")
            .appendingPathExtension(url.pathExtension)
        try? fileManager.moveItem(at: url, to: quarantineURL)
    }
}
