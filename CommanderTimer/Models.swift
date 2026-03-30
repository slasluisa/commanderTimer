import Foundation

struct AppState: Codable {
    var players: [PlayerState]
    var activePlayerID: UUID?
    var isGameStarted: Bool
    var turnNumber: Int
    var turnStartedAt: Date
    var gameClock: StopwatchState
    var chessClock: ChessClockState
    var turnMetrics: [PlayerTurnMetric]
    var toolHistory: [ToolHistoryEntry]
    var modes: ModeDeckState
    var settings: AppSettings

    static func fresh(settings: AppSettings = .defaultSettings) -> AppState {
        let players = (0..<settings.defaultPlayerCount).map { PlayerState.fresh(index: $0, startingLife: settings.startingLife) }
        let randomFirstPlayer = players.randomElement()?.id
        return AppState(
            players: players,
            activePlayerID: randomFirstPlayer,
            isGameStarted: false,
            turnNumber: 1,
            turnStartedAt: .now,
            gameClock: StopwatchState(accumulated: 0, runningSince: nil),
            chessClock: ChessClockState.makeFresh(players: players, minutesPerPlayer: settings.defaultChessMinutes, running: false),
            turnMetrics: players.map { PlayerTurnMetric(playerID: $0.id) },
            toolHistory: [],
            modes: .empty,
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

    static let defaultSettings = AppSettings(startingLife: 40, defaultPlayerCount: 4, defaultChessMinutes: 20, prefersReducedAnimations: false, soundEnabled: true, orientationLock: .off)
}

struct StopwatchState: Codable {
    var accumulated: TimeInterval
    var runningSince: Date?
}

struct ChessClockState: Codable {
    var isEnabled: Bool
    var isRunning: Bool
    var minutesPerPlayer: Double
    var activePlayerID: UUID?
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
    var id: UUID { playerID }
    let playerID: UUID
    var secondsRemaining: TimeInterval
}

struct PlayerTurnMetric: Codable, Identifiable {
    var id: UUID { playerID }
    let playerID: UUID
    var turnsTaken: Int
    var totalActiveSeconds: TimeInterval

    init(playerID: UUID, turnsTaken: Int = 0, totalActiveSeconds: TimeInterval = 0) {
        self.playerID = playerID
        self.turnsTaken = turnsTaken
        self.totalActiveSeconds = totalActiveSeconds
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
    let id: UUID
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
            id: UUID(),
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
    var imageData: Data?

    static let presets: [PlayerTheme] = [
        PlayerTheme(primaryHex: "#8B3A1A", secondaryHex: "#D4713A", imageData: nil),
        PlayerTheme(primaryHex: "#1A3A5C", secondaryHex: "#3A7ABD", imageData: nil),
        PlayerTheme(primaryHex: "#1A4A2A", secondaryHex: "#3A8A4A", imageData: nil),
        PlayerTheme(primaryHex: "#6B1A3A", secondaryHex: "#C04060", imageData: nil),
        PlayerTheme(primaryHex: "#2D1B5E", secondaryHex: "#6B3FD0", imageData: nil),
        PlayerTheme(primaryHex: "#1A2A5C", secondaryHex: "#3060C0", imageData: nil),
        PlayerTheme(primaryHex: "#5C4A0A", secondaryHex: "#B89A20", imageData: nil),
        PlayerTheme(primaryHex: "#1A1A2E", secondaryHex: "#3A3A5E", imageData: nil)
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
        CounterValue(name: "Mana", isBuiltIn: true)
    ]
}

struct CommanderDamageEntry: Codable, Identifiable, Hashable {
    let id: UUID
    let sourcePlayerID: UUID
    var sourcePlayerName: String
    var slot: CommanderSlot
    var amount: Int

    init(sourcePlayerID: UUID, sourcePlayerName: String, slot: CommanderSlot, amount: Int = 0) {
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

    init(kind: ModeKind, isEnabled: Bool = false, cards: [ModeCard] = [], discard: [ModeCard] = [], currentCard: ModeCard? = nil) {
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
        "Bounty: Vara Beth Hannifer"
    ]
}
