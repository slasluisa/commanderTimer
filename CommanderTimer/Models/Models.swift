import Foundation

// MARK: - Typed IDs

struct PlayerID: Hashable, Codable, CustomStringConvertible {
    let rawValue: UUID

    init() { self.rawValue = UUID() }
    init(_ rawValue: UUID) { self.rawValue = rawValue }

    init(from decoder: Decoder) throws {
        rawValue = try UUID(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try rawValue.encode(to: encoder)
    }

    var description: String { rawValue.uuidString }
}

struct GameID: Hashable, Codable, CustomStringConvertible {
    let rawValue: UUID

    init() { self.rawValue = UUID() }
    init(_ rawValue: UUID) { self.rawValue = rawValue }

    init(from decoder: Decoder) throws {
        rawValue = try UUID(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try rawValue.encode(to: encoder)
    }

    var description: String { rawValue.uuidString }
}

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
        players: [PlayerState], activePlayerID: PlayerID?, isGameStarted: Bool, turnNumber: Int, turnStartedAt: Date,
        gameClock: StopwatchState, chessClock: ChessClockState, turnMetrics: [PlayerTurnMetric],
        toolHistory: [ToolHistoryEntry], gameLog: [GameLogEntry], modes: ModeDeckState, tokens: GameTokens,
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
                players: players, minutesPerPlayer: settings.defaultChessMinutes, running: false),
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
        case .off: return "Off"
        case .portrait: return "Portrait"
        case .landscape: return "Landscape"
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
        startingLife: 40, defaultPlayerCount: 4, defaultChessMinutes: 20, prefersReducedAnimations: false,
        soundEnabled: true, orientationLock: .off, poisonThreshold: 10, commanderDamageThreshold: 21,
        autoEliminateOnZeroLife: true)

    init(
        startingLife: Int, defaultPlayerCount: Int, defaultChessMinutes: Double, prefersReducedAnimations: Bool,
        soundEnabled: Bool, orientationLock: OrientationLock, poisonThreshold: Int = 10,
        commanderDamageThreshold: Int = 21, autoEliminateOnZeroLife: Bool = true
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

struct PlayerState: Codable, Identifiable, Hashable {
    let id: PlayerID
    var seat: Int
    var name: String
    var life: Int
    var isEliminated: Bool
    var primaryCommanderName: String
    var partnerCommanderName: String
    var counters: [CounterValue]
    var incomingCommanderDamage: [CommanderDamageEntry]
    var theme: PlayerTheme
    var victoryMessage: String
    var defeatMessage: String

    static func fresh(index: Int, startingLife: Int) -> PlayerState {
        PlayerState(
            id: PlayerID(),
            seat: index + 1,
            name: "Player \(index + 1)",
            life: startingLife,
            isEliminated: false,
            primaryCommanderName: "",
            partnerCommanderName: "",
            counters: CounterValue.defaultCounters,
            incomingCommanderDamage: [],
            theme: PlayerTheme.presets[index % PlayerTheme.presets.count],
            victoryMessage: "Victory is mine.",
            defeatMessage: "I’ll get you next game."
        )
    }
}

struct PlayerTheme: Codable, Hashable {
    var primaryHex: String
    var secondaryHex: String
    var imageAssetID: String?

    private var legacyImageData: Data?

    enum CodingKeys: String, CodingKey {
        case primaryHex
        case secondaryHex
        case imageAssetID
        case legacyImageData = "imageData"
    }

    init(primaryHex: String, secondaryHex: String, imageAssetID: String? = nil, legacyImageData: Data? = nil) {
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.imageAssetID = imageAssetID
        self.legacyImageData = legacyImageData
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        primaryHex = try container.decode(String.self, forKey: .primaryHex)
        secondaryHex = try container.decode(String.self, forKey: .secondaryHex)
        imageAssetID = try container.decodeIfPresent(String.self, forKey: .imageAssetID)
        legacyImageData = try container.decodeIfPresent(Data.self, forKey: .legacyImageData)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(primaryHex, forKey: .primaryHex)
        try container.encode(secondaryHex, forKey: .secondaryHex)
        try container.encodeIfPresent(imageAssetID, forKey: .imageAssetID)
    }

    var hasLegacyImageData: Bool {
        legacyImageData != nil
    }

    func migratedTheme(using assetID: String?) -> PlayerTheme {
        PlayerTheme(primaryHex: primaryHex, secondaryHex: secondaryHex, imageAssetID: assetID)
    }

    func legacyImageBytes() -> Data? {
        legacyImageData
    }

    static let presets: [PlayerTheme] = [
        PlayerTheme(primaryHex: "#8B3A1A", secondaryHex: "#D4713A"),
        PlayerTheme(primaryHex: "#1A3A5C", secondaryHex: "#3A7ABD"),
        PlayerTheme(primaryHex: "#1A4A2A", secondaryHex: "#3A8A4A"),
        PlayerTheme(primaryHex: "#6B1A3A", secondaryHex: "#C04060"),
        PlayerTheme(primaryHex: "#2D1B5E", secondaryHex: "#6B3FD0"),
        PlayerTheme(primaryHex: "#1A2A5C", secondaryHex: "#3060C0"),
        PlayerTheme(primaryHex: "#5C4A0A", secondaryHex: "#B89A20"),
        PlayerTheme(primaryHex: "#1A1A2E", secondaryHex: "#3A3A5E"),
    ]
}

struct CounterValue: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var value: Int
    var isBuiltIn: Bool

    init(name: String, value: Int = 0, isBuiltIn: Bool = false) {
        self.id = UUID()
        self.name = name
        self.value = value
        self.isBuiltIn = isBuiltIn
    }

    static let defaultCounters: [CounterValue] = [
        CounterValue(name: "Poison", isBuiltIn: true),
        CounterValue(name: "Energy", isBuiltIn: true),
        CounterValue(name: "Experience", isBuiltIn: true),
        CounterValue(name: "Storm", isBuiltIn: true),
        CounterValue(name: "Charge", isBuiltIn: true),
        CounterValue(name: "Commander Tax", isBuiltIn: true),
        CounterValue(name: "Mana", isBuiltIn: true),
    ]
}

