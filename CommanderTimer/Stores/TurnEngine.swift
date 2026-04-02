import Foundation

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

    func resetGame(playerCount: Int? = nil, ghostSeatIndex: Int? = nil) {
        store.cancelRoulette()
        if store.state.isGameStarted {
            store.archiveCurrentGame()
        }

        DiagnosticsCenter.shared.recordAnalytics("game_reset", metadata: ["players": "\(store.state.players.count)"])
        var settings = store.state.settings
        if let playerCount {
            settings.defaultPlayerCount = min(10, max(2, playerCount))
        }
        store.state = AppState.fresh(settings: settings, ghostSeatIndex: ghostSeatIndex) { players in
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
        let generation = UUID()
        store.rouletteGeneration = generation
        store.state.activePlayerID = nil

        scheduleRoulette(for: players, winnerID: winnerID, generation: generation)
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

    func takePriority(playerID: PlayerID) {
        guard store.state.isGameStarted,
              store.state.priorityPlayerID == nil,
              store.state.activePlayerID != playerID
        else { return }

        store.applyElapsedTurnTime()
        store.state.priorityPlayerID = playerID
        store.state.chessClock.activePlayerID = playerID
        store.state.chessClock.runningSince =
            store.state.chessClock.isEnabled && store.state.chessClock.isRunning ? store.now : nil
        store.log("\(store.playerName(playerID)) takes priority")
        store.playFeedback(.tap)
    }

    func releasePriority() {
        guard store.state.priorityPlayerID != nil else { return }

        store.applyElapsedTurnTime()
        store.state.priorityPlayerID = nil
        if let activeID = store.state.activePlayerID {
            store.state.chessClock.activePlayerID = activeID
            store.state.chessClock.runningSince =
                store.state.chessClock.isEnabled && store.state.chessClock.isRunning ? store.now : nil
        }
        store.log("Priority released")
        store.playFeedback(.tap)
    }

    func advanceTurn() {
        guard store.state.isGameStarted else { return }
        if store.state.priorityPlayerID != nil {
            releasePriority()
        }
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

    private func scheduleRoulette(for players: [PlayerState], winnerID: PlayerID, generation: UUID) {
        let winnerIndex = players.firstIndex(where: { $0.id == winnerID }) ?? 0
        let delays = rouletteDelays(playerCount: players.count, winnerIndex: winnerIndex)

        for (step, delay) in delays.enumerated() {
            let playerID = players[step % players.count].id
            let isLast = step == delays.count - 1
            scheduleRouletteStep(
                playerID: playerID,
                winnerID: winnerID,
                generation: generation,
                delay: delay,
                isLast: isLast
            )
        }
    }

    private func rouletteDelays(playerCount: Int, winnerIndex: Int) -> [TimeInterval] {
        let totalSteps = 3 * playerCount + winnerIndex + 1
        var delays: [TimeInterval] = []
        var cumulative: TimeInterval = 0.3

        for step in 0..<totalSteps {
            delays.append(cumulative)
            let progress = Double(step) / Double(totalSteps)
            cumulative += 0.06 + 0.28 * pow(progress, 2.2)
        }

        return delays
    }

    private func scheduleRouletteStep(
        playerID: PlayerID,
        winnerID: PlayerID,
        generation: UUID,
        delay: TimeInterval,
        isLast: Bool
    ) {
        let stepWorkItem = DispatchWorkItem { [weak store = store] in
            guard let store, store.rouletteGeneration == generation else { return }
            store.rouletteHighlightID = playerID
            store.playFeedback(.tick)

            guard isLast else { return }
            self.scheduleRouletteWinner(winnerID: winnerID, generation: generation)
        }

        store.rouletteWorkItems.append(stepWorkItem)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: stepWorkItem)
    }

    private func scheduleRouletteWinner(winnerID: PlayerID, generation: UUID) {
        let winnerWorkItem = DispatchWorkItem { [weak store = store] in
            guard let store, store.rouletteGeneration == generation else { return }
            store.state.activePlayerID = winnerID
            store.rouletteFinished = true
            store.playFeedback(.success)
            self.scheduleRouletteCleanup(generation: generation)
        }

        store.rouletteWorkItems.append(winnerWorkItem)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: winnerWorkItem)
    }

    private func scheduleRouletteCleanup(generation: UUID) {
        let cleanupWorkItem = DispatchWorkItem { [weak store = store] in
            guard let store, store.rouletteGeneration == generation else { return }
            store.rouletteHighlightID = nil
            store.rouletteFinished = false
        }

        store.rouletteWorkItems.append(cleanupWorkItem)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: cleanupWorkItem)
    }
}
