import Foundation

enum OrientationLock: String, Codable, CaseIterable, Equatable {
    case off
    case portrait
    case landscape

    var label: String {
        switch self {
        case .off:
            return "Off"
        case .portrait:
            return "Portrait"
        case .landscape:
            return "Landscape"
        }
    }
}

struct AppSettings: Codable, Equatable {
    static let supportedPlayerCounts = 3...4

    var startingLife: Int
    var defaultPlayerCount: Int
    var defaultChessMinutes: Double
    var prefersReducedAnimations: Bool
    var soundEnabled: Bool
    var orientationLock: OrientationLock
    var poisonThreshold: Int
    var commanderDamageThreshold: Int
    var autoEliminateOnZeroLife: Bool

    static let defaultSettings = AppSettings(
        startingLife: 40,
        defaultPlayerCount: 4,
        defaultChessMinutes: 20,
        prefersReducedAnimations: false,
        soundEnabled: true,
        orientationLock: .off,
        poisonThreshold: 10,
        commanderDamageThreshold: 21,
        autoEliminateOnZeroLife: true
    )

    init(
        startingLife: Int,
        defaultPlayerCount: Int,
        defaultChessMinutes: Double,
        prefersReducedAnimations: Bool,
        soundEnabled: Bool,
        orientationLock: OrientationLock,
        poisonThreshold: Int = 10,
        commanderDamageThreshold: Int = 21,
        autoEliminateOnZeroLife: Bool = true
    ) {
        self.startingLife = startingLife
        self.defaultPlayerCount = Self.clampedPlayerCount(defaultPlayerCount)
        self.defaultChessMinutes = defaultChessMinutes
        self.prefersReducedAnimations = prefersReducedAnimations
        self.soundEnabled = soundEnabled
        self.orientationLock = orientationLock
        self.poisonThreshold = poisonThreshold
        self.commanderDamageThreshold = commanderDamageThreshold
        self.autoEliminateOnZeroLife = autoEliminateOnZeroLife
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        startingLife = try container.decode(Int.self, forKey: .startingLife)
        defaultPlayerCount = Self.clampedPlayerCount(try container.decode(Int.self, forKey: .defaultPlayerCount))
        defaultChessMinutes = try container.decode(Double.self, forKey: .defaultChessMinutes)
        prefersReducedAnimations = try container.decodeIfPresent(Bool.self, forKey: .prefersReducedAnimations) ?? false
        soundEnabled = try container.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? true
        orientationLock = try container.decodeIfPresent(OrientationLock.self, forKey: .orientationLock) ?? .off
        poisonThreshold = try container.decodeIfPresent(Int.self, forKey: .poisonThreshold) ?? 10
        commanderDamageThreshold = try container.decodeIfPresent(Int.self, forKey: .commanderDamageThreshold) ?? 21
        autoEliminateOnZeroLife = try container.decodeIfPresent(Bool.self, forKey: .autoEliminateOnZeroLife) ?? true
    }

    static func clampedPlayerCount(_ count: Int) -> Int {
        min(supportedPlayerCounts.upperBound, max(supportedPlayerCounts.lowerBound, count))
    }
}
