import Foundation

// MARK: - Game History

struct CompletedGame: Codable, Identifiable {
    let id: GameID
    let date: Date
    let duration: TimeInterval
    let turnCount: Int
    let players: [CompletedPlayer]
    let winnerName: String?

    init(date: Date = .now, duration: TimeInterval, turnCount: Int, players: [CompletedPlayer], winnerName: String?) {
        self.id = GameID()
        self.date = date
        self.duration = duration
        self.turnCount = turnCount
        self.players = players
        self.winnerName = winnerName
    }
}

struct CompletedPlayer: Codable {
    let name: String
    let finalLife: Int
    let wasEliminated: Bool
    let commanderName: String
    let turnsTaken: Int
    let poisonCounters: Int
}

enum DayNightState: String, Codable {
    case none
    case day
    case night
}

struct GameTokens: Codable {
    var monarchID: PlayerID?
    var initiativeID: PlayerID?
    var dayNight: DayNightState

    static let empty = GameTokens(monarchID: nil, initiativeID: nil, dayNight: .none)
}

struct GameLogEntry: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let turnNumber: Int
    var message: String

    init(message: String, turnNumber: Int, timestamp: Date = .now) {
        self.id = UUID()
        self.timestamp = timestamp
        self.turnNumber = turnNumber
        self.message = message
    }
}

struct ToolHistoryEntry: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    var message: String

    init(message: String, timestamp: Date = .now) {
        self.id = UUID()
        self.timestamp = timestamp
        self.message = message
    }
}
