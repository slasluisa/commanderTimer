import Foundation
import UIKit

// MARK: - GameStore Gameplay

@MainActor
extension GameStore {
    func startGame() {
        turnEngine.startGame()
    }

    func resetGame() {
        turnEngine.resetGame()
    }

    func runRoulette() {
        turnEngine.runRoulette()
    }

    func undo() {
        turnEngine.undo()
    }

    func setStartingLife(_ life: Int) {
        playerStore.setStartingLife(life)
    }

    func setPlayerCount(_ newCount: Int) {
        playerStore.setPlayerCount(newCount)
    }

    func adjustLife(for playerID: PlayerID, by delta: Int) {
        playerStore.adjustLife(for: playerID, by: delta)
    }

    func setLife(for playerID: PlayerID, to value: Int) {
        playerStore.setLife(for: playerID, to: value)
    }

    func renamePlayer(_ playerID: PlayerID, to name: String) {
        playerStore.renamePlayer(playerID, to: name)
    }

    func toggleElimination(for playerID: PlayerID) {
        playerStore.toggleElimination(for: playerID)
    }

    func setCommanderNames(for playerID: PlayerID, primary: String, partner: String) {
        playerStore.setCommanderNames(for: playerID, primary: primary, partner: partner)
    }

    func setTheme(for playerID: PlayerID, theme: PlayerTheme) {
        playerStore.setTheme(for: playerID, theme: theme)
    }

    func setMessages(for playerID: PlayerID, victory: String, defeat: String) {
        playerStore.setMessages(for: playerID, victory: victory, defeat: defeat)
    }

    func setCounter(for playerID: PlayerID, counterID: UUID, value: Int) {
        playerStore.setCounter(for: playerID, counterID: counterID, value: value)
    }

    func castCommander(for playerID: PlayerID) {
        playerStore.castCommander(for: playerID)
    }

    func addCustomCounter(for playerID: PlayerID, name: String) {
        playerStore.addCustomCounter(for: playerID, name: name)
    }

    func removeCounter(for playerID: PlayerID, counterID: UUID) {
        playerStore.removeCounter(for: playerID, counterID: counterID)
    }

    func setCommanderDamage(targetID: PlayerID, sourceID: PlayerID, slot: CommanderSlot, amount: Int) {
        playerStore.setCommanderDamage(targetID: targetID, sourceID: sourceID, slot: slot, amount: amount)
    }

    func resetCommanderDamage(for targetID: PlayerID) {
        playerStore.resetCommanderDamage(for: targetID)
    }

    func toggleGameClock() {
        clockController.toggleGameClock()
    }

    func toggleChessClock() {
        clockController.toggleChessClock()
    }

    func setSoundEnabled(_ enabled: Bool) {
        playerStore.setSoundEnabled(enabled)
    }

    func setMonarch(_ playerID: PlayerID?) {
        playerStore.setMonarch(playerID)
    }

    func setInitiative(_ playerID: PlayerID?) {
        playerStore.setInitiative(playerID)
    }

    func toggleDayNight() {
        playerStore.toggleDayNight()
    }

    func clearDayNight() {
        playerStore.clearDayNight()
    }

    func setOrientationLock(_ lock: OrientationLock) {
        playerStore.setOrientationLock(lock)
    }

    func setChessMinutes(_ minutes: Double) {
        clockController.setChessMinutes(minutes)
    }

    func advanceTurn() {
        turnEngine.advanceTurn()
    }
}

@MainActor
final class TurnEngine {
    unowned let store: GameStore

    init(store: GameStore) {
        self.store = store
    }

    func currentTurnElapsed(at date: Date) -> TimeInterval {
        date.timeIntervalSince(store.state.turnStartedAt)
    }

    func startGame() {
        guard !store.state.isGameStarted else { return }
        if store.state.activePlayerID == nil {
            AppLogger.state.warning("Starting a game without an active player selection.")
        }
        DiagnosticsCenter.shared.recordAnalytics("game_started", metadata: ["players": "\(store.state.players.count)"])
        store.state.isGameStarted = true
        store.state.turnStartedAt = store.now
        store.state.gameClock.runningSince = store.now
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = store.state.activePlayerID
        store.state.chessClock.runningSince = store.now
        store.log("Game started")
        store.playFeedback(.success)
    }

