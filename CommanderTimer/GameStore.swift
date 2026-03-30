import Combine
import Foundation
import UIKit

@MainActor
final class GameStore: ObservableObject {
    @Published var state: AppState {
        didSet {
            persist()
        }
    }

    @Published var now = Date()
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
    private var cancellables = Set<AnyCancellable>()
    var rouletteGeneration = UUID()
    var rouletteWorkItems: [DispatchWorkItem] = []

    init(
        persistence: AppPersistence = .shared,
        loadResult: PersistenceLoadResult? = nil,
        startTicker: Bool = true
    ) {
        self.persistence = persistence
        let loaded = loadResult ?? persistence.loadAppData()
        state = loaded.state
        gameHistory = loaded.history
        persistenceRecoveryMessages = loaded.recoveryMessages

        migrateLegacyThemeImagesIfNeeded()
        SoundManager.shared.isEnabled = state.settings.soundEnabled
        Self.applyOrientationLock(state.settings.orientationLock)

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
        elapsed(for: state.gameClock)
    }

    func currentTurnElapsed() -> TimeInterval {
        now.timeIntervalSince(state.turnStartedAt)
    }

    func totalTurnTime(for playerID: UUID) -> TimeInterval {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.totalActiveSeconds ?? 0
    }

    func turnsTaken(for playerID: UUID) -> Int {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.turnsTaken ?? 0
    }

    func remainingClock(for playerID: UUID) -> TimeInterval {
        let base = state.chessClock.banks.first(where: { $0.playerID == playerID })?.secondsRemaining ?? 0
        guard state.chessClock.isEnabled,
              state.chessClock.isRunning,
              state.chessClock.activePlayerID == playerID,
              let runningSince = state.chessClock.runningSince else {
            return max(0, base)
        }
        return max(0, base - now.timeIntervalSince(runningSince))
    }
}
