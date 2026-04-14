import Foundation

// MARK: - GameStore Gameplay

@MainActor
extension GameStore {
    func startGame() {
        turnEngine.startGame()
    }

    func resetGame(playerCount: Int? = nil, ghostSeatIndex: Int? = nil) {
        turnEngine.resetGame(playerCount: playerCount, ghostSeatIndex: ghostSeatIndex)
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

    func takePriority(playerID: PlayerID) {
        turnEngine.takePriority(playerID: playerID)
    }

    func releasePriority() {
        turnEngine.releasePriority()
    }
}
