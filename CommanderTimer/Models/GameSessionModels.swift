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

struct AppState: Codable {
    var players: [PlayerState]
    var activePlayerID: PlayerID?
    var isGameStarted: Bool
    var turnNumber: Int
    var turnStartedAt: Date
    var gameClock: StopwatchState
    var chessClock: ChessClockState
    var turnMetrics: [PlayerTurnMetric]
    var toolHistory: [ToolHistoryEntry]
    var gameLog: [GameLogEntry]
    var modes: ModeDeckState
    var tokens: GameTokens
    var settings: AppSettings

    init(
        players: [PlayerState],
        activePlayerID: PlayerID?,
        isGameStarted: Bool,
        turnNumber: Int,
        turnStartedAt: Date,
        gameClock: StopwatchState,
        chessClock: ChessClockState,
        turnMetrics: [PlayerTurnMetric],
        toolHistory: [ToolHistoryEntry],
        gameLog: [GameLogEntry],
        modes: ModeDeckState,
        tokens: GameTokens,
        settings: AppSettings
    ) {
        self.players = players
        self.activePlayerID = activePlayerID
        self.isGameStarted = isGameStarted
        self.turnNumber = turnNumber
        self.turnStartedAt = turnStartedAt
        self.gameClock = gameClock
        self.chessClock = chessClock
        self.turnMetrics = turnMetrics
        self.toolHistory = toolHistory
        self.gameLog = gameLog
        self.modes = modes
        self.tokens = tokens
        self.settings = settings
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        players = try container.decode([PlayerState].self, forKey: .players)
        activePlayerID = try container.decodeIfPresent(PlayerID.self, forKey: .activePlayerID)
        isGameStarted = try container.decode(Bool.self, forKey: .isGameStarted)
        turnNumber = try container.decode(Int.self, forKey: .turnNumber)
        turnStartedAt = try container.decode(Date.self, forKey: .turnStartedAt)
        gameClock = try container.decode(StopwatchState.self, forKey: .gameClock)
        chessClock = try container.decode(ChessClockState.self, forKey: .chessClock)
        turnMetrics = try container.decode([PlayerTurnMetric].self, forKey: .turnMetrics)
        toolHistory = try container.decode([ToolHistoryEntry].self, forKey: .toolHistory)
        gameLog = try container.decodeIfPresent([GameLogEntry].self, forKey: .gameLog) ?? []
        modes = try container.decode(ModeDeckState.self, forKey: .modes)
        tokens = try container.decodeIfPresent(GameTokens.self, forKey: .tokens) ?? .empty
        settings = try container.decodeIfPresent(AppSettings.self, forKey: .settings) ?? .defaultSettings
    }

    static func fresh(
        settings: AppSettings = .defaultSettings,
        chooseFirstPlayer: ([PlayerState]) -> PlayerID? = { $0.randomElement()?.id }
    ) -> AppState {
        let players = (0..<settings.defaultPlayerCount).map {
            PlayerState.fresh(index: $0, startingLife: settings.startingLife)
        }
        let randomFirstPlayer = chooseFirstPlayer(players)

        return AppState(
            players: players,
            activePlayerID: randomFirstPlayer,
            isGameStarted: false,
            turnNumber: 1,
            turnStartedAt: .now,
            gameClock: StopwatchState(accumulated: 0, runningSince: nil),
            chessClock: ChessClockState.makeFresh(
                players: players,
                minutesPerPlayer: settings.defaultChessMinutes,
                running: false
            ),
            turnMetrics: players.map { PlayerTurnMetric(playerID: $0.id) },
            toolHistory: [],
            gameLog: [],
            modes: .empty,
            tokens: .empty,
            settings: settings
        )
    }
}

enum OrientationLock: String, Codable, CaseIterable {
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

struct AppSettings: Codable {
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
        self.defaultPlayerCount = defaultPlayerCount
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
        defaultPlayerCount = try container.decode(Int.self, forKey: .defaultPlayerCount)
        defaultChessMinutes = try container.decode(Double.self, forKey: .defaultChessMinutes)
        prefersReducedAnimations = try container.decodeIfPresent(Bool.self, forKey: .prefersReducedAnimations) ?? false
        soundEnabled = try container.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? true
        orientationLock = try container.decodeIfPresent(OrientationLock.self, forKey: .orientationLock) ?? .off
        poisonThreshold = try container.decodeIfPresent(Int.self, forKey: .poisonThreshold) ?? 10
        commanderDamageThreshold = try container.decodeIfPresent(Int.self, forKey: .commanderDamageThreshold) ?? 21
        autoEliminateOnZeroLife = try container.decodeIfPresent(Bool.self, forKey: .autoEliminateOnZeroLife) ?? true
    }
}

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
