import Foundation
import UIKit

// MARK: - GameStore Persistence

@MainActor
extension GameStore {
    func archiveCurrentGame() {
        persistenceCoordinator.archiveCurrentGame()
    }

    func persistHistory() {
        persistenceCoordinator.persistHistory()
    }

    func handleTick(_ tick: Date) {
        clockController.handleTick(tick)
    }

    func persist() {
        persistenceCoordinator.persist()
    }

    func persistImmediately(reason: String) {
        persistenceCoordinator.persistImmediately(reason: reason)
    }

    func handleAppDidEnterBackground() {
        persistImmediately(reason: "scene_background")
    }

    func elapsed(for stopwatch: StopwatchState) -> TimeInterval {
        clockController.elapsed(for: stopwatch, at: now)
    }

    func applyElapsedTurnTime() {
        clockController.applyElapsedTurnTime()
    }

    func setBank(for playerID: PlayerID, seconds: TimeInterval) {
        clockController.setBank(for: playerID, seconds: seconds)
    }

    func addToolHistory(_ message: String) {
        state.toolHistory.insert(ToolHistoryEntry(message: message), at: 0)
        state.toolHistory = Array(state.toolHistory.prefix(25))
    }

    static func applyOrientationLock(_ lock: OrientationLock) {
        switch lock {
        case .off:
            AppDelegate.orientationLock = .all
        case .portrait:
            AppDelegate.orientationLock = .portrait
        case .landscape:
            AppDelegate.orientationLock = .landscape
        }
    }
}

// MARK: - ClockController

@MainActor
final class ClockController {
    unowned let store: GameStore

    init(store: GameStore) {
        self.store = store
    }

    func gameElapsed(at date: Date) -> TimeInterval {
        elapsed(for: store.state.gameClock, at: date)
    }

    func remainingClock(for playerID: PlayerID, at date: Date) -> TimeInterval {
        let base = store.state.chessClock.banks.first(where: { $0.playerID == playerID })?.secondsRemaining ?? 0
        guard store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            store.state.chessClock.activePlayerID == playerID,
            let runningSince = store.state.chessClock.runningSince
        else {
            return max(0, base)
        }
        return max(0, base - date.timeIntervalSince(runningSince))
    }

    func handleTick(_ tick: Date) {
        store.now = tick
        if store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            let activePlayerID = store.state.chessClock.activePlayerID
        {
            if store.state.players.contains(where: { $0.id == activePlayerID }) == false {
                AppLogger.state.warning("Chess clock is running for a player that no longer exists.")
                return
            }
            let remaining = remainingClock(for: activePlayerID, at: tick)
            if remaining <= 0 {
                setBank(for: activePlayerID, seconds: 0)
                if let player = store.state.players.first(where: { $0.id == activePlayerID }), !player.isEliminated {
                    store.toggleElimination(for: activePlayerID)
                    store.addToolHistory("\(player.name) timed out.")
                }
            } else if remaining <= 10 && Int(remaining) != Int(remaining + 1) {
                store.playFeedback(.warning)
            }
        }
    }

    func elapsed(for stopwatch: StopwatchState, at date: Date) -> TimeInterval {
        if let runningSince = stopwatch.runningSince {
            return stopwatch.accumulated + date.timeIntervalSince(runningSince)
        }
        return stopwatch.accumulated
    }

    func applyElapsedTurnTime() {
        let elapsed = store.currentTurnElapsed()
        if let currentPlayerID = store.state.activePlayerID,
            let metricIndex = store.state.turnMetrics.firstIndex(where: { $0.playerID == currentPlayerID })
        {
            store.state.turnMetrics[metricIndex].turnsTaken += 1
            store.state.turnMetrics[metricIndex].totalActiveSeconds += elapsed
        }

        if store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            let currentPlayerID = store.state.chessClock.activePlayerID
        {
            let remaining = remainingClock(for: currentPlayerID, at: store.now)
            setBank(for: currentPlayerID, seconds: remaining)
        }
    }

    func setBank(for playerID: PlayerID, seconds: TimeInterval) {
        store.mutateChessClock {
            if let index = $0.banks.firstIndex(where: { $0.playerID == playerID }) {
                $0.banks[index].secondsRemaining = max(0, seconds)
            }
            $0.runningSince = store.now
        }
    }

    func toggleGameClock() {
        if store.state.gameClock.runningSince == nil {
            store.state.gameClock.runningSince = store.now
        } else {
            store.state.gameClock.accumulated = gameElapsed(at: store.now)
            store.state.gameClock.runningSince = nil
        }
        store.playFeedback(.tap)
    }

