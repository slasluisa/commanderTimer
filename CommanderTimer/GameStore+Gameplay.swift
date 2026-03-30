import Foundation
import UIKit

@MainActor
extension GameStore {
    func startGame() {
        guard !state.isGameStarted else { return }
        state.isGameStarted = true
        state.turnStartedAt = now
        state.gameClock.runningSince = now
        state.chessClock.isRunning = true
        state.chessClock.activePlayerID = state.activePlayerID
        state.chessClock.runningSince = now
        log("Game started")
        Haptics.success()
        SoundManager.shared.play("chime")
    }

    func resetGame() {
        cancelRoulette()
        if state.isGameStarted {
            archiveCurrentGame()
        }
        let settings = state.settings
        state = AppState.fresh(settings: settings)
        lastSnapshot = nil
        canUndo = false
        Haptics.heavy()
        SoundManager.shared.play("thud")
        runRoulette()
    }

    func runRoulette() {
        cancelRoulette()
        rouletteFinished = false
        rouletteHighlightID = nil
        let players = state.players
        guard players.count >= 2 else {
            rouletteHighlightID = players.first?.id
            rouletteFinished = true
            return
        }

        let winnerID = state.activePlayerID ?? players.randomElement()!.id
        let winnerIndex = players.firstIndex(where: { $0.id == winnerID }) ?? 0
        let generation = UUID()
        rouletteGeneration = generation

        state.activePlayerID = nil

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
            let pid = players[playerIndex].id
            let isLast = step == totalSteps - 1

            let stepWorkItem = DispatchWorkItem { [weak self] in
                guard let self, self.rouletteGeneration == generation else { return }
                self.rouletteHighlightID = pid
                Haptics.tick()
                SoundManager.shared.play("tick")

                guard isLast else { return }
                let winnerWorkItem = DispatchWorkItem { [weak self] in
                    guard let self, self.rouletteGeneration == generation else { return }
                    self.state.activePlayerID = winnerID
                    self.rouletteFinished = true
                    Haptics.success()
                    SoundManager.shared.play("chime")

                    let cleanupWorkItem = DispatchWorkItem { [weak self] in
                        guard let self, self.rouletteGeneration == generation else { return }
                        self.rouletteHighlightID = nil
                        self.rouletteFinished = false
                    }
                    self.rouletteWorkItems.append(cleanupWorkItem)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: cleanupWorkItem)
                }
                self.rouletteWorkItems.append(winnerWorkItem)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: winnerWorkItem)
            }

            rouletteWorkItems.append(stepWorkItem)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: stepWorkItem)
        }
    }

    func undo() {
        guard let snapshot = lastSnapshot,
              let index = state.players.firstIndex(where: { $0.id == snapshot.playerID }) else { return }
        state.players[index] = snapshot.player
        lastSnapshot = nil
        canUndo = false
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func setStartingLife(_ life: Int) {
        state.settings.startingLife = life
    }

    func setPlayerCount(_ newCount: Int) {
        let clamped = min(10, max(2, newCount))
        if clamped == state.players.count { return }

        if clamped > state.players.count {
            let extra = (state.players.count..<clamped).map { PlayerState.fresh(index: $0, startingLife: state.settings.startingLife) }
            state.players.append(contentsOf: extra)
        } else {
            let removedIDs = Set(state.players.suffix(from: clamped).map(\.id))
            state.players = Array(state.players.prefix(clamped))
            state.turnMetrics.removeAll { removedIDs.contains($0.playerID) }
            state.chessClock.banks.removeAll { removedIDs.contains($0.playerID) }
            if let activePlayerID = state.activePlayerID, removedIDs.contains(activePlayerID) {
                state.activePlayerID = state.players.first?.id
                state.turnStartedAt = now
                state.chessClock.activePlayerID = state.activePlayerID
                state.chessClock.runningSince = now
            }
        }

        reseatPlayers()
        syncAncillaryState()
    }

    func adjustLife(for playerID: UUID, by delta: Int) {
        snapshotPlayer(playerID)
        updatePlayer(playerID) { player in
            player.life += delta
        }
        let name = playerName(playerID)
        let life = state.players.first(where: { $0.id == playerID })?.life ?? 0
        log("\(name) \(delta > 0 ? "+" : "")\(delta) -> \(life)")
        if abs(delta) >= 10 {
            Haptics.medium()
            SoundManager.shared.play("thud")
        } else {
            Haptics.light()
            SoundManager.shared.play("tap")
        }
        checkElimination(for: playerID)
    }

    func setLife(for playerID: UUID, to value: Int) {
        snapshotPlayer(playerID)
        let oldLife = state.players.first(where: { $0.id == playerID })?.life ?? 0
        updatePlayer(playerID) { player in
            player.life = value
        }
        log("\(playerName(playerID)) life set \(oldLife) -> \(value)")
        Haptics.medium()
        SoundManager.shared.play("thud")
        checkElimination(for: playerID)
    }

    func renamePlayer(_ playerID: UUID, to name: String) {
        updatePlayer(playerID) { player in
            player.name = name.isEmpty ? "Player \(player.seat)" : name
        }
        refreshCommanderDamageNames()
    }

    func toggleElimination(for playerID: UUID) {
        updatePlayer(playerID) { player in
            player.isEliminated.toggle()
        }
        let name = playerName(playerID)
        if let player = state.players.first(where: { $0.id == playerID }), player.isEliminated {
            log("\(name) eliminated")
            Haptics.error()
            SoundManager.shared.play("alert")
        } else {
            log("\(name) returned to game")
            Haptics.medium()
        }
        if state.activePlayerID == playerID, activePlayer?.isEliminated == true {
            state.activePlayerID = nextAlivePlayerID(after: playerID) ?? state.players.first?.id
            state.turnStartedAt = now
            state.chessClock.activePlayerID = state.activePlayerID
            state.chessClock.runningSince = now
        }
    }

    func setCommanderNames(for playerID: UUID, primary: String, partner: String) {
        updatePlayer(playerID) { player in
            player.primaryCommanderName = primary
            player.partnerCommanderName = partner
        }
    }

    func setTheme(for playerID: UUID, theme: PlayerTheme) {
        let oldAssetID = state.players.first(where: { $0.id == playerID })?.theme.imageAssetID
        updatePlayer(playerID) { player in
            player.theme = theme
        }
        if oldAssetID != theme.imageAssetID {
            ThemeImageStore.shared.deleteImage(assetID: oldAssetID)
        }
    }

    func setMessages(for playerID: UUID, victory: String, defeat: String) {
        updatePlayer(playerID) { player in
            player.victoryMessage = victory
            player.defeatMessage = defeat
        }
    }

    func setCounter(for playerID: UUID, counterID: UUID, value: Int) {
        snapshotPlayer(playerID)
        updatePlayer(playerID) { player in
            guard let index = player.counters.firstIndex(where: { $0.id == counterID }) else { return }
            player.counters[index].value = value
        }
        checkElimination(for: playerID)
    }

    func castCommander(for playerID: UUID) {
        updatePlayer(playerID) { player in
            if let index = player.counters.firstIndex(where: { $0.name == "Commander Tax" }) {
                player.counters[index].value += 2
            }
        }
        log("\(playerName(playerID)) cast commander (tax now \(state.players.first(where: { $0.id == playerID })?.counters.first(where: { $0.name == "Commander Tax" })?.value ?? 0))")
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func addCustomCounter(for playerID: UUID, name: String) {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        updatePlayer(playerID) { player in
            player.counters.append(CounterValue(name: name, value: 0, isBuiltIn: false))
        }
    }

    func removeCounter(for playerID: UUID, counterID: UUID) {
        updatePlayer(playerID) { player in
            guard let index = player.counters.firstIndex(where: { $0.id == counterID }) else { return }
            if player.counters[index].isBuiltIn {
                player.counters[index].value = 0
            } else {
                player.counters.remove(at: index)
            }
        }
    }

    func setCommanderDamage(targetID: UUID, sourceID: UUID, slot: CommanderSlot, amount: Int) {
        guard let source = state.players.first(where: { $0.id == sourceID }) else { return }
        snapshotPlayer(targetID)
        updatePlayer(targetID) { target in
            if let index = target.incomingCommanderDamage.firstIndex(where: { $0.sourcePlayerID == sourceID && $0.slot == slot }) {
                let oldAmount = target.incomingCommanderDamage[index].amount
                let delta = amount - oldAmount
                target.life -= delta
                target.incomingCommanderDamage[index].amount = amount
                target.incomingCommanderDamage[index].sourcePlayerName = source.name
            } else {
                target.life -= amount
                target.incomingCommanderDamage.append(CommanderDamageEntry(sourcePlayerID: sourceID, sourcePlayerName: source.name, slot: slot, amount: amount))
            }
        }
        if amount > 0 {
            log("\(playerName(targetID)) took \(amount) commander damage from \(source.name) (\(slot.title))")
        }
        checkElimination(for: targetID)
    }

    func resetCommanderDamage(for targetID: UUID) {
        snapshotPlayer(targetID)
        updatePlayer(targetID) { target in
            let restoredLife = target.incomingCommanderDamage.reduce(0) { $0 + $1.amount }
            target.life += restoredLife
            target.incomingCommanderDamage.removeAll()
        }
    }

    func toggleGameClock() {
        if state.gameClock.runningSince == nil {
            state.gameClock.runningSince = now
        } else {
            state.gameClock.accumulated = gameElapsed()
            state.gameClock.runningSince = nil
        }
    }

    func toggleChessClock() {
        guard state.chessClock.isEnabled else {
            state.chessClock.isEnabled = true
            state.chessClock.isRunning = true
            state.chessClock.activePlayerID = state.activePlayerID
            state.chessClock.runningSince = now
            return
        }

        if state.chessClock.isRunning {
            applyElapsedTurnTime()
            state.chessClock.isRunning = false
            state.chessClock.runningSince = nil
        } else {
            state.chessClock.isRunning = true
            state.chessClock.activePlayerID = state.activePlayerID
            state.chessClock.runningSince = now
        }
    }

    func setSoundEnabled(_ enabled: Bool) {
        state.settings.soundEnabled = enabled
        SoundManager.shared.isEnabled = enabled
    }

    func setMonarch(_ playerID: UUID?) {
        state.tokens.monarchID = state.tokens.monarchID == playerID ? nil : playerID
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func setInitiative(_ playerID: UUID?) {
        state.tokens.initiativeID = state.tokens.initiativeID == playerID ? nil : playerID
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func toggleDayNight() {
        switch state.tokens.dayNight {
        case .none: state.tokens.dayNight = .day
        case .day: state.tokens.dayNight = .night
        case .night: state.tokens.dayNight = .day
        }
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func clearDayNight() {
        state.tokens.dayNight = .none
    }

    func setOrientationLock(_ lock: OrientationLock) {
        state.settings.orientationLock = lock
        Self.applyOrientationLock(lock)
    }

    func setChessMinutes(_ minutes: Double) {
        let clamped = min(90, max(1, minutes))
        state.settings.defaultChessMinutes = clamped
        state.chessClock.minutesPerPlayer = clamped
        state.chessClock.banks = state.players.map { player in
            let current = remainingClock(for: player.id)
            return PlayerBank(playerID: player.id, secondsRemaining: min(clamped * 60, current))
        }
    }

    func advanceTurn() {
        guard state.isGameStarted else { return }
        applyElapsedTurnTime()
        guard let currentID = state.activePlayerID,
              let next = nextAlivePlayerID(after: currentID) else {
            return
        }
        state.activePlayerID = next
        state.turnNumber += 1
        state.turnStartedAt = now
        state.chessClock.activePlayerID = next
        state.chessClock.runningSince = state.chessClock.isEnabled && state.chessClock.isRunning ? now : nil
        log("Turn passed to \(playerName(next))")
        Haptics.medium()
        SoundManager.shared.play("tap")
    }
}
