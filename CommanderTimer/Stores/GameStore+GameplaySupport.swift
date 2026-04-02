import Foundation

// MARK: - Gameplay Internals

@MainActor
extension GameStore {
    func updatePlayer(_ playerID: PlayerID, mutate: (inout PlayerState) -> Void) {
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

    func normalizeGhostSeatIndex() {
        if state.players.count == 3 {
            state.ghostSeatIndex = min(3, max(0, state.ghostSeatIndex ?? 0))
        } else {
            state.ghostSeatIndex = nil
        }
    }

    func syncClockOwner(resetRunningSince: Bool = false, forceTimestampWhenOwnerExists: Bool = false) {
        let clockOwnerID = state.priorityPlayerID ?? state.activePlayerID
        state.chessClock.activePlayerID = clockOwnerID

        if resetRunningSince {
            if clockOwnerID == nil {
                state.chessClock.runningSince = nil
            } else if forceTimestampWhenOwnerExists || (state.chessClock.isEnabled && state.chessClock.isRunning) {
                state.chessClock.runningSince = now
            } else {
                state.chessClock.runningSince = nil
            }
        } else if clockOwnerID == nil {
            state.chessClock.runningSince = nil
        }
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

    func log(_ message: String) {
        state.gameLog.insert(GameLogEntry(message: message, turnNumber: state.turnNumber), at: 0)
        state.gameLog = Array(state.gameLog.prefix(200))
    }

    func playerName(_ id: PlayerID) -> String {
        state.players.first(where: { $0.id == id })?.name ?? "Unknown"
    }

    func nextAlivePlayerID(after currentID: PlayerID) -> PlayerID? {
        TurnRules.nextAlivePlayerID(players: state.players, after: currentID)
    }

    func checkElimination(for playerID: PlayerID) {
        guard let player = state.players.first(where: { $0.id == playerID }),
            !player.isEliminated
        else { return }

        if let reason = EliminationRules.eliminationReason(for: player, settings: state.settings) {
            toggleElimination(for: playerID)
            log(reason)
        }
    }

    func snapshotPlayer(_ playerID: PlayerID) {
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
}