    func toggleChessClock() {
        guard store.state.chessClock.isEnabled else {
            store.mutateChessClock {
                $0.isEnabled = true
                $0.isRunning = true
                $0.activePlayerID = store.state.activePlayerID
                $0.runningSince = store.now
            }
            store.playFeedback(.tap)
            return
        }

        if store.state.chessClock.isRunning {
            applyElapsedTurnTime()
            store.mutateChessClock {
                $0.isRunning = false
                $0.runningSince = nil
            }
        } else {
            store.mutateChessClock {
                $0.isRunning = true
                $0.activePlayerID = store.state.activePlayerID
                $0.runningSince = store.now
            }
        }
        store.playFeedback(.tap)
    }

    func setChessMinutes(_ minutes: Double) {
        let clamped = min(90, max(1, minutes))
        store.state.settings.defaultChessMinutes = clamped
        store.mutateChessClock {
            $0.minutesPerPlayer = clamped
            $0.banks = store.state.players.map { player in
                let current = remainingClock(for: player.id, at: store.now)
                return PlayerBank(playerID: player.id, secondsRemaining: min(clamped * 60, current))
            }
        }
    }
}

// MARK: - PersistenceCoordinator

@MainActor
final class PersistenceCoordinator {
    unowned let store: GameStore

    init(store: GameStore) {
        self.store = store
    }

    func archiveCurrentGame() {
        let duration = store.gameElapsed()
        guard duration > 10 else { return }
        let winnerName = GameOutcomeRules.winnerName(players: store.state.players)

        let completedPlayers = store.state.players.map { player in
            CompletedPlayer(
                name: player.name,
                finalLife: player.life,
                wasEliminated: player.isEliminated,
                commanderName: player.primaryCommanderName,
                turnsTaken: store.state.turnMetrics.first(where: { $0.playerID == player.id })?.turnsTaken ?? 0,
                poisonCounters: player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
            )
        }

        let game = CompletedGame(
            duration: duration,
            turnCount: store.state.turnNumber,
            players: completedPlayers,
            winnerName: winnerName
        )

        store.gameHistory.insert(game, at: 0)
        store.gameHistory = Array(store.gameHistory.prefix(50))
        persistHistory()
    }

    func persistHistory() {
        store.persistence.saveHistory(store.gameHistory)
        reportLatestPersistenceErrorIfNeeded()
    }

    func persist() {
        store.persistence.saveState(store.state)
        reportLatestPersistenceErrorIfNeeded()
    }

    func persistImmediately(reason: String) {
        AppLogger.persistence.notice("Persisting immediately for \(reason, privacy: .public).")
        persistHistory()
        persist()
    }

    func migrateLegacyThemeImagesIfNeeded() {
        var didMigrate = false
        for index in store.state.players.indices {
            let theme = store.state.players[index].theme
            guard theme.hasLegacyImageData,
                let data = theme.legacyImageBytes()
            else {
                continue
            }

            do {
                let assetID = try ThemeImageStore.shared.migrateLegacyImageData(
                    data, for: store.state.players[index].id.rawValue)
                store.state.players[index].theme = theme.migratedTheme(using: assetID)
                didMigrate = true
            } catch {
                AppLogger.persistence.error(
                    "Failed to migrate legacy image for \(self.store.state.players[index].name, privacy: .public): \(String(describing: error), privacy: .public)"
                )
                if theme.hasLegacyImageData {
                    store.state.players[index].theme = theme.migratedTheme(using: nil)
                    didMigrate = true
                }
            }
        }

        if didMigrate {
            store.appendPersistenceRecoveryMessage("Migrated legacy player images into file storage.")
            persist()
        }
    }

    private func reportLatestPersistenceErrorIfNeeded() {
        guard let message = store.persistence.lastSaveErrorMessage else { return }
        AppLogger.persistence.error("Latest persistence save error: \(message, privacy: .public)")
        store.appendPersistenceRecoveryMessage(
            "Could not save the latest game changes. Recent progress may be lost if the app closes."
        )
    }
}

// MARK: - Persistence Internals

@MainActor
private extension GameStore {
    func mutateChessClock(_ mutate: (inout ChessClockState) -> Void) {
        mutate(&state.chessClock)
    }

    func appendPersistenceRecoveryMessage(_ message: String) {
        guard !message.isEmpty else { return }
        guard persistenceRecoveryMessages.contains(message) == false else { return }
        persistenceRecoveryMessages.append(message)
    }
}
