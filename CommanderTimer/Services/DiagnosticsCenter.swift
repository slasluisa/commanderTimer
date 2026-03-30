import Foundation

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

@MainActor
final class DiagnosticsCenter {
    static let shared = DiagnosticsCenter()

    private let userDefaults = UserDefaults.standard
    private let fileManager = FileManager.default
    private let eventsFileName = "diagnostics-events.json"
    private let cleanExitKey = "CommanderTimer.lastSessionCleanExit"
    private let maxEventCount = 200

    private var activeFlows = Set<String>()
    private var events: [DiagnosticEvent] = []

    private init() {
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
            events = try JSONDecoder().decode([DiagnosticEvent].self, from: data)
        } catch {
            AppLogger.persistence.error("Failed to load diagnostics events: \(String(describing: error), privacy: .public)")
        }
    }

    private func saveEvents() {
        do {
            let data = try JSONEncoder().encode(events)
            let url = try eventsURL()
            try data.write(to: url, options: .atomic)
        } catch {
            AppLogger.persistence.error("Failed to save diagnostics events: \(String(describing: error), privacy: .public)")
        }
    }

    private func eventsURL() throws -> URL {
        try AppPersistence.shared.ensureBaseDirectory().appendingPathComponent(eventsFileName)
    }
}
