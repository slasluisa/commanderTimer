import Foundation

// MARK: - Diagnostics Models

private struct DiagnosticsEnvelope: Codable {
    let version: Int
    let events: [DiagnosticEvent]
}

struct DiagnosticEvent: Codable, Identifiable {
    let id: UUID
    let date: Date
    let kind: String
    let name: String
    let metadata: [String: String]

    init(kind: String, name: String, metadata: [String: String] = [:], date: Date = .now) {
        self.id = UUID()
        self.date = date
        self.kind = kind
        self.name = name
        self.metadata = metadata
    }
}

// MARK: - DiagnosticsCenter

@MainActor
final class DiagnosticsCenter {
    static let shared = DiagnosticsCenter()

    private let userDefaults: UserDefaults
    private let fileManager: FileManager
    private let baseDirectoryURL: URL?
    private let eventsFileName: String
    private let cleanExitKey: String
    private let maxEventCount: Int
    private let currentFileSchemaVersion = 1

    private var activeFlows = Set<String>()
    private var events: [DiagnosticEvent] = []

    init(
        userDefaults: UserDefaults = .standard,
        fileManager: FileManager = .default,
        baseDirectoryURL: URL? = nil,
        eventsFileName: String = "diagnostics-events.json",
        cleanExitKey: String = "CommanderTimer.lastSessionCleanExit",
        maxEventCount: Int = 200
    ) {
        self.userDefaults = userDefaults
        self.fileManager = fileManager
        self.baseDirectoryURL = baseDirectoryURL
        self.eventsFileName = eventsFileName
        self.cleanExitKey = cleanExitKey
        self.maxEventCount = maxEventCount
        loadEvents()
    }

    func appDidLaunch() {
        if userDefaults.object(forKey: cleanExitKey) as? Bool == false {
            record(kind: "crash", name: "unclean_termination")
        }
        userDefaults.set(false, forKey: cleanExitKey)
        record(kind: "analytics", name: "app_launch")
    }

    func appDidBecomeActive() {
        record(kind: "analytics", name: "scene_active")
    }

    func appDidEnterBackground() {
        userDefaults.set(true, forKey: cleanExitKey)
        record(kind: "analytics", name: "scene_background")
    }

    func recordFailure(category: String, message: String, metadata: [String: String] = [:]) {
        var payload = metadata
        payload["message"] = message
        record(kind: "failure", name: category, metadata: payload)
    }

    func recordAnalytics(_ name: String, metadata: [String: String] = [:]) {
        record(kind: "analytics", name: name, metadata: metadata)
    }

    func beginFlow(_ name: String, metadata: [String: String] = [:]) {
        guard activeFlows.insert(name).inserted else { return }
        record(kind: "flow_started", name: name, metadata: metadata)
    }

    func completeFlow(_ name: String, metadata: [String: String] = [:]) {
        guard activeFlows.remove(name) != nil else { return }
        record(kind: "flow_completed", name: name, metadata: metadata)
    }

    func abandonFlow(_ name: String, metadata: [String: String] = [:]) {
        guard activeFlows.remove(name) != nil else { return }
        record(kind: "flow_abandoned", name: name, metadata: metadata)
    }

    private func record(kind: String, name: String, metadata: [String: String] = [:]) {
        events.insert(DiagnosticEvent(kind: kind, name: name, metadata: metadata), at: 0)
        events = Array(events.prefix(maxEventCount))
        saveEvents()
    }

    private func loadEvents() {
        do {
            let url = try eventsURL()
            guard fileManager.fileExists(atPath: url.path) else { return }
            let data = try Data(contentsOf: url)
            events = try decodeStoredEvents(data, fileURL: url)
        } catch {
            AppLogger.persistence.error(
                "Failed to load diagnostics events: \(String(describing: error), privacy: .public)")
        }
    }

    private func saveEvents() {
        do {
            let data = try JSONEncoder().encode(
                DiagnosticsEnvelope(version: currentFileSchemaVersion, events: Array(events.prefix(maxEventCount))))
            let url = try eventsURL()
            try data.write(to: url, options: .atomic)
        } catch {
            AppLogger.persistence.error(
                "Failed to save diagnostics events: \(String(describing: error), privacy: .public)")
        }
    }

    private func eventsURL() throws -> URL {
        let baseDirectory: URL
        if let baseDirectoryURL {
            if !fileManager.fileExists(atPath: baseDirectoryURL.path) {
                try fileManager.createDirectory(at: baseDirectoryURL, withIntermediateDirectories: true)
            }
            baseDirectory = baseDirectoryURL
        } else {
            baseDirectory = try AppPersistence.shared.ensureBaseDirectory()
        }
        return baseDirectory.appendingPathComponent(eventsFileName)
    }

    private func decodeStoredEvents(_ data: Data, fileURL: URL) throws -> [DiagnosticEvent] {
        let decoder = JSONDecoder()

        if let envelope = try? decoder.decode(DiagnosticsEnvelope.self, from: data) {
            let loadedEvents = Array(envelope.events.prefix(maxEventCount))
            if envelope.version < currentFileSchemaVersion {
                events = loadedEvents
                saveEvents()
            }
            return loadedEvents
        }

        do {
            let unversionedEvents = try decoder.decode([DiagnosticEvent].self, from: data)
            events = Array(unversionedEvents.prefix(maxEventCount))
            saveEvents()
            return events
        } catch {
            quarantineCorruptedDiagnosticsFile(at: fileURL)
            throw error
        }
    }

    private func quarantineCorruptedDiagnosticsFile(at url: URL) {
        let quarantineURL = url.deletingPathExtension()
            .appendingPathExtension("corrupted-\(Int(Date().timeIntervalSince1970))")
            .appendingPathExtension(url.pathExtension)
        do {
            guard fileManager.fileExists(atPath: url.path) else { return }
            try fileManager.moveItem(at: url, to: quarantineURL)
        } catch {
            AppLogger.persistence.error(
                "Failed to quarantine diagnostics file \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)"
            )
        }
    }
}
