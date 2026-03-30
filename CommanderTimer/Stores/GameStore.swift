import Combine
import Foundation
import UIKit

// MARK: - GameStore

@MainActor
final class GameStore: ObservableObject {
    @Published var state: AppState

    @Published var now: Date
    @Published var rouletteHighlightID: UUID? = nil
    @Published var rouletteFinished = false
    @Published var canUndo = false
    @Published var gameHistory: [CompletedGame] = []
    @Published var persistenceRecoveryMessages: [String] = []

    struct UndoSnapshot {
        let playerID: UUID
        let player: PlayerState
    }

    var lastSnapshot: UndoSnapshot?
    let persistence: AppPersistence
    let soundPlayer: any SoundPlaying
    let haptics: any HapticsProviding
    let dateProvider: any DateProviding
    let randomizer: any Randomizing
    private var cancellables = Set<AnyCancellable>()
    private let invariantFailureHandler: (String) -> Void
    var rouletteGeneration = UUID()
    var rouletteWorkItems: [DispatchWorkItem] = []
    lazy var turnEngine = TurnEngine(store: self)
    lazy var clockController = ClockController(store: self)
    lazy var playerStore = PlayerStore(store: self)
    lazy var modeStore = ModeStore(store: self)
    lazy var persistenceCoordinator = PersistenceCoordinator(store: self)

    init(
        persistence: AppPersistence = .shared,
        loadResult: PersistenceLoadResult? = nil,
        startTicker: Bool = true,
        soundPlayer: any SoundPlaying = LiveSoundPlayer.shared,
        haptics: any HapticsProviding = LiveHapticsProvider.shared,
        dateProvider: any DateProviding = SystemDateProvider(),
        randomizer: any Randomizing = SystemRandomizer(),
        invariantFailureHandler: @escaping (String) -> Void = GameStore.defaultInvariantFailureHandler
    ) {
        self.persistence = persistence
        self.soundPlayer = soundPlayer
        self.haptics = haptics
        self.dateProvider = dateProvider
        self.randomizer = randomizer
        self.invariantFailureHandler = invariantFailureHandler
        now = dateProvider.now()
        let loaded = loadResult ?? persistence.loadAppData()
        state = loaded.state
        gameHistory = loaded.history
        persistenceRecoveryMessages = loaded.recoveryMessages

        migrateLegacyThemeImagesIfNeeded()
        soundPlayer.isEnabled = state.settings.soundEnabled
        Self.applyOrientationLock(state.settings.orientationLock)
        validateStateSnapshot(context: "initial load")

        $state
            .dropFirst()
            .debounce(for: .milliseconds(250), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.persist()
            }
            .store(in: &cancellables)

        if startTicker {
            Timer.publish(every: 1, on: .main, in: .common)
                .autoconnect()
                .sink { [weak self] value in
                    self?.handleTick(value)
                }
                .store(in: &cancellables)
        }
    }

    var activePlayer: PlayerState? {
        guard let activePlayerID = state.activePlayerID else { return nil }
        return state.players.first(where: { $0.id == activePlayerID })
    }

    func gameElapsed() -> TimeInterval {
        clockController.gameElapsed()
    }

    func currentTurnElapsed() -> TimeInterval {
        turnEngine.currentTurnElapsed()
    }

    func totalTurnTime(for playerID: UUID) -> TimeInterval {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.totalActiveSeconds ?? 0
    }

    func turnsTaken(for playerID: UUID) -> Int {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.turnsTaken ?? 0
    }

    func remainingClock(for playerID: UUID) -> TimeInterval {
        clockController.remainingClock(for: playerID)
    }

    func replaceState(with newState: AppState) {
        state = newState
        validateStateSnapshot(context: "replace state")
    }

    func setPlayers(_ players: [PlayerState]) {
        state.players = players
    }

    func setActivePlayer(_ playerID: UUID?) {
        state.activePlayerID = playerID
    }

    func setGameStarted(_ isStarted: Bool) {
        state.isGameStarted = isStarted
    }

    func setTurnNumber(_ turnNumber: Int) {
        state.turnNumber = turnNumber
    }

    func setTurnStartedAt(_ date: Date) {
        state.turnStartedAt = date
    }

    func updateGameClock(_ mutate: (inout StopwatchState) -> Void) {
        mutate(&state.gameClock)
    }

    func updateChessClock(_ mutate: (inout ChessClockState) -> Void) {
        mutate(&state.chessClock)
    }

    func updateTurnMetrics(_ mutate: (inout [PlayerTurnMetric]) -> Void) {
        mutate(&state.turnMetrics)
    }

    func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        mutate(&state.settings)
    }

    func updateTokens(_ mutate: (inout GameTokens) -> Void) {
        mutate(&state.tokens)
    }

    func setAutoEliminateOnZeroLife(_ enabled: Bool) {
        updateSettings { $0.autoEliminateOnZeroLife = enabled }
    }

    func setDefaultPlayerCountSetting(_ count: Int) {
        updateSettings { $0.defaultPlayerCount = count }
    }

    func setPoisonThreshold(_ threshold: Int) {
        updateSettings { $0.poisonThreshold = threshold }
    }

    func setCommanderDamageThreshold(_ threshold: Int) {
        updateSettings { $0.commanderDamageThreshold = threshold }
    }

    func clearPersistenceRecoveryMessages() {
        persistenceRecoveryMessages.removeAll()
    }

    func appendPersistenceRecoveryMessage(_ message: String) {
        guard !message.isEmpty else { return }
        guard persistenceRecoveryMessages.contains(message) == false else { return }
        persistenceRecoveryMessages.append(message)
    }

    func validateStateSnapshot(context: String) {
        let playerIDs = Set(state.players.map(\.id))
        var criticalIssues: [String] = []

        if state.players.isEmpty {
            criticalIssues.append("State has no players after \(context).")
        }

        if let activePlayerID = state.activePlayerID, !playerIDs.contains(activePlayerID) {
            criticalIssues.append("Active player is missing from player list after \(context).")
        }

        if let chessActivePlayerID = state.chessClock.activePlayerID, !playerIDs.contains(chessActivePlayerID) {
            criticalIssues.append("Chess clock active player is missing from player list after \(context).")
        }

        for issue in criticalIssues {
            AppLogger.state.error("\(issue, privacy: .public)")
            invariantFailureHandler(issue)
        }

        let metricIDs = Set(state.turnMetrics.map(\.playerID))
        let missingMetrics = playerIDs.subtracting(metricIDs)
        if !missingMetrics.isEmpty {
            AppLogger.state.warning(
                "Turn metrics are missing \(missingMetrics.count, privacy: .public) player entries after \(context, privacy: .public)."
            )
        }

        let bankIDs = Set(state.chessClock.banks.map(\.playerID))
        let missingBanks = playerIDs.subtracting(bankIDs)
        if !missingBanks.isEmpty {
            AppLogger.state.warning(
                "Chess banks are missing \(missingBanks.count, privacy: .public) player entries after \(context, privacy: .public)."
            )
        }
    }

    nonisolated private static func defaultInvariantFailureHandler(_ message: String) {
        guard _isDebugAssertConfiguration() else { return }
        assertionFailure(message)
    }
}
