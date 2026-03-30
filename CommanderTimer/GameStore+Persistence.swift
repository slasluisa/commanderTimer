import Foundation
import UIKit

@MainActor
extension GameStore {
    func archiveCurrentGame() {
        let duration = gameElapsed()
        guard duration > 10 else { return }

        let alivePlayers = state.players.filter { !$0.isEliminated }
        let winnerName = alivePlayers.count == 1 ? alivePlayers.first?.name : nil

        let completedPlayers = state.players.map { player in
            CompletedPlayer(
                name: player.name,
                finalLife: player.life,
                wasEliminated: player.isEliminated,
                commanderName: player.primaryCommanderName,
                turnsTaken: state.turnMetrics.first(where: { $0.playerID == player.id })?.turnsTaken ?? 0,
                poisonCounters: player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
            )
        }

        let game = CompletedGame(
            duration: duration,
            turnCount: state.turnNumber,
            players: completedPlayers,
            winnerName: winnerName
        )

        gameHistory.insert(game, at: 0)
        gameHistory = Array(gameHistory.prefix(50))
        persistHistory()
    }

    func persistHistory() {
        persistence.saveHistory(gameHistory)
    }

    func handleTick(_ tick: Date) {
        now = tick
        if state.chessClock.isEnabled,
           state.chessClock.isRunning,
           let activePlayerID = state.chessClock.activePlayerID {
            let remaining = remainingClock(for: activePlayerID)
            if remaining <= 0 {
                setBank(for: activePlayerID, seconds: 0)
                if let player = state.players.first(where: { $0.id == activePlayerID }), !player.isEliminated {
                    toggleElimination(for: activePlayerID)
                    addToolHistory("\(player.name) timed out.")
                }
            } else if remaining <= 10 && Int(remaining) != Int(remaining + 1) {
                Haptics.warning()
                SoundManager.shared.play("warning")
            }
        }
    }

    func persist() {
        persistence.saveState(state)
    }

    func elapsed(for stopwatch: StopwatchState) -> TimeInterval {
        if let runningSince = stopwatch.runningSince {
            return stopwatch.accumulated + now.timeIntervalSince(runningSince)
        }
        return stopwatch.accumulated
    }

    func applyElapsedTurnTime() {
        let elapsed = currentTurnElapsed()
        if let currentPlayerID = state.activePlayerID,
           let metricIndex = state.turnMetrics.firstIndex(where: { $0.playerID == currentPlayerID }) {
            state.turnMetrics[metricIndex].turnsTaken += 1
            state.turnMetrics[metricIndex].totalActiveSeconds += elapsed
        }

        if state.chessClock.isEnabled,
           state.chessClock.isRunning,
           let currentPlayerID = state.chessClock.activePlayerID {
            let remaining = remainingClock(for: currentPlayerID)
            setBank(for: currentPlayerID, seconds: remaining)
        }
    }

    func setBank(for playerID: UUID, seconds: TimeInterval) {
        if let index = state.chessClock.banks.firstIndex(where: { $0.playerID == playerID }) {
            state.chessClock.banks[index].secondsRemaining = max(0, seconds)
        }
        state.chessClock.runningSince = now
    }

    func nextAlivePlayerID(after currentID: UUID) -> UUID? {
        guard let currentIndex = state.players.firstIndex(where: { $0.id == currentID }) else {
            return state.players.first(where: { !$0.isEliminated })?.id
        }

        for offset in 1...state.players.count {
            let index = (currentIndex + offset) % state.players.count
            if !state.players[index].isEliminated {
                return state.players[index].id
            }
        }
        return nil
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
    }

    func refreshCommanderDamageNames() {
        let names = Dictionary(uniqueKeysWithValues: state.players.map { ($0.id, $0.name) })
        for playerIndex in state.players.indices {
            for damageIndex in state.players[playerIndex].incomingCommanderDamage.indices {
                let sourceID = state.players[playerIndex].incomingCommanderDamage[damageIndex].sourcePlayerID
                state.players[playerIndex].incomingCommanderDamage[damageIndex].sourcePlayerName = names[sourceID] ?? "Unknown"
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
              !player.isEliminated else { return }

        var reason: String?

        if state.settings.autoEliminateOnZeroLife && player.life <= 0 {
            reason = "\(player.name) eliminated (life <= 0)"
        }

        if reason == nil {
            let poison = player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
            if poison >= state.settings.poisonThreshold {
                reason = "\(player.name) eliminated (\(poison) poison)"
            }
        }

        if reason == nil {
            for entry in player.incomingCommanderDamage {
                if entry.amount >= state.settings.commanderDamageThreshold {
                    reason = "\(player.name) eliminated (\(entry.amount) commander damage from \(entry.sourcePlayerName))"
                    break
                }
            }
        }

        if let reason {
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
        var didMigrate = false
        for index in state.players.indices {
            let theme = state.players[index].theme
            guard theme.hasLegacyImageData,
                  let data = theme.legacyImageBytes(),
                  let assetID = try? ThemeImageStore.shared.migrateLegacyImageData(data, for: state.players[index].id) else {
                if theme.hasLegacyImageData {
                    state.players[index].theme = theme.migratedTheme(using: nil)
                    didMigrate = true
                }
                continue
            }
            state.players[index].theme = theme.migratedTheme(using: assetID)
            didMigrate = true
        }

        if didMigrate {
            persistenceRecoveryMessages.append("Migrated legacy player images into file storage.")
            persist()
        }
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
