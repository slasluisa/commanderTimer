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
