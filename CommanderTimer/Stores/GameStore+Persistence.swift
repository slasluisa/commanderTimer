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
        clockController.elapsed(for: stopwatch)
    }

    func applyElapsedTurnTime() {
        clockController.applyElapsedTurnTime()
    }

    func setBank(for playerID: UUID, seconds: TimeInterval) {
        clockController.setBank(for: playerID, seconds: seconds)
    }

    func nextAlivePlayerID(after currentID: UUID) -> UUID? {
        TurnRules.nextAlivePlayerID(players: state.players, after: currentID)
    }

    func updatePlayer(_ playerID: UUID, mutate: (inout PlayerState) -> Void) {
        guard let index = state.players.firstIndex(where: { $0.id == playerID }) else { return }
        mutate(&state.players[index])
    }

    func reseatPlayers() {
        for index in state.players.indices {
            state.players[index].seat = index + 1
            if state.players[index].name.hasPrefix("Player ") {
                state.players[index].name = "Player \(index + 1)"
            }
        }
    }

    func syncAncillaryState() {
        let ids = Set(state.players.map(\.id))

        for player in state.players where !state.turnMetrics.contains(where: { $0.playerID == player.id }) {
            state.turnMetrics.append(PlayerTurnMetric(playerID: player.id))
        }
        state.turnMetrics.removeAll { !ids.contains($0.playerID) }

        let fullBank = state.chessClock.minutesPerPlayer * 60
        for player in state.players where !state.chessClock.banks.contains(where: { $0.playerID == player.id }) {
            state.chessClock.banks.append(PlayerBank(playerID: player.id, secondsRemaining: fullBank))
        }
        state.chessClock.banks.removeAll { !ids.contains($0.playerID) }

        for playerIndex in state.players.indices {
            state.players[playerIndex].incomingCommanderDamage.removeAll { !ids.contains($0.sourcePlayerID) }
        }

        refreshCommanderDamageNames()
        validateStateSnapshot(context: "sync ancillary state")
    }

    func refreshCommanderDamageNames() {
        let names = Dictionary(uniqueKeysWithValues: state.players.map { ($0.id, $0.name) })
        for playerIndex in state.players.indices {
            for damageIndex in state.players[playerIndex].incomingCommanderDamage.indices {
                let sourceID = state.players[playerIndex].incomingCommanderDamage[damageIndex].sourcePlayerID
                state.players[playerIndex].incomingCommanderDamage[damageIndex].sourcePlayerName =
                    names[sourceID] ?? "Unknown"
            }
        }
    }

    func addToolHistory(_ message: String) {
        state.toolHistory.insert(ToolHistoryEntry(message: message), at: 0)
        state.toolHistory = Array(state.toolHistory.prefix(25))
    }

    func log(_ message: String) {
        state.gameLog.insert(GameLogEntry(message: message, turnNumber: state.turnNumber), at: 0)
        state.gameLog = Array(state.gameLog.prefix(200))
    }

    func playerName(_ id: UUID) -> String {
        state.players.first(where: { $0.id == id })?.name ?? "Unknown"
    }

    func deck(for kind: ModeKind) -> ModeDeck {
        switch kind {
        case .planechase:
            return state.modes.planechase
        case .archenemy:
            return state.modes.archenemy
        case .bounty:
            return state.modes.bounty
        }
    }

    func setDeck(_ deck: ModeDeck, for kind: ModeKind) {
        switch kind {
        case .planechase:
            state.modes.planechase = deck
        case .archenemy:
            state.modes.archenemy = deck
        case .bounty:
            state.modes.bounty = deck
        }
    }

    func checkElimination(for playerID: UUID) {
        guard let player = state.players.first(where: { $0.id == playerID }),
            !player.isEliminated
        else { return }

        if let reason = EliminationRules.eliminationReason(for: player, settings: state.settings) {
            toggleElimination(for: playerID)
            log(reason)
        }
    }

    func snapshotPlayer(_ playerID: UUID) {
        guard let player = state.players.first(where: { $0.id == playerID }) else { return }
        lastSnapshot = UndoSnapshot(playerID: playerID, player: player)
        canUndo = true
    }

    func cancelRoulette() {
        rouletteGeneration = UUID()
        rouletteWorkItems.forEach { $0.cancel() }
        rouletteWorkItems.removeAll()
        rouletteHighlightID = nil
        rouletteFinished = false
    }

    func migrateLegacyThemeImagesIfNeeded() {
        persistenceCoordinator.migrateLegacyThemeImagesIfNeeded()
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

    func gameElapsed() -> TimeInterval {
        elapsed(for: store.state.gameClock)
    }

    func remainingClock(for playerID: UUID) -> TimeInterval {
        let base = store.state.chessClock.banks.first(where: { $0.playerID == playerID })?.secondsRemaining ?? 0
        guard store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            store.state.chessClock.activePlayerID == playerID,
            let runningSince = store.state.chessClock.runningSince
        else {
            return max(0, base)
        }
        return max(0, base - store.now.timeIntervalSince(runningSince))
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
            let remaining = remainingClock(for: activePlayerID)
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

    func elapsed(for stopwatch: StopwatchState) -> TimeInterval {
        if let runningSince = stopwatch.runningSince {
            return stopwatch.accumulated + store.now.timeIntervalSince(runningSince)
        }
        return stopwatch.accumulated
    }

    func applyElapsedTurnTime() {
        let elapsed = store.currentTurnElapsed()
        if let currentPlayerID = store.state.activePlayerID,
            let metricIndex = store.state.turnMetrics.firstIndex(where: { $0.playerID == currentPlayerID })
        {
            store.updateTurnMetrics {
                $0[metricIndex].turnsTaken += 1
                $0[metricIndex].totalActiveSeconds += elapsed
            }
        }

        if store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            let currentPlayerID = store.state.chessClock.activePlayerID
        {
            let remaining = remainingClock(for: currentPlayerID)
            setBank(for: currentPlayerID, seconds: remaining)
        }
    }

    func setBank(for playerID: UUID, seconds: TimeInterval) {
        store.updateChessClock {
            if let index = $0.banks.firstIndex(where: { $0.playerID == playerID }) {
                $0.banks[index].secondsRemaining = max(0, seconds)
            }
            $0.runningSince = store.now
        }
    }

    func toggleGameClock() {
        if store.state.gameClock.runningSince == nil {
            store.updateGameClock { $0.runningSince = store.now }
        } else {
            store.updateGameClock {
                $0.accumulated = gameElapsed()
                $0.runningSince = nil
            }
        }
        store.playFeedback(.tap)
    }

    func toggleChessClock() {
        guard store.state.chessClock.isEnabled else {
            store.updateChessClock {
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
            store.updateChessClock {
                $0.isRunning = false
                $0.runningSince = nil
            }
        } else {
            store.updateChessClock {
                $0.isRunning = true
                $0.activePlayerID = store.state.activePlayerID
                $0.runningSince = store.now
            }
        }
        store.playFeedback(.tap)
    }

    func setChessMinutes(_ minutes: Double) {
        let clamped = min(90, max(1, minutes))
        store.updateSettings { $0.defaultChessMinutes = clamped }
        store.updateChessClock {
            $0.minutesPerPlayer = clamped
            $0.banks = store.state.players.map { player in
                let current = remainingClock(for: player.id)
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
                    data, for: store.state.players[index].id)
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
