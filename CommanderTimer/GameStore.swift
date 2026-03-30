import Combine
import Foundation
import UIKit

@MainActor
final class GameStore: ObservableObject {
    @Published var state: AppState {
        didSet {
            persist()
        }
    }

    @Published var now = Date()
    @Published var rouletteHighlightID: UUID? = nil
    @Published var rouletteFinished = false
    @Published var canUndo = false

    private struct UndoSnapshot {
        let playerID: UUID
        let player: PlayerState
    }
    @Published var gameHistory: [CompletedGame] = []

    private var lastSnapshot: UndoSnapshot?
    private let storageKey = "CommanderTimer.appState"
    private let historyKey = "CommanderTimer.gameHistory"
    private var cancellables = Set<AnyCancellable>()

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(AppState.self, from: data) {
            state = decoded
        } else {
            state = AppState.fresh()
        }
        if let historyData = UserDefaults.standard.data(forKey: historyKey),
           let decoded = try? JSONDecoder().decode([CompletedGame].self, from: historyData) {
            gameHistory = decoded
        }
        SoundManager.shared.isEnabled = state.settings.soundEnabled
        Self.applyOrientationLock(state.settings.orientationLock)

        Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] value in
                self?.handleTick(value)
            }
            .store(in: &cancellables)
    }

    var activePlayer: PlayerState? {
        guard let activePlayerID = state.activePlayerID else { return nil }
        return state.players.first(where: { $0.id == activePlayerID })
    }

    func gameElapsed() -> TimeInterval {
        elapsed(for: state.gameClock)
    }

    func currentTurnElapsed() -> TimeInterval {
        now.timeIntervalSince(state.turnStartedAt)
    }

    func totalTurnTime(for playerID: UUID) -> TimeInterval {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.totalActiveSeconds ?? 0
    }

    func turnsTaken(for playerID: UUID) -> Int {
        state.turnMetrics.first(where: { $0.playerID == playerID })?.turnsTaken ?? 0
    }

    func remainingClock(for playerID: UUID) -> TimeInterval {
        let base = state.chessClock.banks.first(where: { $0.playerID == playerID })?.secondsRemaining ?? 0
        guard state.chessClock.isEnabled,
              state.chessClock.isRunning,
              state.chessClock.activePlayerID == playerID,
              let runningSince = state.chessClock.runningSince else {
            return max(0, base)
        }
        return max(0, base - now.timeIntervalSince(runningSince))
    }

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

    private func archiveCurrentGame() {
        let duration = gameElapsed()
        guard duration > 10 else { return } // Don't save trivially short games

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

    private func persistHistory() {
        if let encoded = try? JSONEncoder().encode(gameHistory) {
            UserDefaults.standard.set(encoded, forKey: historyKey)
        }
    }

    func runRoulette() {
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

        // Hide active player during roulette so "Start Game" button doesn't spoil the winner
        state.activePlayerID = nil

        // Build a sequence: cycle through players multiple times, ending on the winner
        // At least 2 full rotations + land on winner
        let fullRotations = 3
        let totalSteps = fullRotations * players.count + winnerIndex + 1
        var delays: [TimeInterval] = []
        var cumulative: TimeInterval = 0.3

        for step in 0..<totalSteps {
            delays.append(cumulative)
            // Ease-out: start fast, slow down toward the end
            let progress = Double(step) / Double(totalSteps)
            let interval = 0.06 + 0.28 * pow(progress, 2.2)
            cumulative += interval
        }

        for (step, delay) in delays.enumerated() {
            let playerIndex = step % players.count
            let pid = players[playerIndex].id
            let isLast = step == totalSteps - 1

            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.rouletteHighlightID = pid
                Haptics.tick()
                SoundManager.shared.play("tick")
                if isLast {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                        self?.state.activePlayerID = winnerID
                        self?.rouletteFinished = true
                        Haptics.success()
                        SoundManager.shared.play("chime")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                            self?.rouletteHighlightID = nil
                            self?.rouletteFinished = false
                        }
                    }
                }
            }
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

    private func checkElimination(for playerID: UUID) {
        guard let player = state.players.first(where: { $0.id == playerID }),
              !player.isEliminated else { return }

        var reason: String?

        // Zero life
        if state.settings.autoEliminateOnZeroLife && player.life <= 0 {
            reason = "\(player.name) eliminated (life ≤ 0)"
        }

        // Poison
        if reason == nil {
            let poison = player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
            if poison >= state.settings.poisonThreshold {
                reason = "\(player.name) eliminated (\(poison) poison)"
            }
        }

        // Commander damage from any single source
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

    private func snapshotPlayer(_ playerID: UUID) {
        guard let player = state.players.first(where: { $0.id == playerID }) else { return }
        lastSnapshot = UndoSnapshot(playerID: playerID, player: player)
        canUndo = true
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
        log("\(name) \(delta > 0 ? "+" : "")\(delta) → \(life)")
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
        log("\(playerName(playerID)) life set \(oldLife) → \(value)")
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
        updatePlayer(playerID) { player in
            player.theme = theme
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
        updatePlayer(targetID) { target in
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

    private static func applyOrientationLock(_ lock: OrientationLock) {
        switch lock {
        case .off:
            AppDelegate.orientationLock = .all
        case .portrait:
            AppDelegate.orientationLock = .portrait
        case .landscape:
            AppDelegate.orientationLock = .landscape
        }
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

    func highRoll() {
        var rolls: [(String, Int)] = []
        for player in state.players where !player.isEliminated {
            rolls.append((player.name, Int.random(in: 1...20)))
        }
        guard let winner = rolls.max(by: { $0.1 < $1.1 }) else { return }
        let description = rolls.map { "\($0.0) \($0.1)" }.joined(separator: " • ")
        addToolHistory("High roll: \(description). Winner: \(winner.0)")
        Haptics.medium()
        SoundManager.shared.play("roll")
    }

    func rollDice(sides: Int, quantity: Int) {
        let values = (0..<quantity).map { _ in Int.random(in: 1...sides) }
        addToolHistory("Rolled \(quantity)d\(sides): \(values.map(String.init).joined(separator: ", "))")
        Haptics.medium()
        SoundManager.shared.play("roll")
    }

    func flipCoin() {
        addToolHistory("Coin flip: \(Bool.random() ? "Heads" : "Tails")")
        Haptics.medium()
        SoundManager.shared.play("tap")
    }

    func updateModeDeck(_ kind: ModeKind, cards: [ModeCard]) {
        var deck = deck(for: kind)
        deck.cards = cards.shuffled()
        deck.discard = []
        deck.currentCard = nil
        deck.isEnabled = true
        setDeck(deck, for: kind)
    }

    func toggleMode(_ kind: ModeKind) {
        var deck = deck(for: kind)
        deck.isEnabled.toggle()
        setDeck(deck, for: kind)
    }

    func drawModeCard(_ kind: ModeKind) {
        var deck = deck(for: kind)
        if deck.cards.isEmpty {
            deck.cards = deck.discard.shuffled()
            deck.discard = []
        }
        if let currentCard = deck.currentCard {
            deck.discard.append(currentCard)
        }
        deck.currentCard = deck.cards.isEmpty ? nil : deck.cards.removeFirst()
        setDeck(deck, for: kind)
    }

    func reshuffleMode(_ kind: ModeKind) {
        var deck = deck(for: kind)
        if let currentCard = deck.currentCard {
            deck.discard.append(currentCard)
            deck.currentCard = nil
        }
        deck.cards.append(contentsOf: deck.discard)
        deck.cards.shuffle()
        deck.discard = []
        setDeck(deck, for: kind)
    }

    func replaceBountyDeck(with cards: [ModeCard]) {
        updateModeDeck(.bounty, cards: cards)
    }

    private func handleTick(_ tick: Date) {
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
                // Tick warning every second in last 10 seconds
                Haptics.warning()
                SoundManager.shared.play("warning")
            }
        }
    }

    private func persist() {
        if let encoded = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    private func elapsed(for stopwatch: StopwatchState) -> TimeInterval {
        if let runningSince = stopwatch.runningSince {
            return stopwatch.accumulated + now.timeIntervalSince(runningSince)
        }
        return stopwatch.accumulated
    }

    private func applyElapsedTurnTime() {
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

    private func setBank(for playerID: UUID, seconds: TimeInterval) {
        if let index = state.chessClock.banks.firstIndex(where: { $0.playerID == playerID }) {
            state.chessClock.banks[index].secondsRemaining = max(0, seconds)
        }
        state.chessClock.runningSince = now
    }

    private func nextAlivePlayerID(after currentID: UUID) -> UUID? {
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

    private func updatePlayer(_ playerID: UUID, mutate: (inout PlayerState) -> Void) {
        guard let index = state.players.firstIndex(where: { $0.id == playerID }) else { return }
        mutate(&state.players[index])
    }

    private func reseatPlayers() {
        for index in state.players.indices {
            state.players[index].seat = index + 1
            if state.players[index].name.hasPrefix("Player ") {
                state.players[index].name = "Player \(index + 1)"
            }
        }
    }

    private func syncAncillaryState() {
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

    private func refreshCommanderDamageNames() {
        let names = Dictionary(uniqueKeysWithValues: state.players.map { ($0.id, $0.name) })
        for playerIndex in state.players.indices {
            for damageIndex in state.players[playerIndex].incomingCommanderDamage.indices {
                let sourceID = state.players[playerIndex].incomingCommanderDamage[damageIndex].sourcePlayerID
                state.players[playerIndex].incomingCommanderDamage[damageIndex].sourcePlayerName = names[sourceID] ?? "Unknown"
            }
        }
    }

    private func addToolHistory(_ message: String) {
        state.toolHistory.insert(ToolHistoryEntry(message: message), at: 0)
        state.toolHistory = Array(state.toolHistory.prefix(25))
    }

    private func log(_ message: String) {
        state.gameLog.insert(GameLogEntry(message: message, turnNumber: state.turnNumber), at: 0)
        state.gameLog = Array(state.gameLog.prefix(200))
    }

    private func playerName(_ id: UUID) -> String {
        state.players.first(where: { $0.id == id })?.name ?? "Unknown"
    }

    private func deck(for kind: ModeKind) -> ModeDeck {
        switch kind {
        case .planechase:
            return state.modes.planechase
        case .archenemy:
            return state.modes.archenemy
        case .bounty:
            return state.modes.bounty
        }
    }

    private func setDeck(_ deck: ModeDeck, for kind: ModeKind) {
        switch kind {
        case .planechase:
            state.modes.planechase = deck
        case .archenemy:
            state.modes.archenemy = deck
        case .bounty:
            state.modes.bounty = deck
        }
    }
}
