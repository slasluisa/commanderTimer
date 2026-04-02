import Foundation

struct AppState: Codable {
    var players: [PlayerState]
    var activePlayerID: PlayerID?
    var priorityPlayerID: PlayerID?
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
    var ghostSeatIndex: Int?

    init(
        players: [PlayerState],
        activePlayerID: PlayerID?,
        priorityPlayerID: PlayerID? = nil,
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
        settings: AppSettings,
        ghostSeatIndex: Int? = nil
    ) {
        self.players = players
        self.activePlayerID = activePlayerID
        self.priorityPlayerID = priorityPlayerID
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
        self.ghostSeatIndex = ghostSeatIndex
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        players = try container.decode([PlayerState].self, forKey: .players)
        activePlayerID = try container.decodeIfPresent(PlayerID.self, forKey: .activePlayerID)
        priorityPlayerID = try container.decodeIfPresent(PlayerID.self, forKey: .priorityPlayerID)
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
        ghostSeatIndex = try container.decodeIfPresent(Int.self, forKey: .ghostSeatIndex)
    }

    static func fresh(
        settings: AppSettings = .defaultSettings,
        ghostSeatIndex: Int? = nil,
        chooseFirstPlayer: ([PlayerState]) -> PlayerID? = { $0.randomElement()?.id }
    ) -> AppState {
        var normalizedSettings = settings
        normalizedSettings.defaultPlayerCount = AppSettings.clampedPlayerCount(settings.defaultPlayerCount)
        let normalizedGhostSeatIndex =
            normalizedSettings.defaultPlayerCount == 3
            ? min(3, max(0, ghostSeatIndex ?? 0))
            : nil
        let players = (0..<normalizedSettings.defaultPlayerCount).map {
            PlayerState.fresh(index: $0, startingLife: normalizedSettings.startingLife)
        }

        return AppState(
            players: players,
            activePlayerID: chooseFirstPlayer(players),
            isGameStarted: false,
            turnNumber: 1,
            turnStartedAt: .now,
            gameClock: StopwatchState(accumulated: 0, runningSince: nil),
            chessClock: ChessClockState.makeFresh(
                players: players,
                minutesPerPlayer: normalizedSettings.defaultChessMinutes,
                running: false
            ),
            turnMetrics: players.map { PlayerTurnMetric(playerID: $0.id) },
            toolHistory: [],
            gameLog: [],
            modes: .empty,
            tokens: .empty,
            settings: normalizedSettings,
            ghostSeatIndex: normalizedGhostSeatIndex
        )
    }
}
