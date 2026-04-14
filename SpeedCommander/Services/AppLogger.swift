import OSLog

// MARK: - AppLogger

enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "SpeedCommander"

    static let persistence = Logger(subsystem: subsystem, category: "Persistence")
    static let networking = Logger(subsystem: subsystem, category: "Networking")
    static let media = Logger(subsystem: subsystem, category: "Media")
    static let state = Logger(subsystem: subsystem, category: "State")
}
