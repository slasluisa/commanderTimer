import Foundation

// MARK: - Persistence Models

struct PersistenceLoadResult {
    var state: AppState
    var history: [CompletedGame]
    var recoveryMessages: [String]
}

private struct PersistedEnvelope<T: Codable>: Codable {
    let version: Int
    let payload: T
}

// MARK: - Persistence Errors

enum AppPersistenceError: LocalizedError {
    case directoryUnavailable

    var errorDescription: String? {
        switch self {
        case .directoryUnavailable:
            return "The app's persistence directory is unavailable."
        }
    }
}

// MARK: - AppPersistence

@MainActor
final class AppPersistence {
    static let shared: AppPersistence = {
        let environment = ProcessInfo.processInfo.environment
        let overrideDirectory = environment["SPEED_COMMANDER_PERSISTENCE_DIR"].map {
            URL(fileURLWithPath: $0, isDirectory: true)
        }
        let suiteName = environment["SPEED_COMMANDER_USERDEFAULTS_SUITE"]
        let userDefaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        let persistence = AppPersistence(
            fileManager: .default,
            baseDirectoryURL: overrideDirectory,
            userDefaults: userDefaults
        )
        if environment["SPEED_COMMANDER_RESET_STATE"] == "1" {
            persistence.resetAllStoredData()
        }
        return persistence
    }()

    private let fileManager: FileManager
    private let baseDirectoryURL: URL?
    private let userDefaults: UserDefaults
    private let storageKey = "SpeedCommander.appState"
    private let historyKey = "SpeedCommander.gameHistory"
    private let stateFileName = "app-state.json"
    private let historyFileName = "game-history.json"
    private let currentFileSchemaVersion = 1
    private(set) var lastSaveErrorMessage: String?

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

        let directory = appSupport.appendingPathComponent("SpeedCommander", isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }

    private func saveJSON<T: Codable>(_ value: T, to fileName: String) {
        do {
            let data = try JSONEncoder().encode(PersistedEnvelope(version: currentFileSchemaVersion, payload: value))
            let url = try ensureBaseDirectory().appendingPathComponent(fileName)
            do {
                try data.write(to: url, options: .atomic)
            } catch {
                DiagnosticsCenter.shared.recordFailure(
                    category: "persistence_save_retry",
                    message: String(describing: error),
                    metadata: ["file": fileName, "attempt": "1"]
                )
                try data.write(to: url, options: .atomic)
            }
            lastSaveErrorMessage = nil
        } catch {
            lastSaveErrorMessage = "Failed to save \(fileName): \(error.localizedDescription)"
            AppLogger.persistence.error(
                "Failed to save \(fileName, privacy: .public): \(String(describing: error), privacy: .public)")
            DiagnosticsCenter.shared.recordFailure(
                category: "persistence_save", message: String(describing: error), metadata: ["file": fileName])
        }
    }

    func resetAllStoredData() {
        removeStoredFile(named: stateFileName)
        removeStoredFile(named: historyFileName)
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
        let fileURL: URL?
        do {
            fileURL = try ensureBaseDirectory().appendingPathComponent(fileName)
        } catch {
            AppLogger.persistence.error(
                "Failed to resolve persistence directory for \(label, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            fileURL = nil
        }

        if let url = fileURL, fileManager.fileExists(atPath: url.path) {
            do {
                let data = try Data(contentsOf: url)
                return try decodeStoredValue(data, from: fileName, label: label, recoveryMessages: &recoveryMessages)
            } catch {
                AppLogger.persistence.error(
                    "Failed to decode \(label, privacy: .public) at \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)"
                )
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
                AppLogger.persistence.error(
                    "Failed to decode legacy \(label, privacy: .public) from \(legacyKey, privacy: .public): \(String(describing: error), privacy: .public)"
                )
                userDefaults.removeObject(forKey: legacyKey)
                recoveryMessages.append("Discarded unreadable legacy \(label).")
                return defaultValue
            }
        }

        return defaultValue
    }

    private func decodeStoredValue<T: Codable>(
        _ data: Data,
        from fileName: String,
        label: String,
        recoveryMessages: inout [String]
    ) throws -> T {
        let decoder = JSONDecoder()

        if let envelope = try? decoder.decode(PersistedEnvelope<T>.self, from: data) {
            if envelope.version < currentFileSchemaVersion {
                recoveryMessages.append("Migrated \(label) from file schema v\(envelope.version).")
                saveJSON(envelope.payload, to: fileName)
            }
            return envelope.payload
        }

        let rawValue = try decoder.decode(T.self, from: data)
        recoveryMessages.append("Migrated \(label) from unversioned file storage.")
        saveJSON(rawValue, to: fileName)
        return rawValue
    }

    private func quarantineCorruptedFile(at url: URL) {
        let quarantineURL = url.deletingPathExtension()
            .appendingPathExtension("corrupted-\(Int(Date().timeIntervalSince1970))")
            .appendingPathExtension(url.pathExtension)
        do {
            try fileManager.moveItem(at: url, to: quarantineURL)
        } catch {
            AppLogger.persistence.error(
                "Failed to quarantine corrupted file \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)"
            )
        }
    }

    private func removeStoredFile(named fileName: String) {
        do {
            let url = try ensureBaseDirectory().appendingPathComponent(fileName)
            guard fileManager.fileExists(atPath: url.path) else { return }
            try fileManager.removeItem(at: url)
        } catch {
            AppLogger.persistence.error(
                "Failed to remove stored file \(fileName, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            DiagnosticsCenter.shared.recordFailure(
                category: "persistence_remove", message: String(describing: error), metadata: ["file": fileName])
        }
    }
}
