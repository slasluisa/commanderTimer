import Foundation

@MainActor
final class PlayerStore {
    unowned let store: GameStore

    init(store: GameStore) {
        self.store = store
    }

    func setStartingLife(_ life: Int) {
        store.state.settings.startingLife = life
    }

    func setPlayerCount(_ newCount: Int) {
        let clamped = AppSettings.clampedPlayerCount(newCount)
        if clamped == store.state.players.count { return }
        let previousClockOwnerID = store.state.priorityPlayerID ?? store.state.activePlayerID

        if clamped > store.state.players.count {
            let extra = (store.state.players.count..<clamped).map {
                PlayerState.fresh(index: $0, startingLife: store.state.settings.startingLife)
            }
            store.state.players.append(contentsOf: extra)
        } else {
            let removedIDs = Set(store.state.players.suffix(from: clamped).map(\.id))
            store.state.players = Array(store.state.players.prefix(clamped))
            store.state.turnMetrics.removeAll { removedIDs.contains($0.playerID) }
            store.state.chessClock.banks.removeAll { removedIDs.contains($0.playerID) }

            if let priorityPlayerID = store.state.priorityPlayerID, removedIDs.contains(priorityPlayerID) {
                store.state.priorityPlayerID = nil
            }

            if let activePlayerID = store.state.activePlayerID, removedIDs.contains(activePlayerID) {
                store.state.activePlayerID = store.state.players.first?.id
                store.state.turnStartedAt = store.now
            }
        }

        store.normalizeGhostSeatIndex()
        let currentClockOwnerID = store.state.priorityPlayerID ?? store.state.activePlayerID
        store.syncClockOwner(
            resetRunningSince: currentClockOwnerID != previousClockOwnerID,
            forceTimestampWhenOwnerExists: true
        )

        store.reseatPlayers()
        store.syncAncillaryState()
        store.validateStateSnapshot(context: "set player count")
    }

    func adjustLife(for playerID: PlayerID, by delta: Int) {
        store.snapshotState()
        store.updatePlayer(playerID) { player in
            player.life += delta
        }

        let name = store.playerName(playerID)
        let life = store.state.players.first(where: { $0.id == playerID })?.life ?? 0
        store.log("\(name) \(delta > 0 ? "+" : "")\(delta) -> \(life)")
        if delta > 0 {
            store.playFeedback(.lifeGain)
        } else if abs(delta) >= 10 {
            store.playFeedback(.heavyImpact)
        } else {
            store.playFeedback(.lifeLoss)
        }
        store.checkElimination(for: playerID)
    }

    func setLife(for playerID: PlayerID, to value: Int) {
        store.snapshotState()
        let oldLife = store.state.players.first(where: { $0.id == playerID })?.life ?? 0
        store.updatePlayer(playerID) { player in
            player.life = value
        }
        store.log("\(store.playerName(playerID)) life set \(oldLife) -> \(value)")
        let delta = value - oldLife
        if delta > 0 {
            store.playFeedback(.lifeGain)
        } else if delta < 0 {
            store.playFeedback(abs(delta) >= 10 ? .heavyImpact : .lifeLoss)
        } else {
            store.playFeedback(.lightTap)
        }
        store.checkElimination(for: playerID)
    }

    func renamePlayer(_ playerID: PlayerID, to name: String) {
        store.updatePlayer(playerID) { player in
            player.name = name.isEmpty ? "Player \(player.seat)" : name
        }
        store.refreshCommanderDamageNames()
    }

    func toggleElimination(for playerID: PlayerID) {
        store.snapshotState()
        let previousClockOwnerID = store.state.priorityPlayerID ?? store.state.activePlayerID
        store.updatePlayer(playerID) { player in
            player.isEliminated.toggle()
        }

        let name = store.playerName(playerID)
        if let player = store.state.players.first(where: { $0.id == playerID }), player.isEliminated {
            store.log("\(name) eliminated")
            store.playFeedback(.error)
        } else {
            store.log("\(name) returned to game")
            store.playFeedback(.tap)
        }

        if store.state.priorityPlayerID == playerID,
            store.state.players.first(where: { $0.id == playerID })?.isEliminated == true
        {
            store.state.priorityPlayerID = nil
        }

        if store.state.activePlayerID == playerID, store.activePlayer?.isEliminated == true {
            let replacementID = store.nextAlivePlayerID(after: playerID) ?? store.state.players.first?.id
            if replacementID == nil {
                AppLogger.state.warning(
                    "Eliminating \(name, privacy: .public) left the game without a replacement active player."
                )
            }
            store.state.activePlayerID = replacementID
            store.state.turnStartedAt = store.now
        }

        if store.state.isGameStarted,
            let winnerID = GameOutcomeRules.winnerID(players: store.state.players)
        {
            let winnerName = store.playerName(winnerID)
            store.log("\(winnerName) wins the game!")
            store.state.gameClock.runningSince = nil
            store.state.chessClock.isRunning = false
            store.state.chessClock.runningSince = nil
            store.playFeedback(.victoryChord)
        }

        let currentClockOwnerID = store.state.priorityPlayerID ?? store.state.activePlayerID
        store.syncClockOwner(
            resetRunningSince: currentClockOwnerID != previousClockOwnerID,
            forceTimestampWhenOwnerExists: true
        )
        store.validateStateSnapshot(context: "toggle elimination")
    }