    func resetGame() {
        store.cancelRoulette()
        if store.state.isGameStarted {
            store.archiveCurrentGame()
        }
        DiagnosticsCenter.shared.recordAnalytics("game_reset", metadata: ["players": "\(store.state.players.count)"])
        let settings = store.state.settings
        store.state = AppState.fresh(settings: settings) { players in
            store.randomizer.element(from: players)?.id
        }
        store.validateStateSnapshot(context: "replace state")
        store.lastSnapshot = nil
        store.canUndo = false
        store.playFeedback(.impact)
        runRoulette()
    }

    func runRoulette() {
        store.cancelRoulette()
        store.rouletteFinished = false
        store.rouletteHighlightID = nil
        let players = store.state.players
        guard players.count >= 2 else {
            store.rouletteHighlightID = players.first?.id
            store.rouletteFinished = true
            return
        }

        let winnerID = store.state.activePlayerID ?? store.randomizer.element(from: players)!.id
        let winnerIndex = players.firstIndex(where: { $0.id == winnerID }) ?? 0
        let generation = UUID()
        store.rouletteGeneration = generation

        store.state.activePlayerID = nil

        let fullRotations = 3
        let totalSteps = fullRotations * players.count + winnerIndex + 1
        var delays: [TimeInterval] = []
        var cumulative: TimeInterval = 0.3

        for step in 0..<totalSteps {
            delays.append(cumulative)
            let progress = Double(step) / Double(totalSteps)
            let interval = 0.06 + 0.28 * pow(progress, 2.2)
            cumulative += interval
        }

        for (step, delay) in delays.enumerated() {
            let playerIndex = step % players.count
            let playerID = players[playerIndex].id
            let isLast = step == totalSteps - 1

            let stepWorkItem = DispatchWorkItem { [weak store = store] in
                guard let store, store.rouletteGeneration == generation else { return }
                store.rouletteHighlightID = playerID
                store.playFeedback(.tick)

                guard isLast else { return }
                let winnerWorkItem = DispatchWorkItem { [weak store = store] in
                    guard let store, store.rouletteGeneration == generation else { return }
                    store.state.activePlayerID = winnerID
                    store.rouletteFinished = true
                    store.playFeedback(.success)

                    let cleanupWorkItem = DispatchWorkItem { [weak store = store] in
                        guard let store, store.rouletteGeneration == generation else { return }
                        store.rouletteHighlightID = nil
                        store.rouletteFinished = false
                    }
                    store.rouletteWorkItems.append(cleanupWorkItem)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: cleanupWorkItem)
                }
                store.rouletteWorkItems.append(winnerWorkItem)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: winnerWorkItem)
            }

