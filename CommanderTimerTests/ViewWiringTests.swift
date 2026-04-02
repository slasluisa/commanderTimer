@preconcurrency import ViewInspector
import XCTest

@testable import CommanderTimer

// MARK: - Inspectable conformances

extension GameCenterView: @retroactive Inspectable {}
extension CommandCenterTokenAssignmentSection: @retroactive Inspectable {}

// MARK: - View Wiring Tests

@MainActor
final class ViewWiringTests: GameStoreTestBase {

    private func makeClockTicker() -> ClockTicker {
        ClockTicker(startImmediately: false, initialDate: Date(timeIntervalSinceReferenceDate: 0))
    }

    private func hostGameCenter(
        store: GameStore,
        onEditPlayer: @escaping (PlayerState) -> Void = { _ in }
    ) throws -> InspectableView<ViewType.View<GameCenterView>> {
        let ticker = makeClockTicker()
        let view = GameCenterView(onEditPlayer: onEditPlayer)
            .environmentObject(store)
            .environmentObject(ticker)
        ViewHosting.host(view: view)
        return try view.inspect().view(GameCenterView.self)
    }

    override func tearDown() {
        ViewHosting.expel()
        super.tearDown()
    }

    // MARK: - Token wiring

    func testMonarchButtonCallsSetMonarch() throws {
        let store = try makeStore()
        let player2ID = store.state.players[1].id

        let sut = try hostGameCenter(store: store)
        let button = try sut.find(viewWithAccessibilityIdentifier: "token-monarch-player-2").button()
        try button.tap()

        XCTAssertEqual(store.state.tokens.monarchID, player2ID)
    }

    func testInitiativeButtonCallsSetInitiative() throws {
        let store = try makeStore()
        let player3ID = store.state.players[2].id

        let sut = try hostGameCenter(store: store)
        let button = try sut.find(viewWithAccessibilityIdentifier: "token-initiative-player-3").button()
        try button.tap()

        XCTAssertEqual(store.state.tokens.initiativeID, player3ID)
    }

    func testDayNightToggleCallsToggleDayNight() throws {
        let store = try makeStore()

        let sut = try hostGameCenter(store: store)
        let button = try sut.find(viewWithAccessibilityIdentifier: "token-day-night-toggle").button()
        try button.tap()

        XCTAssertEqual(store.state.tokens.dayNight, .day)
    }

    // MARK: - Clock toggle wiring

    func testClockToggleCallsToggleChessClock() throws {
        let store = try makeStore()
        store.state.activePlayerID = store.state.players[0].id
        store.state.chessClock.isEnabled = true
        store.state.chessClock.isRunning = true
        store.state.chessClock.activePlayerID = store.state.players[0].id
        store.state.chessClock.runningSince = store.now

        let sut = try hostGameCenter(store: store)
        let button = try sut.find(viewWithAccessibilityIdentifier: "game-clock-toggle").button()
        try button.tap()

        XCTAssertFalse(store.state.chessClock.isRunning)
    }

    // MARK: - Pass turn wiring

    func testPassTurnButtonCallsAdvanceTurn() throws {
        let store = try makeStore()
        let firstPlayerID = store.state.players[0].id
        store.state.activePlayerID = firstPlayerID
        store.state.isGameStarted = true
        store.state.turnStartedAt = store.now

        let sut = try hostGameCenter(store: store)
        let button = try sut.find(viewWithAccessibilityIdentifier: "game-pass-turn-button").button()
        try button.tap()

        XCTAssertNotEqual(store.state.activePlayerID, firstPlayerID)
    }

    // MARK: - Player row wiring

    func testPlayerRowCallsOnEditPlayer() throws {
        let store = try makeStore()
        var editedPlayer: PlayerState?

        let sut = try hostGameCenter(store: store, onEditPlayer: { editedPlayer = $0 })
        let button = try sut.find(viewWithAccessibilityIdentifier: "player-row-1").button()
        try button.tap()

        XCTAssertEqual(editedPlayer?.id, store.state.players[0].id)
    }
}