    func setCommanderNames(for playerID: PlayerID, primary: String, partner: String) {
        store.updatePlayer(playerID) { player in
            player.primaryCommanderName = primary
            player.partnerCommanderName = partner
        }
    }

    func setTheme(for playerID: PlayerID, theme: PlayerTheme) {
        let oldAssetID = store.state.players.first(where: { $0.id == playerID })?.theme.imageAssetID
        store.updatePlayer(playerID) { player in
            player.theme = theme
        }
        if oldAssetID != theme.imageAssetID {
            ThemeImageStore.shared.deleteImage(assetID: oldAssetID)
        }
    }

    func setMessages(for playerID: PlayerID, victory: String, defeat: String) {
        store.updatePlayer(playerID) { player in
            player.victoryMessage = victory
            player.defeatMessage = defeat
        }
    }

    func setCounter(for playerID: PlayerID, counterID: UUID, value: Int) {
        store.snapshotState()
        store.updatePlayer(playerID) { player in
            guard let index = player.counters.firstIndex(where: { $0.id == counterID }) else { return }
            player.counters[index].value = value
        }
        store.checkElimination(for: playerID)
    }

    func castCommander(for playerID: PlayerID) {
        store.updatePlayer(playerID) { player in
            if let index = player.counters.firstIndex(where: { $0.name == "Commander Tax" }) {
                player.counters[index].value += 2
            }
        }

        let tax =
            store.state.players
            .first(where: { $0.id == playerID })?
            .counters
            .first(where: { $0.name == "Commander Tax" })?
            .value ?? 0
        store.log("\(store.playerName(playerID)) cast commander (tax now \(tax))")
        store.playFeedback(.tap)
    }

    func addCustomCounter(for playerID: PlayerID, name: String) {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.updatePlayer(playerID) { player in
            player.counters.append(CounterValue(name: name, value: 0, isBuiltIn: false))
        }
    }

    func removeCounter(for playerID: PlayerID, counterID: UUID) {
        store.updatePlayer(playerID) { player in
            guard let index = player.counters.firstIndex(where: { $0.id == counterID }) else { return }
            if player.counters[index].isBuiltIn {
                player.counters[index].value = 0
            } else {
                player.counters.remove(at: index)
            }
        }
    }

    func setCommanderDamage(targetID: PlayerID, sourceID: PlayerID, slot: CommanderSlot, amount: Int) {
        guard let source = store.state.players.first(where: { $0.id == sourceID }) else { return }
        let oldAmount =
            store.state.players
            .first(where: { $0.id == targetID })?
            .incomingCommanderDamage
            .first(where: { $0.sourcePlayerID == sourceID && $0.slot == slot })?
            .amount ?? 0

        store.snapshotState()
        store.updatePlayer(targetID) { target in
            if let index = target.incomingCommanderDamage.firstIndex(where: {
                $0.sourcePlayerID == sourceID && $0.slot == slot
            }) {
                let oldAmount = target.incomingCommanderDamage[index].amount
                target.life -= amount - oldAmount
                target.incomingCommanderDamage[index].amount = amount
                target.incomingCommanderDamage[index].sourcePlayerName = source.name
            } else {
                target.life -= amount
                target.incomingCommanderDamage.append(
                    CommanderDamageEntry(
                        sourcePlayerID: sourceID,
                        sourcePlayerName: source.name,
                        slot: slot,
                        amount: amount
                    )
                )
            }
        }

        if amount > 0 {
            store.log(
                "\(store.playerName(targetID)) took \(amount) commander damage from \(source.name) (\(slot.title))"
            )
        }
        let delta = amount - oldAmount
        if delta > 0 {
            store.playFeedback(delta >= 10 ? .heavyImpact : .lifeLoss)
        } else if delta < 0 {
            store.playFeedback(.lifeGain)
        }
        store.checkElimination(for: targetID)
    }

    func resetCommanderDamage(for targetID: PlayerID) {
        store.snapshotState()
        store.updatePlayer(targetID) { target in
            let restoredLife = target.incomingCommanderDamage.reduce(0) { $0 + $1.amount }
            target.life += restoredLife
            target.incomingCommanderDamage.removeAll()
        }
        store.playFeedback(.lifeGain)
    }

    func setSoundEnabled(_ enabled: Bool) {
        store.state.settings.soundEnabled = enabled
        store.soundPlayer.isEnabled = enabled
    }

    func setMonarch(_ playerID: PlayerID?) {
        store.state.tokens.monarchID = store.state.tokens.monarchID == playerID ? nil : playerID
        store.playFeedback(.tap)
    }

    func setInitiative(_ playerID: PlayerID?) {
        store.state.tokens.initiativeID = store.state.tokens.initiativeID == playerID ? nil : playerID
        store.playFeedback(.tap)
    }

    func toggleDayNight() {
        switch store.state.tokens.dayNight {
        case .none:
            store.state.tokens.dayNight = .day
        case .day:
            store.state.tokens.dayNight = .night
        case .night:
            store.state.tokens.dayNight = .day
        }
        store.playFeedback(.tap)
    }

    func clearDayNight() {
        store.state.tokens.dayNight = .none
    }

    func setOrientationLock(_ lock: OrientationLock) {
        store.state.settings.orientationLock = lock
        GameStore.applyOrientationLock(lock)
    }
}
