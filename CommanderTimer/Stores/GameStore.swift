import Combine
import Foundation
import UIKit

// MARK: - GameStore

@MainActor
final class GameStore: ObservableObject {
    @Published var state: AppState

    var now: Date
    @Published var rouletteHighlightID: PlayerID? = nil
    @Published var rouletteFinished = false
    @Published var canUndo = false
    @Published var gameHistory: [CompletedGame] = []
    @Published var persistenceRecoveryMessages: [String] = []

    struct UndoSnapshot {
        let playerID: PlayerID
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

        normalizeSupportedPlayerCounts()
        persistenceCoordinator.migrateLegacyThemeImagesIfNeeded()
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
        clockController.gameElapsed(at: now)
    }

    func gameElapsed(at date: Date) -> TimeInterval {
        clockController.gameElapsed(at: date)
    }

    func currentTurnElapsed() -> TimeInterval {
        turnEngine.currentTurnElapsed(at: now)
    }

    func currentTurnElapsed(at date: Date) -> TimeInterval {
        turnEngine.currentTurnElapsed(at: date)
    }

    func totalTurnTime(for playerID: PlayerID) -> TimeInterval {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.totalActiveSeconds ?? 0
    }

    func turnsTaken(for playerID: PlayerID) -> Int {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.turnsTaken ?? 0
    }

    func remainingClock(for playerID: PlayerID) -> TimeInterval {
        clockController.remainingClock(for: playerID, at: now)
    }

    func remainingClock(for playerID: PlayerID, at date: Date) -> TimeInterval {
        clockController.remainingClock(for: playerID, at: date)
    }

    func setAutoEliminateOnZeroLife(_ enabled: Bool) {
        state.settings.autoEliminateOnZeroLife = enabled
    }

    func setDefaultPlayerCountSetting(_ count: Int) {
        state.settings.defaultPlayerCount = AppSettings.clampedPlayerCount(count)
    }

    func setPoisonThreshold(_ threshold: Int) {
        state.settings.poisonThreshold = threshold
    }

    func setCommanderDamageThreshold(_ threshold: Int) {
        state.settings.commanderDamageThreshold = threshold
    }

    func clearPersistenceRecoveryMessages() {
        persistenceRecoveryMessages.removeAll()
    }

    func validateStateSnapshot(context: String) {
        let playerIDs = Set(state.players.map(\.id))
        let criticalIssues =
            playerCountIssues(context: context)
            + trackedPlayerIssues(context: context, playerIDs: playerIDs)
            + ghostSeatIssues(context: context)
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

    private func normalizeSupportedPlayerCounts() {
        state.settings.defaultPlayerCount = AppSettings.clampedPlayerCount(state.settings.defaultPlayerCount)

        guard !AppSettings.supportedPlayerCounts.contains(state.players.count) else { return }
        playerStore.setPlayerCount(AppSettings.clampedPlayerCount(state.players.count))
    }

    private func playerCountIssues(context: String) -> [String] {
        var issues: [String] = []
        if state.players.isEmpty {
            issues.append("State has no players after \(context).")
        }
        if !AppSettings.supportedPlayerCounts.contains(state.players.count) {
            issues.append("Unsupported player count \(state.players.count) after \(context).")
        }
        return issues
    }

    private func trackedPlayerIssues(context: String, playerIDs: Set<PlayerID>) -> [String] {
        [
            missingTrackedPlayerIssue(
                state.activePlayerID,
                label: "Active player",
                context: context,
                playerIDs: playerIDs
            ),
            missingTrackedPlayerIssue(
                state.priorityPlayerID,
                label: "Priority player",
                context: context,
                playerIDs: playerIDs
            ),
            missingTrackedPlayerIssue(
                state.chessClock.activePlayerID,
                label: "Chess clock active player",
                context: context,
                playerIDs: playerIDs
            ),
        ]
        .compactMap { $0 }
    }

    private func ghostSeatIssues(context: String) -> [String] {
        guard state.players.count == 3 else {
            return state.ghostSeatIndex == nil
                ? [] : ["Ghost seat index is set for non-3-player game after \(context)."]
        }
        guard let ghostSeatIndex = state.ghostSeatIndex else {
            return []
        }
        return (0...3).contains(ghostSeatIndex) ? [] : ["Ghost seat index is out of range after \(context)."]
    }

    private func missingTrackedPlayerIssue(
        _ playerID: PlayerID?,
        label: String,
        context: String,
        playerIDs: Set<PlayerID>
    ) -> String? {
        guard let playerID, !playerIDs.contains(playerID) else {
            return nil
        }
        return "\(label) is missing from player list after \(context)."
    }
}
