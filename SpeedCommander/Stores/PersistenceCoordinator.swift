import Foundation

@MainActor
final class PersistenceCoordinator {
    unowned let store: GameStore

    init(store: GameStore) {
        self.store = store
    }

    func archiveCurrentGame() {
        let duration = store.gameElapsed()
        guard duration > 10 else { return }

        let game = CompletedGame(
            duration: duration,
            turnCount: store.state.turnNumber,
            players: completedPlayers(),
            winnerName: GameOutcomeRules.winnerName(players: store.state.players)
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

        for index in store.state.players.indices where migrateLegacyThemeImage(at: index) {
            didMigrate = true
        }

        if didMigrate {
            store.appendPersistenceRecoveryMessage("Migrated legacy player images into file storage.")
            persist()
        }
    }

    private func completedPlayers() -> [CompletedPlayer] {
        store.state.players.map { player in
            CompletedPlayer(
                name: player.name,
                finalLife: player.life,
                wasEliminated: player.isEliminated,
                commanderName: player.primaryCommanderName,
                turnsTaken: store.state.turnMetrics.first(where: { $0.playerID == player.id })?.turnsTaken ?? 0,
                poisonCounters: player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
            )
        }
    }

    private func migrateLegacyThemeImage(at index: Int) -> Bool {
        let theme = store.state.players[index].theme
        guard theme.hasLegacyImageData,
            let data = theme.legacyImageBytes()
        else {
            return false
        }

        do {
            let assetID = try ThemeImageStore.shared.migrateLegacyImageData(
                data,
                for: store.state.players[index].id.rawValue
            )
            store.state.players[index].theme = theme.migratedTheme(using: assetID)
            return true
        } catch {
            AppLogger.persistence.error(
                "Failed to migrate legacy image for \(self.store.state.players[index].name, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            if theme.hasLegacyImageData {
                store.state.players[index].theme = theme.migratedTheme(using: nil)
                return true
            }
            return false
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