            store.rouletteWorkItems.append(stepWorkItem)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: stepWorkItem)
        }
    }

    func undo() {
        guard let snapshot = store.lastSnapshot,
            let index = store.state.players.firstIndex(where: { $0.id == snapshot.playerID })
        else { return }
        var players = store.state.players
        players[index] = snapshot.player
        store.state.players = players
        store.lastSnapshot = nil
        store.canUndo = false
        store.playFeedback(.tap)
    }

    func advanceTurn() {
        guard store.state.isGameStarted else { return }
        store.applyElapsedTurnTime()
        guard let currentID = store.state.activePlayerID else {
            AppLogger.state.warning(
                "Attempted to advance turn without an active player on turn \(self.store.state.turnNumber, privacy: .public)."
            )
            return
        }
        guard let next = store.nextAlivePlayerID(after: currentID) else {
            AppLogger.state.warning(
                "Attempted to advance turn from \(self.store.playerName(currentID), privacy: .public), but no eligible next player was found."
            )
            return
        }
        store.state.activePlayerID = next
        store.state.turnNumber += 1
        store.state.turnStartedAt = store.now
        store.state.chessClock.activePlayerID = next
        store.state.chessClock.runningSince =
            store.state.chessClock.isEnabled && store.state.chessClock.isRunning ? store.now : nil
        store.log("Turn passed to \(store.playerName(next))")
        store.playFeedback(.tap)
        store.validateStateSnapshot(context: "advance turn")
    }
}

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
        let clamped = min(10, max(2, newCount))
        if clamped == store.state.players.count { return }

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
            if let activePlayerID = store.state.activePlayerID, removedIDs.contains(activePlayerID) {
                store.state.activePlayerID = store.state.players.first?.id
                store.state.turnStartedAt = store.now
                store.state.chessClock.activePlayerID = store.state.activePlayerID
                store.state.chessClock.runningSince = store.now
            }
        }

        store.reseatPlayers()
        store.syncAncillaryState()
        store.validateStateSnapshot(context: "set player count")
    }

    func adjustLife(for playerID: PlayerID, by delta: Int) {
        store.snapshotPlayer(playerID)
        store.updatePlayer(playerID) { player in
            player.life += delta
        }
        let name = store.playerName(playerID)
        let life = store.state.players.first(where: { $0.id == playerID })?.life ?? 0
        store.log("\(name) \(delta > 0 ? "+" : "")\(delta) -> \(life)")
        if abs(delta) >= 10 {
            store.playFeedback(.impact)
        } else {
            store.playFeedback(.lightTap)
        }
        store.checkElimination(for: playerID)
    }

    func setLife(for playerID: PlayerID, to value: Int) {
        store.snapshotPlayer(playerID)
        let oldLife = store.state.players.first(where: { $0.id == playerID })?.life ?? 0
        store.updatePlayer(playerID) { player in
            player.life = value
        }
        store.log("\(store.playerName(playerID)) life set \(oldLife) -> \(value)")
        store.playFeedback(.impact)
        store.checkElimination(for: playerID)
    }

    func renamePlayer(_ playerID: PlayerID, to name: String) {
        store.updatePlayer(playerID) { player in
            player.name = name.isEmpty ? "Player \(player.seat)" : name
        }
        store.refreshCommanderDamageNames()
    }

    func toggleElimination(for playerID: PlayerID) {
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
        if store.state.activePlayerID == playerID, store.activePlayer?.isEliminated == true {
            let replacementID = store.nextAlivePlayerID(after: playerID) ?? store.state.players.first?.id
            if replacementID == nil {
                AppLogger.state.warning(
                    "Eliminating \(name, privacy: .public) left the game without a replacement active player.")
            }
            store.state.activePlayerID = replacementID
            store.state.turnStartedAt = store.now
            store.state.chessClock.activePlayerID = store.state.activePlayerID
            store.state.chessClock.runningSince = store.now
        }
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
        store.snapshotPlayer(playerID)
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
        store.log(
            "\(store.playerName(playerID)) cast commander (tax now \(store.state.players.first(where: { $0.id == playerID })?.counters.first(where: { $0.name == "Commander Tax" })?.value ?? 0))"
        )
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
        store.snapshotPlayer(targetID)
        store.updatePlayer(targetID) { target in
            if let index = target.incomingCommanderDamage.firstIndex(where: {
                $0.sourcePlayerID == sourceID && $0.slot == slot
            }) {
                let oldAmount = target.incomingCommanderDamage[index].amount
                let delta = amount - oldAmount
                target.life -= delta
                target.incomingCommanderDamage[index].amount = amount
                target.incomingCommanderDamage[index].sourcePlayerName = source.name
            } else {
                target.life -= amount
                target.incomingCommanderDamage.append(
                    CommanderDamageEntry(
                        sourcePlayerID: sourceID, sourcePlayerName: source.name, slot: slot, amount: amount))
            }
        }
        if amount > 0 {
            store.log(
                "\(store.playerName(targetID)) took \(amount) commander damage from \(source.name) (\(slot.title))")
        }
        store.checkElimination(for: targetID)
    }

    func resetCommanderDamage(for targetID: PlayerID) {
        store.snapshotPlayer(targetID)
        store.updatePlayer(targetID) { target in
            let restoredLife = target.incomingCommanderDamage.reduce(0) { $0 + $1.amount }
            target.life += restoredLife
            target.incomingCommanderDamage.removeAll()
        }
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

// MARK: - Gameplay Internals

@MainActor
private extension GameStore {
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