struct CommanderDamageEntry: Codable, Identifiable, Hashable {
    let id: UUID
    let sourcePlayerID: PlayerID
    var sourcePlayerName: String
    var slot: CommanderSlot
    var amount: Int

    init(sourcePlayerID: PlayerID, sourcePlayerName: String, slot: CommanderSlot, amount: Int = 0) {
        self.id = UUID()
        self.sourcePlayerID = sourcePlayerID
        self.sourcePlayerName = sourcePlayerName
        self.slot = slot
        self.amount = amount
    }
}

enum CommanderSlot: String, Codable, CaseIterable, Identifiable {
    case primary
    case partner

    var id: String { rawValue }
    var title: String { self == .primary ? "Primary" : "Partner" }
}

struct ModeDeckState: Codable {
    var planechase: ModeDeck
    var archenemy: ModeDeck
    var bounty: ModeDeck

    static let empty = ModeDeckState(
        planechase: ModeDeck(kind: .planechase),
        archenemy: ModeDeck(kind: .archenemy),
        bounty: ModeDeck(kind: .bounty)
    )
}

struct ModeDeck: Codable {
    var kind: ModeKind
    var isEnabled: Bool
    var cards: [ModeCard]
    var discard: [ModeCard]
    var currentCard: ModeCard?

    init(
        kind: ModeKind, isEnabled: Bool = false, cards: [ModeCard] = [], discard: [ModeCard] = [],
        currentCard: ModeCard? = nil
    ) {
        self.kind = kind
        self.isEnabled = isEnabled
        self.cards = cards
        self.discard = discard
        self.currentCard = currentCard
    }
}

enum ModeKind: String, Codable, CaseIterable, Identifiable {
    case planechase
    case archenemy
    case bounty

    var id: String { rawValue }

    var title: String {
        switch self {
        case .planechase:
            return "Planechase"
        case .archenemy:
            return "Archenemy"
        case .bounty:
            return "Bounty"
        }
    }

    var subtitle: String {
        switch self {
        case .planechase:
            return "Planes and phenomena deck"
        case .archenemy:
            return "Scheme deck with reshuffle support"
        case .bounty:
            return "Outlaws of Thunder Junction bounty deck"
        }
    }
}

struct ModeCard: Codable, Identifiable, Hashable {
    let id: UUID
    var title: String
    var subtitle: String
    var detail: String
    var imageURL: URL?

    init(title: String, subtitle: String = "", detail: String = "", imageURL: URL? = nil) {
        self.id = UUID()
        self.title = title
        self.subtitle = subtitle
        self.detail = detail
        self.imageURL = imageURL
    }

    static let bountyNames = [
        "Bounty: Eriana, Wrecking Ball",
        "Bounty: Frankie the Fang",
        "Bounty: Gorra Tash and Silas",
        "Bounty: Lord Fajjal",
        "Bounty: Lyssa, Sterling Collector",
        "Bounty: Miron Tillas Jr.",
        "Bounty: The Outsider",
        "Bounty: Paq, Fleeting Filcher",
        "Bounty: Rissa \"Blades\" Lee",
        "Bounty: Sleepy Sovka",
        "Bounty: Squeakers of the Sly",
        "Bounty: Vara Beth Hannifer",
    ]
}

enum EliminationRules {
    static func eliminationReason(for player: PlayerState, settings: AppSettings) -> String? {
        if settings.autoEliminateOnZeroLife && player.life <= 0 {
            return "\(player.name) eliminated (life <= 0)"
        }

        let poison = player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
        if poison >= settings.poisonThreshold {
            return "\(player.name) eliminated (\(poison) poison)"
        }

        if let entry = player.incomingCommanderDamage.first(where: { $0.amount >= settings.commanderDamageThreshold }) {
            return "\(player.name) eliminated (\(entry.amount) commander damage from \(entry.sourcePlayerName))"
        }

        return nil
    }
}

enum TurnRules {
    static func nextAlivePlayerID(players: [PlayerState], after currentID: PlayerID) -> PlayerID? {
        guard let currentIndex = players.firstIndex(where: { $0.id == currentID }) else {
            return players.first(where: { !$0.isEliminated })?.id
        }

        for offset in 1...players.count {
            let index = (currentIndex + offset) % players.count
            if !players[index].isEliminated {
                return players[index].id
            }
        }

        return nil
    }
}

enum GameOutcomeRules {
    static func winnerName(players: [PlayerState]) -> String? {
        let alivePlayers = players.filter { !$0.isEliminated }
        return alivePlayers.count == 1 ? alivePlayers.first?.name : nil
    }
}
