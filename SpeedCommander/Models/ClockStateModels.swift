import Foundation

struct StopwatchState: Codable {
    var accumulated: TimeInterval
    var runningSince: Date?
}

struct ChessClockState: Codable {
    var isEnabled: Bool
    var isRunning: Bool
    var minutesPerPlayer: Double
    var activePlayerID: PlayerID?
    var runningSince: Date?
    var banks: [PlayerBank]

    static func makeFresh(players: [PlayerState], minutesPerPlayer: Double, running: Bool = true) -> ChessClockState {
        ChessClockState(
            isEnabled: true,
            isRunning: running,
            minutesPerPlayer: minutesPerPlayer,
            activePlayerID: players.first?.id,
            runningSince: running ? .now : nil,
            banks: players.map { PlayerBank(playerID: $0.id, secondsRemaining: minutesPerPlayer * 60) }
        )
    }
}

struct PlayerBank: Codable, Identifiable {
    var id: PlayerID { playerID }
    let playerID: PlayerID
    var secondsRemaining: TimeInterval
}

struct PlayerTurnMetric: Codable, Identifiable {
    var id: PlayerID { playerID }
    let playerID: PlayerID
    var turnsTaken: Int
    var totalActiveSeconds: TimeInterval

    init(playerID: PlayerID, turnsTaken: Int = 0, totalActiveSeconds: TimeInterval = 0) {
        self.playerID = playerID
        self.turnsTaken = turnsTaken
        self.totalActiveSeconds = totalActiveSeconds
    }
}
