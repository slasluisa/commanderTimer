import Foundation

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
        guard store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            let activePlayerID = store.state.chessClock.activePlayerID
        else {
            return
        }

        guard store.state.players.contains(where: { $0.id == activePlayerID }) else {
            AppLogger.state.warning("Chess clock is running for a player that no longer exists.")
            return
        }

        let remaining = remainingClock(for: activePlayerID, at: tick)
        if remaining <= 0 {
            handleClockTimeout(for: activePlayerID)
        } else if remaining <= 10 && Int(remaining) != Int(remaining + 1) {
            store.playFeedback(.warning)
        }
    }

    func elapsed(for stopwatch: StopwatchState, at date: Date) -> TimeInterval {
        if let runningSince = stopwatch.runningSince {
            return stopwatch.accumulated + date.timeIntervalSince(runningSince)
        }
        return stopwatch.accumulated
    }

    func applyElapsedTurnTime() {
        applyTurnMetrics()
        applyRunningChessClockElapsedTime()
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
            enableChessClock()
            return
        }

        if store.state.chessClock.isRunning {
            pauseChessClock()
        } else {
            resumeChessClock()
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

    private func handleClockTimeout(for playerID: PlayerID) {
        setBank(for: playerID, seconds: 0)
        if let player = store.state.players.first(where: { $0.id == playerID }), !player.isEliminated {
            store.toggleElimination(for: playerID)
            store.addToolHistory("\(player.name) timed out.")
        }
    }

    private func applyTurnMetrics() {
        let elapsed = store.currentTurnElapsed()
        if let currentPlayerID = store.state.activePlayerID,
            let metricIndex = store.state.turnMetrics.firstIndex(where: { $0.playerID == currentPlayerID })
        {
            store.state.turnMetrics[metricIndex].turnsTaken += 1
            store.state.turnMetrics[metricIndex].totalActiveSeconds += elapsed
        }
    }

    private func applyRunningChessClockElapsedTime() {
        if store.state.chessClock.isEnabled,
            store.state.chessClock.isRunning,
            let currentPlayerID = store.state.chessClock.activePlayerID
        {
            let remaining = remainingClock(for: currentPlayerID, at: store.now)
            setBank(for: currentPlayerID, seconds: remaining)
        }
    }

    private func enableChessClock() {
        store.mutateChessClock {
            $0.isEnabled = true
            $0.isRunning = true
            $0.activePlayerID = store.state.activePlayerID
            $0.runningSince = store.now
        }
        store.playFeedback(.tap)
    }

    private func pauseChessClock() {
        applyElapsedTurnTime()
        store.mutateChessClock {
            $0.isRunning = false
            $0.runningSince = nil
        }
    }

    private func resumeChessClock() {
        store.mutateChessClock {
            $0.isRunning = true
            $0.activePlayerID = store.state.activePlayerID
            $0.runningSince = store.now
        }
    }
}
